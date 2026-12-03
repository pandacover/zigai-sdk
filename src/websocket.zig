//! A small RFC 6455 WebSocket client.
//!
//! `Conn` speaks the frame protocol over any `std.Io.Reader` / `std.Io.Writer`
//! pair, so tests can run it over in-memory buffers. `connect` opens a real
//! `ws://` or `wss://` connection by sending the HTTP upgrade through
//! `std.http.Client`, which also handles TLS.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const errors = @import("errors.zig");

/// Largest message we will buffer by default. Realtime audio deltas are a
/// few KB each, so this is very generous.
pub const default_max_message_len = 16 * 1024 * 1024;

pub const Opcode = enum(u4) {
    continuation = 0,
    text = 1,
    binary = 2,
    close = 8,
    ping = 9,
    pong = 10,
    _,
};

/// A complete data message. `data` points into the connection's buffer and
/// is valid until the next `readMessage` call.
pub const Message = struct {
    opcode: Opcode,
    data: []const u8,

    pub fn isText(self: Message) bool {
        return self.opcode == .text;
    }
};

pub const CloseCode = struct {
    pub const normal: u16 = 1000;
    pub const going_away: u16 = 1001;
    pub const protocol_error: u16 = 1002;
    pub const invalid_data: u16 = 1007;
    pub const too_big: u16 = 1009;
};

pub const Error = error{
    /// The peer broke the WebSocket protocol (bad frame, unmasked rules...).
    ProtocolError,
    /// An incoming message was larger than `max_message_len`.
    MessageTooLong,
    /// The socket was already closed, or the peer went away mid-frame.
    ConnectionClosed,
    ReadFailed,
    WriteFailed,
} || Allocator.Error;

/// The frame layer. Owns a buffer for reassembling fragmented messages.
pub const Conn = struct {
    gpa: Allocator,
    io: Io,
    in: *Io.Reader,
    out: *Io.Writer,
    /// Called after each frame is written. Defaults to `out.flush()`.
    flush_ctx: ?*anyopaque = null,
    flush_fn: ?*const fn (ctx: *anyopaque) Io.Writer.Error!void = null,
    max_message_len: usize = default_max_message_len,
    message: std.ArrayList(u8) = .empty,
    state: State = .open,
    /// Set when the peer sends a close frame.
    close_code: ?u16 = null,
    close_reason_buf: [123]u8 = undefined,
    close_reason_len: u8 = 0,

    pub const State = enum { open, closing, closed };

    pub fn init(gpa: Allocator, io: Io, in: *Io.Reader, out: *Io.Writer) Conn {
        return .{ .gpa = gpa, .io = io, .in = in, .out = out };
    }

    pub fn deinit(self: *Conn) void {
        self.message.deinit(self.gpa);
    }

    pub fn closeReason(self: *const Conn) []const u8 {
        return self.close_reason_buf[0..self.close_reason_len];
    }

    /// Reads the next text or binary message. Answers pings and skips pongs.
    /// Returns null once the peer closes the connection.
    pub fn readMessage(self: *Conn) Error!?Message {
        if (self.state == .closed) return null;
        self.message.clearRetainingCapacity();
        var msg_op: ?Opcode = null;
        while (true) {
            const head = self.in.takeArray(2) catch |err| return self.readErr(err);
            const b0 = head[0];
            const b1 = head[1];
            const fin = b0 & 0x80 != 0;
            if (b0 & 0x70 != 0) return self.fail(CloseCode.protocol_error); // RSV bits
            const op: Opcode = @fromBackingInt(@intCast(@as(u4, @truncate(b0))));
            // Servers must not mask frames (RFC 6455 5.1).
            if (b1 & 0x80 != 0) return self.fail(CloseCode.protocol_error);
            const len: u64 = switch (@as(u7, @truncate(b1))) {
                126 => self.in.takeInt(u16, .big) catch |err| return self.readErr(err),
                127 => self.in.takeInt(u64, .big) catch |err| return self.readErr(err),
                else => |n| n,
            };

            switch (op) {
                .ping, .pong, .close => {
                    if (!fin or len > 125) return self.fail(CloseCode.protocol_error);
                    var buf: [125]u8 = undefined;
                    const payload = buf[0..@intCast(len)];
                    self.in.readSliceAll(payload) catch |err| return self.readErr(err);
                    switch (op) {
                        .ping => if (self.state == .open) try self.writeFrame(.pong, payload),
                        .pong => {},
                        .close => {
                            try self.handleClose(payload);
                            return null;
                        },
                        else => unreachable,
                    }
                },
                .text, .binary, .continuation => {
                    if (op == .continuation) {
                        if (msg_op == null) return self.fail(CloseCode.protocol_error);
                    } else {
                        if (msg_op != null) return self.fail(CloseCode.protocol_error);
                        msg_op = op;
                    }
                    if (len > self.max_message_len - self.message.items.len) {
                        return self.failWith(CloseCode.too_big, error.MessageTooLong);
                    }
                    const n: usize = @intCast(len);
                    try self.message.ensureUnusedCapacity(self.gpa, n);
                    const dest = self.message.unusedCapacitySlice()[0..n];
                    self.in.readSliceAll(dest) catch |err| return self.readErr(err);
                    self.message.items.len += n;
                    if (fin) {
                        const kind = msg_op.?;
                        if (kind == .text and !std.unicode.utf8ValidateSlice(self.message.items)) {
                            return self.fail(CloseCode.invalid_data);
                        }
                        return .{ .opcode = kind, .data = self.message.items };
                    }
                },
                _ => return self.fail(CloseCode.protocol_error),
            }
        }
    }

    pub fn writeText(self: *Conn, data: []const u8) Error!void {
        return self.writeMessage(.text, data);
    }

    pub fn writeBinary(self: *Conn, data: []const u8) Error!void {
        return self.writeMessage(.binary, data);
    }

    pub fn writeMessage(self: *Conn, op: Opcode, data: []const u8) Error!void {
        if (self.state != .open) return error.ConnectionClosed;
        return self.writeFrame(op, data);
    }

    pub fn ping(self: *Conn, data: []const u8) Error!void {
        if (data.len > 125) return error.MessageTooLong;
        return self.writeMessage(.ping, data);
    }

    /// Starts the closing handshake. Does nothing if already closing.
    pub fn close(self: *Conn, code: u16, reason: []const u8) Error!void {
        if (self.state != .open) return;
        var buf: [125]u8 = undefined;
        std.mem.writeInt(u16, buf[0..2], code, .big);
        const r = reason[0..@min(reason.len, 123)];
        @memcpy(buf[2..][0..r.len], r);
        self.state = .closing;
        try self.writeFrame(.close, buf[0 .. 2 + r.len]);
    }

    /// Closes, then reads until the peer's close frame arrives (or EOF), so
    /// the closing handshake completes. Errors are ignored.
    pub fn closeAndDrain(self: *Conn, code: u16, reason: []const u8) void {
        self.close(code, reason) catch {
            self.state = .closed;
            return;
        };
        while (self.state != .closed) {
            const m = self.readMessage() catch break;
            if (m == null) break;
        }
        self.state = .closed;
    }

    /// Writes one masked frame and flushes it.
    pub fn writeFrame(self: *Conn, op: Opcode, payload: []const u8) Error!void {
        var header: [14]u8 = undefined;
        header[0] = 0x80 | @as(u8, @backingInt(op));
        var n: usize = 2;
        if (payload.len < 126) {
            header[1] = 0x80 | @as(u8, @intCast(payload.len));
        } else if (payload.len <= 0xffff) {
            header[1] = 0x80 | 126;
            std.mem.writeInt(u16, header[2..4], @intCast(payload.len), .big);
            n = 4;
        } else {
            header[1] = 0x80 | 127;
            std.mem.writeInt(u64, header[2..10], payload.len, .big);
            n = 10;
        }
        var mask: [4]u8 = undefined;
        self.io.random(&mask);
        @memcpy(header[n..][0..4], &mask);
        n += 4;

        self.out.writeAll(header[0..n]) catch return error.WriteFailed;
        var chunk: [4096]u8 = undefined;
        var i: usize = 0;
        while (i < payload.len) {
            const len = @min(chunk.len, payload.len - i);
            for (chunk[0..len], payload[i..][0..len], 0..) |*d, s, j| d.* = s ^ mask[(i + j) & 3];
            self.out.writeAll(chunk[0..len]) catch return error.WriteFailed;
            i += len;
        }
        if (self.flush_fn) |f| {
            f(self.flush_ctx.?) catch return error.WriteFailed;
        } else {
            self.out.flush() catch return error.WriteFailed;
        }
    }

    fn handleClose(self: *Conn, payload: []const u8) Error!void {
        if (payload.len == 1) return self.fail(CloseCode.protocol_error);
        if (payload.len >= 2) {
            self.close_code = std.mem.readInt(u16, payload[0..2], .big);
            const reason = payload[2..];
            @memcpy(self.close_reason_buf[0..reason.len], reason);
            self.close_reason_len = @intCast(reason.len);
        }
        if (self.state == .open) {
            // Echo the code back to finish the handshake.
            self.writeFrame(.close, payload[0..@min(payload.len, 2)]) catch {};
        }
        self.state = .closed;
    }

    fn readErr(self: *Conn, err: Io.Reader.Error) Error {
        self.state = .closed;
        return switch (err) {
            error.EndOfStream => error.ConnectionClosed,
            error.ReadFailed => error.ReadFailed,
        };
    }

    fn fail(self: *Conn, code: u16) Error {
        return self.failWith(code, error.ProtocolError);
    }

    fn failWith(self: *Conn, code: u16, err: Error) Error {
        if (self.state == .open) {
            var buf: [2]u8 = undefined;
            std.mem.writeInt(u16, &buf, code, .big);
            self.writeFrame(.close, &buf) catch {};
        }
        self.state = .closed;
        return err;
    }
};

// Handshake helpers

const magic_guid = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";

/// A random base64 `Sec-WebSocket-Key`.
pub fn generateKey(io: Io) [24]u8 {
    var raw: [16]u8 = undefined;
    io.random(&raw);
    var out: [24]u8 = undefined;
    _ = std.base64.standard.Encoder.encode(&out, &raw);
    return out;
}

/// The `Sec-WebSocket-Accept` value a server must send for `key`.
pub fn acceptKey(key: []const u8) [28]u8 {
    var sha1 = std.crypto.hash.Sha1.init(.{});
    sha1.update(key);
    sha1.update(magic_guid);
    var digest: [std.crypto.hash.Sha1.digest_length]u8 = undefined;
    sha1.final(&digest);
    var out: [28]u8 = undefined;
    _ = std.base64.standard.Encoder.encode(&out, &digest);
    return out;
}

// Real connections

pub const ConnectOptions = struct {
    /// Extra request headers, such as `Authorization`.
    headers: []const std.http.Header = &.{},
    max_message_len: usize = default_max_message_len,
    /// Filled with the status and body when the server refuses the upgrade.
    error_info: ?*errors.ErrorInfo = null,
};

pub const ConnectError = errors.Error || Error || Io.Cancelable || error{
    /// The server answered 101 but with a bad `Sec-WebSocket-Accept`.
    HandshakeFailed,
};

/// A live connection opened with `connect`. Call `deinit` when done.
pub const Socket = struct {
    gpa: Allocator,
    io: Io,
    http: std.http.Client,
    connection: *std.http.Client.Connection,
    conn: Conn,
    url: []u8,

    /// Sends a close frame (if still open) and frees everything.
    pub fn deinit(self: *Socket) void {
        if (self.conn.state == .open) self.conn.close(CloseCode.normal, "") catch {};
        self.conn.deinit();
        self.connection.closing = true;
        self.http.connection_pool.release(self.connection, self.io);
        self.http.deinit();
        self.gpa.free(self.url);
        self.gpa.destroy(self);
    }

    fn flushConnection(ctx: *anyopaque) Io.Writer.Error!void {
        const c: *std.http.Client.Connection = @ptrCast(@alignCast(ctx));
        return c.flush();
    }
};

/// Opens a WebSocket to a `ws://` or `wss://` URL.
pub fn connect(gpa: Allocator, io: Io, url: []const u8, options: ConnectOptions) ConnectError!*Socket {
    const s = try gpa.create(Socket);
    errdefer gpa.destroy(s);
    s.* = .{
        .gpa = gpa,
        .io = io,
        .http = .{ .allocator = gpa, .io = io },
        .connection = undefined,
        .conn = undefined,
        .url = try gpa.dupe(u8, url),
    };
    errdefer {
        s.http.deinit();
        gpa.free(s.url);
    }

    const uri = std.Uri.parse(s.url) catch return error.InvalidUrl;
    if (!std.mem.eql(u8, uri.scheme, "ws") and !std.mem.eql(u8, uri.scheme, "wss")) return error.InvalidUrl;

    const key = generateKey(io);
    var headers: std.ArrayList(std.http.Header) = .empty;
    defer headers.deinit(gpa);
    try headers.appendSlice(gpa, &.{
        .{ .name = "Upgrade", .value = "websocket" },
        .{ .name = "Sec-WebSocket-Key", .value = &key },
        .{ .name = "Sec-WebSocket-Version", .value = "13" },
    });
    try headers.appendSlice(gpa, options.headers);

    var req = s.http.request(.GET, uri, .{
        .redirect_behavior = .unhandled,
        .keep_alive = false,
        .headers = .{
            .connection = .{ .override = "Upgrade" },
            .user_agent = .omit,
            .accept_encoding = .omit,
            .content_type = .omit,
            .authorization = .omit,
        },
        .extra_headers = headers.items,
    }) catch |err| return mapRequestErr(err);
    defer req.deinit();

    req.sendBodiless() catch return error.ApiConnection;
    var res = req.receiveHead(&.{}) catch |err| return mapRequestErr(err);
    const status: u16 = @backingInt(res.head.status);

    if (status != 101) {
        var request_id_buf: [128]u8 = undefined;
        var request_id: ?[]const u8 = null;
        var it = res.head.iterateHeaders();
        while (it.next()) |h| {
            if (std.ascii.eqlIgnoreCase(h.name, "x-request-id") and h.value.len <= request_id_buf.len) {
                @memcpy(request_id_buf[0..h.value.len], h.value);
                request_id = request_id_buf[0..h.value.len];
            }
        }
        if (options.error_info) |info| {
            var buf: [4096]u8 = undefined;
            const body: ?[]u8 = res.reader(&buf).allocRemaining(gpa, .limited(1024 * 1024)) catch |err| switch (err) {
                error.OutOfMemory => return error.OutOfMemory,
                else => null,
            };
            defer if (body) |b| gpa.free(b);
            try info.set(gpa, status, body orelse "", request_id);
        }
        return errors.fromStatus(status);
    }

    var accept_ok = false;
    var upgrade_ok = false;
    var it = res.head.iterateHeaders();
    while (it.next()) |h| {
        if (std.ascii.eqlIgnoreCase(h.name, "sec-websocket-accept")) {
            accept_ok = std.mem.eql(u8, std.mem.trim(u8, h.value, " "), &acceptKey(&key));
        } else if (std.ascii.eqlIgnoreCase(h.name, "upgrade")) {
            upgrade_ok = std.ascii.eqlIgnoreCase(std.mem.trim(u8, h.value, " "), "websocket");
        }
    }
    if (!accept_ok or !upgrade_ok) return error.HandshakeFailed;

    // Take the connection away from the request; it now speaks WebSocket.
    const connection = req.connection.?;
    req.connection = null;
    s.connection = connection;
    s.conn = .init(gpa, io, connection.reader(), connection.writer());
    s.conn.flush_ctx = connection;
    s.conn.flush_fn = Socket.flushConnection;
    s.conn.max_message_len = options.max_message_len;
    return s;
}

fn mapRequestErr(err: anyerror) ConnectError {
    return switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        error.Canceled => error.Canceled,
        error.UnsupportedUriScheme, error.UriMissingHost, error.InvalidHostName, error.UriHostTooLong => error.InvalidUrl,
        error.CertificateBundleLoadFailure => error.CertificateBundleLoadFailure,
        else => error.ApiConnection,
    };
}

/// Turns an `http(s)://` base URL into `ws(s)://`. Caller owns the result.
pub fn wsUrlFromHttp(gpa: Allocator, base: []const u8) (Allocator.Error || error{InvalidUrl})![]u8 {
    const map = [_][2][]const u8{
        .{ "https://", "wss://" },
        .{ "http://", "ws://" },
        .{ "wss://", "wss://" },
        .{ "ws://", "ws://" },
    };
    for (map) |m| {
        if (std.ascii.startsWithIgnoreCase(base, m[0])) {
            return std.mem.concat(gpa, u8, &.{ m[1], base[m[0].len..] });
        }
    }
    return error.InvalidUrl;
}

// Tests

const testing = std.testing;

/// Builds a server-to-client (unmasked) frame for tests.
pub fn testFrame(gpa: Allocator, fin: bool, op: Opcode, payload: []const u8) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    try out.append(gpa, (if (fin) @as(u8, 0x80) else 0) | @as(u8, @backingInt(op)));
    if (payload.len < 126) {
        try out.append(gpa, @intCast(payload.len));
    } else if (payload.len <= 0xffff) {
        try out.append(gpa, 126);
        var b: [2]u8 = undefined;
        std.mem.writeInt(u16, &b, @intCast(payload.len), .big);
        try out.appendSlice(gpa, &b);
    } else {
        try out.append(gpa, 127);
        var b: [8]u8 = undefined;
        std.mem.writeInt(u64, &b, payload.len, .big);
        try out.appendSlice(gpa, &b);
    }
    try out.appendSlice(gpa, payload);
    return out.toOwnedSlice(gpa);
}

/// Decodes the client frames written to `bytes` (unmasking them).
pub const TestFrameIterator = struct {
    bytes: []const u8,
    pos: usize = 0,
    buf: std.ArrayList(u8) = .empty,
    gpa: Allocator,

    pub const Frame = struct { fin: bool, opcode: Opcode, payload: []const u8 };

    pub fn deinit(self: *TestFrameIterator) void {
        self.buf.deinit(self.gpa);
    }

    pub fn next(self: *TestFrameIterator) !?Frame {
        if (self.pos >= self.bytes.len) return null;
        const b = self.bytes[self.pos..];
        const fin = b[0] & 0x80 != 0;
        const op: Opcode = @fromBackingInt(@intCast(@as(u4, @truncate(b[0]))));
        if (b[1] & 0x80 == 0) return error.UnmaskedClientFrame;
        var i: usize = 2;
        const len: usize = switch (b[1] & 0x7f) {
            126 => blk: {
                i = 4;
                break :blk std.mem.readInt(u16, b[2..4], .big);
            },
            127 => blk: {
                i = 10;
                break :blk @intCast(std.mem.readInt(u64, b[2..10], .big));
            },
            else => |n| n,
        };
        const mask = b[i..][0..4];
        i += 4;
        self.buf.clearRetainingCapacity();
        try self.buf.appendSlice(self.gpa, b[i..][0..len]);
        for (self.buf.items, 0..) |*c, j| c.* ^= mask[j & 3];
        self.pos += i + len;
        return .{ .fin = fin, .opcode = op, .payload = self.buf.items };
    }
};

test acceptKey {
    // Example from RFC 6455 section 1.3.
    try testing.expectEqualStrings("s3pPLMBiTxaQ9kYGzzhZRbK+xOo=", &acceptKey("dGhlIHNhbXBsZSBub25jZQ=="));
}

test "reads text, binary and fragmented messages" {
    const gpa = testing.allocator;
    var input: std.ArrayList(u8) = .empty;
    defer input.deinit(gpa);
    const frames = [_][]u8{
        try testFrame(gpa, true, .text, "hello"),
        try testFrame(gpa, false, .text, "frag"),
        try testFrame(gpa, true, .ping, "p"), // control frames may interleave
        try testFrame(gpa, false, .continuation, "men"),
        try testFrame(gpa, true, .continuation, "ted"),
        try testFrame(gpa, true, .binary, &.{ 0, 1, 2 }),
    };
    for (frames) |f| {
        try input.appendSlice(gpa, f);
        gpa.free(f);
    }

    var reader: Io.Reader = .fixed(input.items);
    var out: Io.Writer.Allocating = .init(gpa);
    defer out.deinit();
    var conn: Conn = .init(gpa, testing.io, &reader, &out.writer);
    defer conn.deinit();

    const m1 = (try conn.readMessage()).?;
    try testing.expectEqual(Opcode.text, m1.opcode);
    try testing.expectEqualStrings("hello", m1.data);
    const m2 = (try conn.readMessage()).?;
    try testing.expectEqualStrings("fragmented", m2.data);
    const m3 = (try conn.readMessage()).?;
    try testing.expectEqual(Opcode.binary, m3.opcode);
    try testing.expectEqualSlices(u8, &.{ 0, 1, 2 }, m3.data);
    // Input ends without a close frame.
    try testing.expectError(error.ConnectionClosed, conn.readMessage());

    // The ping got a masked pong with the same payload.
    var it: TestFrameIterator = .{ .bytes = out.written(), .gpa = gpa };
    defer it.deinit();
    const pong = (try it.next()).?;
    try testing.expectEqual(Opcode.pong, pong.opcode);
    try testing.expectEqualStrings("p", pong.payload);
}

test "writes masked frames of every length class" {
    const gpa = testing.allocator;
    var reader: Io.Reader = .fixed("");
    var out: Io.Writer.Allocating = .init(gpa);
    defer out.deinit();
    var conn: Conn = .init(gpa, testing.io, &reader, &out.writer);
    defer conn.deinit();

    const big = try gpa.alloc(u8, 70000);
    defer gpa.free(big);
    for (big, 0..) |*b, i| b.* = @truncate(i);
    const mid = big[0..300];

    try conn.writeText("hi");
    try conn.writeBinary(mid);
    try conn.writeBinary(big);

    var it: TestFrameIterator = .{ .bytes = out.written(), .gpa = gpa };
    defer it.deinit();
    const f1 = (try it.next()).?;
    try testing.expect(f1.fin);
    try testing.expectEqual(Opcode.text, f1.opcode);
    try testing.expectEqualStrings("hi", f1.payload);
    const f2 = (try it.next()).?;
    try testing.expectEqualSlices(u8, mid, f2.payload);
    const f3 = (try it.next()).?;
    try testing.expectEqualSlices(u8, big, f3.payload);
    try testing.expectEqual(@as(?TestFrameIterator.Frame, null), try it.next());
}

test "close handshake from the server" {
    const gpa = testing.allocator;
    const frame = try testFrame(gpa, true, .close, "\x03\xe8bye");
    defer gpa.free(frame);
    var reader: Io.Reader = .fixed(frame);
    var out: Io.Writer.Allocating = .init(gpa);
    defer out.deinit();
    var conn: Conn = .init(gpa, testing.io, &reader, &out.writer);
    defer conn.deinit();

    try testing.expectEqual(@as(?Message, null), try conn.readMessage());
    try testing.expectEqual(@as(?u16, 1000), conn.close_code);
    try testing.expectEqualStrings("bye", conn.closeReason());
    try testing.expectEqual(Conn.State.closed, conn.state);
    try testing.expectError(error.ConnectionClosed, conn.writeText("late"));

    var it: TestFrameIterator = .{ .bytes = out.written(), .gpa = gpa };
    defer it.deinit();
    const echo = (try it.next()).?;
    try testing.expectEqual(Opcode.close, echo.opcode);
    try testing.expectEqualSlices(u8, "\x03\xe8", echo.payload);
}

test "client close then drain" {
    const gpa = testing.allocator;
    const reply = try testFrame(gpa, true, .close, "\x03\xe8");
    defer gpa.free(reply);
    var reader: Io.Reader = .fixed(reply);
    var out: Io.Writer.Allocating = .init(gpa);
    defer out.deinit();
    var conn: Conn = .init(gpa, testing.io, &reader, &out.writer);
    defer conn.deinit();

    conn.closeAndDrain(CloseCode.normal, "done");
    try testing.expectEqual(Conn.State.closed, conn.state);
    var it: TestFrameIterator = .{ .bytes = out.written(), .gpa = gpa };
    defer it.deinit();
    const f = (try it.next()).?;
    try testing.expectEqual(Opcode.close, f.opcode);
    try testing.expectEqualSlices(u8, "\x03\xe8done", f.payload);
    // No second close frame is sent in reply to the server's echo.
    try testing.expectEqual(@as(?TestFrameIterator.Frame, null), try it.next());
}

test "rejects protocol violations" {
    const gpa = testing.allocator;
    const cases = [_][]const u8{
        "\x81\x85abcd12345", // masked server frame
        "\xc1\x01a", // RSV1 set
        "\x80\x01a", // continuation with no message
        "\x09\x01a", // fragmented ping
        "\x83\x01a", // reserved opcode
        "\x81\x02\xc3\x28", // invalid UTF-8 text
    };
    for (cases) |input| {
        var reader: Io.Reader = .fixed(input);
        var out: Io.Writer.Allocating = .init(gpa);
        defer out.deinit();
        var conn: Conn = .init(gpa, testing.io, &reader, &out.writer);
        defer conn.deinit();
        try testing.expectError(error.ProtocolError, conn.readMessage());
        try testing.expectEqual(Conn.State.closed, conn.state);
    }
}

test "enforces max_message_len across fragments" {
    const gpa = testing.allocator;
    var input: std.ArrayList(u8) = .empty;
    defer input.deinit(gpa);
    const a = try testFrame(gpa, false, .text, "12345");
    defer gpa.free(a);
    const b = try testFrame(gpa, true, .continuation, "678");
    defer gpa.free(b);
    try input.appendSlice(gpa, a);
    try input.appendSlice(gpa, b);
    var reader: Io.Reader = .fixed(input.items);
    var out: Io.Writer.Allocating = .init(gpa);
    defer out.deinit();
    var conn: Conn = .init(gpa, testing.io, &reader, &out.writer);
    conn.max_message_len = 7;
    defer conn.deinit();
    try testing.expectError(error.MessageTooLong, conn.readMessage());
}

test wsUrlFromHttp {
    const gpa = testing.allocator;
    const a = try wsUrlFromHttp(gpa, "https://api.openai.com/v1");
    defer gpa.free(a);
    try testing.expectEqualStrings("wss://api.openai.com/v1", a);
    const b = try wsUrlFromHttp(gpa, "http://localhost:8080/v1");
    defer gpa.free(b);
    try testing.expectEqualStrings("ws://localhost:8080/v1", b);
    try testing.expectError(error.InvalidUrl, wsUrlFromHttp(gpa, "ftp://x"));
}
