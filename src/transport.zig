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

pub const SendError = error{ApiConnection} || Allocator.Error || Io.Cancelable;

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
        const uri = std.Uri.parse(url) catch return error.ApiConnection;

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

        if (req.body) |body| {
            state.req.transfer_encoding = .{ .content_length = body.len };
            var bw = state.req.sendBodyUnflushed(&.{}) catch return error.ApiConnection;
            bw.writer.writeAll(body) catch return error.ApiConnection;
            bw.end() catch return error.ApiConnection;
            state.req.connection.?.flush() catch return error.ApiConnection;
        } else {
            state.req.sendBodiless() catch return error.ApiConnection;
        }

        state.res = state.req.receiveHead(&.{}) catch |err| return mapErr(err);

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

    fn mapErr(err: anyerror) SendError {
        return switch (err) {
            error.OutOfMemory => error.OutOfMemory,
            error.Canceled => error.Canceled,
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
    replies: std.ArrayList(Reply) = .empty,
    next_reply: usize = 0,
    requests: std.ArrayList(Recorded) = .empty,

    pub const Reply = struct {
        status: u16 = 200,
        headers: []const std.http.Header = &.{},
        body: []const u8 = "",
        /// Simulate a connection failure instead of replying.
        fail: bool = false,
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

        const headers = try gpa.alloc(std.http.Header, req.headers.len);
        for (req.headers, headers) |src, *dst| {
            dst.* = .{ .name = try gpa.dupe(u8, src.name), .value = try gpa.dupe(u8, src.value) };
        }
        try self.requests.append(gpa, .{
            .method = req.method,
            .url = try gpa.dupe(u8, req.url),
            .headers = headers,
            .body = if (req.body) |b| try gpa.dupe(u8, b) else null,
        });

        if (self.next_reply >= self.replies.items.len) @panic("MockTransport: no reply queued");
        const r = self.replies.items[self.next_reply];
        self.next_reply += 1;
        if (r.fail) return error.ApiConnection;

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

    fn close(impl: *anyopaque) void {
        const state: *State = @ptrCast(@alignCast(impl));
        state.gpa.destroy(state);
    }
};
