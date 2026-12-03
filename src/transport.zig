//! The HTTP layer behind `Client`.
//!
//! `Transport` is a small interface so the client can run over
//! `std.http.Client` in real programs and over `MockTransport` in tests.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;

pub const Request = struct {
    method: std.http.Method,
    url: []const u8,
    headers: []const std.http.Header,
    body: ?[]const u8 = null,
    /// Alternative to `body`: the body is these slices joined in order,
    /// sent without copying them (used for file uploads). Only used when
    /// `body` is null.
    body_parts: []const []const u8 = &.{},
};

/// A response whose body can be read incrementally (needed for streaming).
/// Always call `close`.
pub const Response = struct {
    status: u16,
    /// Copies of the response headers, valid until `close`.
    headers: []const std.http.Header,
    body: *Io.Reader,
    impl: *anyopaque,
    close_fn: *const fn (impl: *anyopaque) void,

    pub fn header(self: *const Response, name: []const u8) ?[]const u8 {
        for (self.headers) |h| {
            if (std.ascii.eqlIgnoreCase(h.name, name)) return h.value;
        }
        return null;
    }

    /// Reads the whole remaining body. Caller owns the result.
    pub fn readAll(self: *Response, gpa: Allocator, limit: usize) ![]u8 {
        return self.body.allocRemaining(gpa, .limited(limit));
    }

    pub fn close(self: *Response) void {
        self.close_fn(self.impl);
    }
};

/// `ApiConnection` is retried by the client; the others are not.
pub const SendError = error{
    ApiConnection,
    InvalidUrl,
    CertificateBundleLoadFailure,
} || Allocator.Error || Io.Cancelable;

/// A pluggable HTTP layer.
///
/// `send` must honor `Io` cancelation (return `error.Canceled` from a
/// canceled wait) for request timeouts to work: the client cancels the
/// task running `send` when the timeout fires, and waits for it to return.
pub const Transport = struct {
    ptr: *anyopaque,
    vtable: *const VTable,

    pub const VTable = struct {
        send: *const fn (ptr: *anyopaque, req: Request) SendError!*Response,
    };

    pub fn send(self: Transport, req: Request) SendError!*Response {
        return self.vtable.send(self.ptr, req);
    }
};

/// Transport backed by `std.http.Client`.
pub const StdTransport = struct {
    client: std.http.Client,

    pub fn init(gpa: Allocator, io: Io) StdTransport {
        return .{ .client = .{ .allocator = gpa, .io = io } };
    }

    pub fn deinit(self: *StdTransport) void {
        self.client.deinit();
    }

    pub fn transport(self: *StdTransport) Transport {
        return .{ .ptr = self, .vtable = &.{ .send = send } };
    }

    const State = struct {
        arena: std.heap.ArenaAllocator,
        req: std.http.Client.Request,
        res: std.http.Client.Response,
        transfer_buffer: [16 * 1024]u8,
        response: Response,
    };

    fn send(ptr: *anyopaque, req: Request) SendError!*Response {
        const self: *StdTransport = @ptrCast(@alignCast(ptr));
        const gpa = self.client.allocator;

        const state = try gpa.create(State);
        state.arena = .init(gpa);
        errdefer {
            state.arena.deinit();
            gpa.destroy(state);
        }
        const a = state.arena.allocator();

        // The Uri points into `url`, which must outlive the request.
        const url = try a.dupe(u8, req.url);
        const uri = std.Uri.parse(url) catch return error.InvalidUrl;

        state.req = self.client.request(req.method, uri, .{
            .redirect_behavior = .unhandled,
            .headers = .{
                .user_agent = .omit,
                .accept_encoding = .omit,
                .content_type = .omit,
                .authorization = .omit,
            },
            .extra_headers = req.headers,
        }) catch |err| return mapErr(err);
        errdefer state.req.deinit();

        const single: []const []const u8 = if (req.body) |b| &.{b} else &.{};
        const parts = if (req.body != null) single else req.body_parts;
        if (req.body != null or parts.len > 0) {
            var total: usize = 0;
            for (parts) |p| total += p.len;
            state.req.transfer_encoding = .{ .content_length = total };
            var bw = state.req.sendBodyUnflushed(&.{}) catch return ioErr(&state.req);
            for (parts) |p| bw.writer.writeAll(p) catch return ioErr(&state.req);
            bw.end() catch return ioErr(&state.req);
            state.req.connection.?.flush() catch return ioErr(&state.req);
        } else {
            state.req.sendBodiless() catch return ioErr(&state.req);
        }

        state.res = state.req.receiveHead(&.{}) catch |err| return switch (err) {
            error.ReadFailed, error.WriteFailed => ioErr(&state.req),
            else => mapErr(err),
        };

        // Header strings are invalidated once the body reader is created.
        var headers: std.ArrayList(std.http.Header) = .empty;
        var it = state.res.head.iterateHeaders();
        while (it.next()) |h| {
            try headers.append(a, .{ .name = try a.dupe(u8, h.name), .value = try a.dupe(u8, h.value) });
        }
        const status: u16 = @backingInt(state.res.head.status);

        state.response = .{
            .status = status,
            .headers = headers.items,
            .body = state.res.reader(&state.transfer_buffer),
            .impl = state,
            .close_fn = close,
        };
        return &state.response;
    }

    /// Reader and writer failures hide the cause. Surface cancelation (for
    /// example a request timeout) so callers can tell it apart.
    fn ioErr(req: *std.http.Client.Request) SendError {
        const conn = req.connection orelse return error.ApiConnection;
        if (conn.stream_reader.err) |e| if (e == error.Canceled) return error.Canceled;
        if (conn.stream_writer.err) |e| if (e == error.Canceled) return error.Canceled;
        return error.ApiConnection;
    }

    fn mapErr(err: anyerror) SendError {
        return switch (err) {
            error.OutOfMemory => error.OutOfMemory,
            error.Canceled => error.Canceled,
            error.UnsupportedUriScheme, error.UriMissingHost, error.InvalidHostName => error.InvalidUrl,
            error.CertificateBundleLoadFailure => error.CertificateBundleLoadFailure,
            else => error.ApiConnection,
        };
    }

    fn close(impl: *anyopaque) void {
        const state: *State = @ptrCast(@alignCast(impl));
        const gpa = state.arena.child_allocator;
        state.req.deinit();
        state.arena.deinit();
        gpa.destroy(state);
    }
};

/// In-memory transport for tests. Replies with queued responses in order and
/// records every request it receives.
pub const MockTransport = struct {
    gpa: Allocator,
    /// Needed only for replies with `delay_ms`.
    io: ?Io = null,
    replies: std.ArrayList(Reply) = .empty,
    next_reply: usize = 0,
    requests: std.ArrayList(Recorded) = .empty,

    pub const Reply = struct {
        status: u16 = 200,
        headers: []const std.http.Header = &.{},
        body: []const u8 = "",
        /// Fail with this error instead of replying, e.g. `error.ApiConnection`.
        fail: ?SendError = null,
        /// Wait this long before replying (needs `io`). Cancelable.
        delay_ms: u64 = 0,
    };

    pub const Recorded = struct {
        method: std.http.Method,
        url: []const u8,
        headers: []const std.http.Header,
        body: ?[]const u8,

        pub fn header(self: Recorded, name: []const u8) ?[]const u8 {
            for (self.headers) |h| {
                if (std.ascii.eqlIgnoreCase(h.name, name)) return h.value;
            }
            return null;
        }
    };

    const State = struct {
        gpa: Allocator,
        reader: Io.Reader,
        response: Response,
    };

    pub fn init(gpa: Allocator) MockTransport {
        return .{ .gpa = gpa };
    }

    pub fn deinit(self: *MockTransport) void {
        for (self.requests.items) |r| {
            self.gpa.free(r.url);
            for (r.headers) |h| {
                self.gpa.free(h.name);
                self.gpa.free(h.value);
            }
            self.gpa.free(r.headers);
            if (r.body) |b| self.gpa.free(b);
        }
        self.requests.deinit(self.gpa);
        self.replies.deinit(self.gpa);
    }

    pub fn reply(self: *MockTransport, r: Reply) !void {
        try self.replies.append(self.gpa, r);
    }

    pub fn transport(self: *MockTransport) Transport {
        return .{ .ptr = self, .vtable = &.{ .send = send } };
    }

    fn send(ptr: *anyopaque, req: Request) SendError!*Response {
        const self: *MockTransport = @ptrCast(@alignCast(ptr));
        const gpa = self.gpa;

        try self.record(req);

        if (self.next_reply >= self.replies.items.len) @panic("MockTransport: no reply queued");
        const r = self.replies.items[self.next_reply];
        self.next_reply += 1;
        if (r.delay_ms > 0) try self.io.?.sleep(.fromMilliseconds(@intCast(r.delay_ms)), .awake);
        if (r.fail) |err| return err;

        const state = try gpa.create(State);
        state.* = .{
            .gpa = gpa,
            .reader = .fixed(r.body),
            .response = .{
                .status = r.status,
                .headers = r.headers,
                .body = undefined,
                .impl = state,
                .close_fn = close,
            },
        };
        state.response.body = &state.reader;
        return &state.response;
    }

    fn record(self: *MockTransport, req: Request) Allocator.Error!void {
        const gpa = self.gpa;
        try self.requests.ensureUnusedCapacity(gpa, 1);
        const url = try gpa.dupe(u8, req.url);
        errdefer gpa.free(url);
        const body = if (req.body) |b| try gpa.dupe(u8, b) else if (req.body_parts.len > 0) try std.mem.concat(gpa, u8, req.body_parts) else null;
        errdefer if (body) |b| gpa.free(b);
        const headers = try gpa.alloc(std.http.Header, req.headers.len);
        var n: usize = 0;
        errdefer {
            for (headers[0..n]) |h| {
                gpa.free(h.name);
                gpa.free(h.value);
            }
            gpa.free(headers);
        }
        for (req.headers) |src| {
            const name = try gpa.dupe(u8, src.name);
            errdefer gpa.free(name);
            headers[n] = .{ .name = name, .value = try gpa.dupe(u8, src.value) };
            n += 1;
        }
        self.requests.appendAssumeCapacity(.{ .method = req.method, .url = url, .headers = headers, .body = body });
    }

    fn close(impl: *anyopaque) void {
        const state: *State = @ptrCast(@alignCast(impl));
        state.gpa.destroy(state);
    }
};

const testing = std.testing;

/// Accepts one connection, reads the request head and body, then writes
/// `response` and closes.
fn serveOnce(server: *Io.net.Server, response: []const u8, got_request: *[4096]u8, got_len: *usize) void {
    const io = testing.io;
    const stream = server.accept(io) catch return;
    defer stream.close(io);
    var rbuf: [4096]u8 = undefined;
    var reader = Io.net.Stream.Reader.init(stream, io, &rbuf);
    var len: usize = 0;
    // Read until the head ends, then the declared body.
    while (std.mem.find(u8, got_request[0..len], "\r\n\r\n") == null) {
        const b = reader.interface.takeByte() catch return;
        got_request[len] = b;
        len += 1;
    }
    if (std.mem.find(u8, got_request[0..len], "content-length: ") orelse std.mem.find(u8, got_request[0..len], "Content-Length: ")) |i| {
        const end = std.mem.findPos(u8, got_request[0..len], i, "\r\n").?;
        const n = std.fmt.parseInt(usize, got_request[i + 16 .. end], 10) catch return;
        reader.interface.readSliceAll(got_request[len..][0..n]) catch return;
        len += n;
    }
    got_len.* = len;
    var wbuf: [256]u8 = undefined;
    var writer = Io.net.Stream.Writer.init(stream, io, &wbuf);
    writer.interface.writeAll(response) catch return;
    writer.interface.flush() catch return;
}

test "StdTransport sends a request and streams a chunked body over real HTTP" {
    const io = testing.io;
    const addr: Io.net.IpAddress = try .parse("127.0.0.1", 0);
    var server = try addr.listen(io, .{ .reuse_address = true });
    defer server.deinit(io);
    const port = server.socket.address.getPort();

    var got: [4096]u8 = undefined;
    var got_len: usize = 0;
    const thread = try std.Thread.spawn(.{}, serveOnce, .{ &server, "HTTP/1.1 201 Created\r\n" ++
        "Content-Type: text/event-stream\r\nX-Request-Id: req_1\r\nTransfer-Encoding: chunked\r\nConnection: close\r\n\r\n" ++
        "7\r\ndata: 1\r\n" ++ "6\r\n\n\ndata\r\n" ++ "5\r\n: 2\n\n\r\n" ++ "0\r\n\r\n", &got, &got_len });

    var st: StdTransport = .init(testing.allocator, io);
    defer st.deinit();
    const url = try std.fmt.allocPrint(testing.allocator, "http://127.0.0.1:{d}/v1/things", .{port});
    defer testing.allocator.free(url);

    const res = try st.transport().send(.{
        .method = .POST,
        .url = url,
        .headers = &.{ .{ .name = "Authorization", .value = "Bearer sk" }, .{ .name = "Content-Type", .value = "application/json" } },
        // Split body: exercises the zero-copy upload path.
        .body_parts = &.{ "{\"a\"", ":1}" },
    });
    const body = res.readAll(testing.allocator, 1024);
    const status = res.status;
    const req_id = res.header("x-request-id");
    try testing.expectEqualStrings("req_1", req_id.?);
    res.close();
    thread.join();

    const b = try body;
    defer testing.allocator.free(b);
    try testing.expectEqual(@as(u16, 201), status);
    try testing.expectEqualStrings("data: 1\n\ndata: 2\n\n", b);

    const req = got[0..got_len];
    try testing.expect(std.mem.startsWith(u8, req, "POST /v1/things HTTP/1.1\r\n"));
    try testing.expect(std.mem.find(u8, req, "Authorization: Bearer sk\r\n") != null);
    try testing.expect(std.mem.endsWith(u8, req, "\r\n\r\n{\"a\":1}"));
}

test "StdTransport maps a bad URL to InvalidUrl" {
    var st: StdTransport = .init(testing.allocator, testing.io);
    defer st.deinit();
    try testing.expectError(error.InvalidUrl, st.transport().send(.{ .method = .GET, .url = "not a url", .headers = &.{} }));
    try testing.expectError(error.InvalidUrl, st.transport().send(.{ .method = .GET, .url = "ftp://example.com/x", .headers = &.{} }));
}

/// Accepts one connection and holds it open without replying until `done`.
fn serveSilently(server: *Io.net.Server, done: *std.atomic.Value(bool)) void {
    const io = testing.io;
    const stream = server.accept(io) catch return;
    defer stream.close(io);
    while (!done.load(.acquire)) io.sleep(.fromMilliseconds(5), .awake) catch return;
}

test "StdTransport send can be canceled while waiting for a response" {
    const io = testing.io;
    const addr: Io.net.IpAddress = try .parse("127.0.0.1", 0);
    var server = try addr.listen(io, .{ .reuse_address = true });
    defer server.deinit(io);
    const port = server.socket.address.getPort();
    var done: std.atomic.Value(bool) = .init(false);
    const thread = try std.Thread.spawn(.{}, serveSilently, .{ &server, &done });
    defer {
        done.store(true, .release);
        thread.join();
    }

    var st: StdTransport = .init(testing.allocator, io);
    defer st.deinit();
    const url = try std.fmt.allocPrint(testing.allocator, "http://127.0.0.1:{d}/slow", .{port});
    defer testing.allocator.free(url);

    var fut = try io.concurrent(Transport.send, .{ st.transport(), Request{ .method = .GET, .url = url, .headers = &.{} } });
    try io.sleep(.fromMilliseconds(50), .awake);
    if (fut.cancel(io)) |res| {
        res.close();
        return error.TestUnexpectedResult;
    } else |err| try testing.expectEqual(error.Canceled, err);
}
