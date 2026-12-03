//! Server-sent events, ported from openai-node `core/streaming.ts`.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const transport = @import("transport.zig");
const errors = @import("errors.zig");

pub const Event = struct {
    /// Value of the `event:` field, if any.
    event: ?[]const u8,
    /// All `data:` lines joined with '\n'.
    data: []const u8,
};

/// Line-by-line SSE decoder. Returned events are valid until the next call
/// to `decode`.
pub const Decoder = struct {
    gpa: Allocator,
    event: std.ArrayList(u8) = .empty,
    has_event: bool = false,
    data: std.ArrayList(u8) = .empty,
    data_lines: usize = 0,
    /// Holds the last emitted event so its slices stay valid.
    out_event: std.ArrayList(u8) = .empty,
    out_data: std.ArrayList(u8) = .empty,

    pub fn init(gpa: Allocator) Decoder {
        return .{ .gpa = gpa };
    }

    pub fn deinit(self: *Decoder) void {
        self.event.deinit(self.gpa);
        self.data.deinit(self.gpa);
        self.out_event.deinit(self.gpa);
        self.out_data.deinit(self.gpa);
    }

    /// Feeds one line (without the trailing '\n'). Returns an event when the
    /// line is blank and ends one.
    pub fn decode(self: *Decoder, raw_line: []const u8) Allocator.Error!?Event {
        const line = std.mem.trimEnd(u8, raw_line, "\r");

        if (line.len == 0) {
            if (!self.has_event and self.data_lines == 0) return null;
            std.mem.swap(std.ArrayList(u8), &self.out_event, &self.event);
            std.mem.swap(std.ArrayList(u8), &self.out_data, &self.data);
            const ev: Event = .{
                .event = if (self.has_event) self.out_event.items else null,
                .data = self.out_data.items,
            };
            self.event.clearRetainingCapacity();
            self.data.clearRetainingCapacity();
            self.has_event = false;
            self.data_lines = 0;
            return ev;
        }

        if (line[0] == ':') return null; // comment

        const colon = std.mem.findScalar(u8, line, ':');
        const field = if (colon) |c| line[0..c] else line;
        var value: []const u8 = if (colon) |c| line[c + 1 ..] else "";
        if (value.len > 0 and value[0] == ' ') value = value[1..];

        if (std.mem.eql(u8, field, "event")) {
            self.event.clearRetainingCapacity();
            try self.event.appendSlice(self.gpa, value);
            self.has_event = true;
        } else if (std.mem.eql(u8, field, "data")) {
            if (self.data_lines > 0) try self.data.append(self.gpa, '\n');
            try self.data.appendSlice(self.gpa, value);
            self.data_lines += 1;
        }
        return null;
    }

    /// Emits a pending event at end of stream when the trailing blank line
    /// was missing.
    pub fn flush(self: *Decoder) Allocator.Error!?Event {
        return self.decode("");
    }
};

/// A typed stream of JSON events, like openai-node's `Stream<T>`.
///
/// Each call to `next` returns one parsed event that the caller must
/// `deinit`. The stream ends on `data: [DONE]` or end of body. An `error`
/// event or a payload with an `error` field returns `error.StreamError` and
/// fills `error_info` when given.
pub fn Stream(comptime T: type) type {
    return struct {
        const Self = @This();

        gpa: Allocator,
        response: *transport.Response,
        decoder: Decoder,
        line: Io.Writer.Allocating,
        done: bool = false,
        eof: bool = false,
        error_info: ?*errors.ErrorInfo = null,

        pub fn init(gpa: Allocator, response: *transport.Response, error_info: ?*errors.ErrorInfo) Self {
            return .{
                .gpa = gpa,
                .response = response,
                .decoder = .init(gpa),
                .line = .init(gpa),
                .error_info = error_info,
            };
        }

        /// Closes the underlying response. Safe to call before the end.
        pub fn deinit(self: *Self) void {
            self.decoder.deinit();
            self.line.deinit();
            self.response.close();
        }

        /// Returns the next event, or null at the end of the stream.
        pub fn next(self: *Self) !?std.json.Parsed(T) {
            while (!self.done) {
                const ev = (try self.nextEvent()) orelse {
                    self.done = true;
                    return null;
                };
                if (std.mem.eql(u8, ev.data, "[DONE]")) {
                    self.done = true;
                    return null;
                }
                return try self.parse(ev);
            }
            return null;
        }

        fn parse(self: *Self, ev: Event) !std.json.Parsed(T) {
            var value = std.json.parseFromSlice(std.json.Value, self.gpa, ev.data, .{}) catch
                return error.InvalidResponse;
            defer value.deinit();

            const is_error_event = if (ev.event) |name| std.mem.eql(u8, name, "error") else false;
            const has_error_field = value.value == .object and value.value.object.contains("error") and
                value.value.object.get("error").? != .null;
            if (is_error_event or has_error_field) {
                self.done = true;
                if (self.error_info) |info| {
                    const body = if (has_error_field) ev.data else blk: {
                        // Wrap a bare `{"message": ...}` so ErrorInfo can read it.
                        break :blk try std.fmt.allocPrint(self.gpa, "{{\"error\":{s}}}", .{ev.data});
                    };
                    defer if (!has_error_field) self.gpa.free(body);
                    try info.set(self.gpa, null, body, self.response.header("x-request-id"));
                }
                return error.StreamError;
            }

            return std.json.parseFromValue(T, self.gpa, value.value, .{
                .ignore_unknown_fields = true,
                .allocate = .alloc_always,
            }) catch error.InvalidResponse;
        }

        fn nextEvent(self: *Self) !?Event {
            while (!self.eof) {
                self.line.clearRetainingCapacity();
                const reader = self.response.body;
                const got_line = blk: {
                    _ = reader.streamDelimiter(&self.line.writer, '\n') catch |err| switch (err) {
                        error.EndOfStream => break :blk false,
                        error.ReadFailed, error.WriteFailed => return error.ApiConnection,
                    };
                    reader.toss(1);
                    break :blk true;
                };
                if (!got_line) {
                    self.eof = true;
                    if (self.line.written().len > 0) {
                        if (try self.decoder.decode(self.line.written())) |ev| return ev;
                    }
                    return try self.decoder.flush();
                }
                if (try self.decoder.decode(self.line.written())) |ev| return ev;
            }
            return null;
        }
    };
}

const testing = std.testing;

test "Decoder handles multi-line data, comments and CRLF" {
    var d: Decoder = .init(testing.allocator);
    defer d.deinit();
    try testing.expect((try d.decode(": keep-alive")) == null);
    try testing.expect((try d.decode("event: message\r")) == null);
    try testing.expect((try d.decode("data: hello")) == null);
    try testing.expect((try d.decode("data:world")) == null);
    const ev = (try d.decode("\r")).?;
    try testing.expectEqualStrings("message", ev.event.?);
    try testing.expectEqualStrings("hello\nworld", ev.data);
    // A blank line with nothing pending yields nothing.
    try testing.expect((try d.decode("")) == null);
}

test "Stream parses events, stops at [DONE]" {
    var mock: transport.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\data: {"n":1}
        \\
        \\: comment
        \\data: {"n":2}
        \\
        \\data: [DONE]
        \\
        \\data: {"n":3}
        \\
        \\
    });
    const res = try mock.transport().send(.{ .method = .GET, .url = "http://x", .headers = &.{} });
    var stream: Stream(struct { n: u32 }) = .init(testing.allocator, res, null);
    defer stream.deinit();

    var seen: std.ArrayList(u32) = .empty;
    defer seen.deinit(testing.allocator);
    while (try stream.next()) |ev| {
        defer ev.deinit();
        try seen.append(testing.allocator, ev.value.n);
    }
    try testing.expectEqualSlices(u32, &.{ 1, 2 }, seen.items);
}

test "Stream flushes final event without trailing blank line" {
    var mock: transport.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "event: a\ndata: {\"n\":7}" });
    const res = try mock.transport().send(.{ .method = .GET, .url = "http://x", .headers = &.{} });
    var stream: Stream(struct { n: u32 }) = .init(testing.allocator, res, null);
    defer stream.deinit();
    const ev = (try stream.next()).?;
    defer ev.deinit();
    try testing.expectEqual(@as(u32, 7), ev.value.n);
    try testing.expect((try stream.next()) == null);
}

test "Stream surfaces error events" {
    var mock: transport.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "data: {\"n\":1}\n\nevent: error\ndata: {\"message\":\"boom\",\"code\":\"server_error\"}\n\n" });
    const res = try mock.transport().send(.{ .method = .GET, .url = "http://x", .headers = &.{} });
    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    var stream: Stream(struct { n: u32 }) = .init(testing.allocator, res, &info);
    defer stream.deinit();
    const first = (try stream.next()).?;
    first.deinit();
    try testing.expectError(error.StreamError, stream.next());
    try testing.expectEqualStrings("boom", info.message.?);
    try testing.expectEqualStrings("server_error", info.code.?);
}
