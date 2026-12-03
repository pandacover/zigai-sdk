//! Server-sent events, ported from openai-node `core/streaming.ts`.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const transport = @import("transport.zig");
const errors = @import("errors.zig");

/// Longest SSE line we accept before failing with `error.InvalidResponse`.
pub const max_line_len = 16 * 1024 * 1024;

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
            if (self.data_lines == 0) {
                // Per the SSE spec, a block without data is not dispatched.
                self.event.clearRetainingCapacity();
                self.has_event = false;
                return null;
            }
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

/// Reads raw SSE events from a response body. Shared by `Stream(T)` and
/// other typed streams. Returned events are valid until the next call.
pub const EventReader = struct {
    gpa: Allocator,
    body: *Io.Reader,
    decoder: Decoder,
    line: std.ArrayList(u8) = .empty,
    /// The previous line ended in '\r'; skip a following '\n'.
    pending_cr: bool = false,
    eof: bool = false,

    pub fn init(gpa: Allocator, body: *Io.Reader) EventReader {
        return .{ .gpa = gpa, .body = body, .decoder = .init(gpa) };
    }

    pub fn deinit(self: *EventReader) void {
        self.decoder.deinit();
        self.line.deinit(self.gpa);
    }

    /// Returns the next event, or null at the end of the body.
    pub fn next(self: *EventReader) !?Event {
        while (!self.eof) {
            const line = (try self.readLine()) orelse {
                self.eof = true;
                return try self.decoder.flush();
            };
            if (try self.decoder.decode(line)) |ev| return ev;
        }
        return null;
    }

    /// Reads one line ended by CR, LF or CRLF. Returns null at end of
    /// stream when nothing is left.
    fn readLine(self: *EventReader) !?[]const u8 {
        self.line.clearRetainingCapacity();
        const r = self.body;
        while (true) {
            const buf = r.buffered();
            if (buf.len == 0) {
                r.fillMore() catch |err| switch (err) {
                    error.EndOfStream => return if (self.line.items.len > 0) self.line.items else null,
                    error.ReadFailed => return error.ApiConnection,
                };
                continue;
            }
            if (self.pending_cr) {
                self.pending_cr = false;
                if (buf[0] == '\n') {
                    r.toss(1);
                    continue;
                }
            }
            if (std.mem.findAny(u8, buf, "\r\n")) |i| {
                try self.appendLine(buf[0..i]);
                self.pending_cr = buf[i] == '\r';
                r.toss(i + 1);
                return self.line.items;
            }
            try self.appendLine(buf);
            r.toss(buf.len);
        }
    }

    fn appendLine(self: *EventReader, bytes: []const u8) !void {
        if (self.line.items.len + bytes.len > max_line_len) return error.InvalidResponse;
        try self.line.appendSlice(self.gpa, bytes);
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
        reader: EventReader,
        done: bool = false,
        error_info: ?*errors.ErrorInfo = null,

        pub fn init(gpa: Allocator, response: *transport.Response, error_info: ?*errors.ErrorInfo) Self {
            return .{
                .gpa = gpa,
                .response = response,
                .reader = .init(gpa, response.body),
                .error_info = error_info,
            };
        }

        /// Closes the underlying response. Safe to call before the end.
        pub fn deinit(self: *Self) void {
            self.reader.deinit();
            self.response.close();
        }

        /// Returns the next event, or null at the end of the stream.
        pub fn next(self: *Self) !?std.json.Parsed(T) {
            while (!self.done) {
                const ev = (try self.reader.next()) orelse {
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
            // One arena owned by the result. The JSON is tokenized once into
            // a Value tree, which is checked for errors and then converted to
            // `T`. Any `std.json.Value` fields in `T` point into this arena.
            const arena = try self.gpa.create(std.heap.ArenaAllocator);
            arena.* = .init(self.gpa);
            errdefer {
                arena.deinit();
                self.gpa.destroy(arena);
            }
            const a = arena.allocator();

            const value = std.json.parseFromSliceLeaky(std.json.Value, a, ev.data, .{
                .allocate = .alloc_always,
            }) catch |err| switch (err) {
                error.OutOfMemory => return error.OutOfMemory,
                else => return error.InvalidResponse,
            };

            const is_error_event = if (ev.event) |name| std.mem.eql(u8, name, "error") else false;
            const error_field: ?std.json.Value = if (value == .object) value.object.get("error") else null;
            const has_error_field = error_field != null and error_field.? != .null;
            if (is_error_event or has_error_field) {
                self.done = true;
                if (self.error_info) |info| {
                    // ErrorInfo reads `{"error": {...}}`; wrap a bare error event.
                    const body = if (has_error_field) ev.data else try std.fmt.allocPrint(a, "{{\"error\":{s}}}", .{ev.data});
                    try info.set(self.gpa, null, body, self.response.header("x-request-id"));
                }
                return error.StreamError;
            }

            const out = std.json.parseFromValueLeaky(T, a, value, .{
                .ignore_unknown_fields = true,
            }) catch |err| switch (err) {
                error.OutOfMemory => return error.OutOfMemory,
                else => return error.InvalidResponse,
            };
            return .{ .arena = arena, .value = out };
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

test "Stream keeps std.json.Value fields alive" {
    var mock: transport.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "data: {\"n\":1,\"details\":{\"tokens\":[1,2],\"name\":\"abc\"}}\n\ndata: {\"n\":2,\"details\":null}\n\n" });
    const res = try mock.transport().send(.{ .method = .GET, .url = "http://x", .headers = &.{} });
    var stream: Stream(struct { n: u32, details: ?std.json.Value = null }) = .init(testing.allocator, res, null);
    defer stream.deinit();
    const first = (try stream.next()).?;
    defer first.deinit();
    // Reading the next event reuses decoder buffers; `first` must stay valid.
    const second = (try stream.next()).?;
    defer second.deinit();
    const details = first.value.details.?.object;
    try testing.expectEqualStrings("abc", details.get("name").?.string);
    try testing.expectEqual(@as(i64, 2), details.get("tokens").?.array.items[1].integer);
}

test "Stream accepts CR, LF and CRLF line endings" {
    var mock: transport.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "data: {\"n\":1}\r\rdata: {\"n\":2}\r\n\r\ndata: {\"n\":3}\n\n" });
    const res = try mock.transport().send(.{ .method = .GET, .url = "http://x", .headers = &.{} });
    var stream: Stream(struct { n: u32 }) = .init(testing.allocator, res, null);
    defer stream.deinit();
    var seen: std.ArrayList(u32) = .empty;
    defer seen.deinit(testing.allocator);
    while (try stream.next()) |ev| {
        defer ev.deinit();
        try seen.append(testing.allocator, ev.value.n);
    }
    try testing.expectEqualSlices(u32, &.{ 1, 2, 3 }, seen.items);
}

test "Stream skips event-only blocks" {
    var mock: transport.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "event: ping\n\ndata: {\"n\":5}\n\n" });
    const res = try mock.transport().send(.{ .method = .GET, .url = "http://x", .headers = &.{} });
    var stream: Stream(struct { n: u32 }) = .init(testing.allocator, res, null);
    defer stream.deinit();
    const ev = (try stream.next()).?;
    defer ev.deinit();
    try testing.expectEqual(@as(u32, 5), ev.value.n);
    try testing.expect((try stream.next()) == null);
}

fn streamAllocFailures(gpa: Allocator) !void {
    var mock: transport.MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .body = "data: {\"n\":1,\"d\":{\"x\":[1]}}\n\nevent: error\ndata: {\"message\":\"boom\"}\n\n" });
    const res = try mock.transport().send(.{ .method = .GET, .url = "http://x", .headers = &.{} });
    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    var stream: Stream(struct { n: u32, d: ?std.json.Value = null }) = .init(gpa, res, &info);
    defer stream.deinit();
    const ev = (try stream.next()).?;
    ev.deinit();
    if (stream.next()) |maybe| {
        if (maybe) |p| p.deinit();
        return error.TestUnexpectedResult;
    } else |err| switch (err) {
        error.StreamError => return,
        else => |e| return e,
    }
}

test "Stream does not leak on allocation failure" {
    try testing.checkAllAllocationFailures(testing.allocator, streamAllocFailures, .{});
}
