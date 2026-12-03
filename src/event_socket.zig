//! JSON events over a WebSocket, shared by the Realtime and Live APIs.
//!
//! Mirrors the parts of openai-node's `OpenAIRealtimeWS` and `LiveWS` that
//! are not tied to one API: building the `wss://` URL from the client's base
//! URL, sending auth headers, serializing client events and parsing server
//! events.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const Client = @import("Client.zig");
const errors = @import("errors.zig");
const websocket = @import("websocket.zig");

pub const Error = websocket.Error || error{
    /// A server message was not a JSON object with a string `type`.
    InvalidResponse,
};

/// Options shared by every socket kind.
pub const SocketOptions = struct {
    /// Added to the upgrade request after the client's own headers.
    extra_headers: []const std.http.Header = &.{},
    max_message_len: usize = websocket.default_max_message_len,
    /// Filled when the server refuses the upgrade (e.g. 401).
    error_info: ?*errors.ErrorInfo = null,
    /// Use this exact `ws://` or `wss://` URL instead of building one from
    /// the client's base URL. Credentials are sent to it, so only use URLs
    /// you trust. Like openai-node's `buildRealtimeURL`.
    url: ?[]const u8 = null,
    /// Gives up on the upgrade response after this long. 0 waits forever.
    handshake_timeout_ms: u64 = 30_000,
    /// How long `deinit` waits for the server's close reply. 0 skips it.
    close_timeout_ms: u64 = 2_000,
};

/// One server event. Owns its memory; call `deinit`.
pub const Event = struct {
    parsed: std.json.Parsed(std.json.Value),
    /// The event's `type`, e.g. `"response.output_text.delta"`.
    type: []const u8,
    /// The raw JSON text of the event.
    raw: []const u8,

    pub fn deinit(self: *Event) void {
        self.parsed.deinit();
    }

    /// The parsed JSON object.
    pub fn value(self: *const Event) std.json.Value {
        return self.parsed.value;
    }

    pub fn is(self: *const Event, event_type: []const u8) bool {
        return std.mem.eql(u8, self.type, event_type);
    }

    /// Looks up a top-level string field such as `event_id` or `delta`.
    pub fn string(self: *const Event, field: []const u8) ?[]const u8 {
        const v = self.parsed.value.object.get(field) orelse return null;
        return switch (v) {
            .string => |s| s,
            else => null,
        };
    }

    /// Parses the event into a typed struct. Unknown fields are ignored.
    /// The result lives as long as the event.
    pub fn as(self: *Event, comptime T: type) error{ OutOfMemory, InvalidResponse }!T {
        return std.json.parseFromValueLeaky(T, self.parsed.arena.allocator(), self.parsed.value, .{
            .ignore_unknown_fields = true,
        }) catch |err| switch (err) {
            error.OutOfMemory => error.OutOfMemory,
            else => error.InvalidResponse,
        };
    }
};

/// Parses a text frame into an `Event`. Fails unless it is a JSON object
/// with a string `type`.
pub fn parseEvent(gpa: Allocator, text: []const u8) error{ OutOfMemory, InvalidResponse }!Event {
    // Copy the frame once into the arena and let the parsed strings point
    // into that copy, so large audio deltas are not held twice.
    var parsed: std.json.Parsed(std.json.Value) = .{ .arena = try gpa.create(std.heap.ArenaAllocator), .value = undefined };
    parsed.arena.* = .init(gpa);
    errdefer parsed.deinit();
    const arena = parsed.arena.allocator();
    const raw = try arena.dupe(u8, text);
    parsed.value = std.json.parseFromSliceLeaky(std.json.Value, arena, raw, .{ .allocate = .alloc_if_needed }) catch |err| switch (err) {
        error.OutOfMemory => return error.OutOfMemory,
        else => return error.InvalidResponse,
    };
    const obj = switch (parsed.value) {
        .object => |o| o,
        else => return error.InvalidResponse,
    };
    const t = switch (obj.get("type") orelse return error.InvalidResponse) {
        .string => |s| s,
        else => return error.InvalidResponse,
    };
    return .{ .parsed = parsed, .type = t, .raw = raw };
}

/// A JSON event socket. `Socket` is generic over the transport so tests can
/// run it over in-memory buffers.
pub const EventSocket = struct {
    gpa: Allocator,
    conn: *websocket.Conn,
    /// Set when opened with `open`; freed by `deinit`.
    owned: ?*websocket.Socket = null,
    /// How many text frames `next` skipped because they were not a JSON
    /// object with a string `type`. openai-node reports these through its
    /// `error` listener and keeps reading; so does `next`.
    invalid_events: usize = 0,

    /// Opens a socket to `url` with the client's auth headers.
    pub fn open(client: *Client, url: []const u8, options: SocketOptions) (websocket.ConnectError)!EventSocket {
        var headers: std.ArrayList(std.http.Header) = .empty;
        defer headers.deinit(client.gpa);
        const auth = try client.authHeader(client.gpa, .{ .extra_headers = options.extra_headers });
        defer if (auth) |a| client.gpa.free(a);
        try buildHeaders(client, &headers, auth, options.extra_headers);
        const s = try websocket.connect(client.gpa, client.io, url, .{
            .headers = headers.items,
            .max_message_len = options.max_message_len,
            .error_info = options.error_info,
            // Share the client's HTTP client so the CA bundle and proxy
            // settings are loaded once. A custom transport has none.
            .http_client = if (client.std_transport) |st| &st.client else null,
            .handshake_timeout_ms = options.handshake_timeout_ms,
            .close_timeout_ms = options.close_timeout_ms,
        });
        return .{ .gpa = client.gpa, .conn = &s.conn, .owned = s };
    }

    /// Wraps an existing frame connection (used by tests).
    pub fn fromConn(gpa: Allocator, conn: *websocket.Conn) EventSocket {
        return .{ .gpa = gpa, .conn = conn };
    }

    /// Closes the socket (if open) and frees it.
    pub fn deinit(self: *EventSocket) void {
        if (self.owned) |s| s.deinit();
        self.* = undefined;
    }

    /// Serializes `event` as JSON (null fields omitted) and sends it.
    pub fn send(self: *EventSocket, event: anytype) Error!void {
        const body = try Client.encodeJson(self.gpa, event);
        defer self.gpa.free(body);
        return self.conn.writeText(body);
    }

    /// Sends an already-serialized JSON event.
    pub fn sendRaw(self: *EventSocket, json: []const u8) Error!void {
        return self.conn.writeText(json);
    }

    /// Reads the next raw message (text or binary). Null after close.
    pub fn nextMessage(self: *EventSocket) Error!?websocket.Message {
        return self.conn.readMessage();
    }

    /// Reads and parses the next text event. Binary frames are skipped, and
    /// so are text frames that are not valid events (counted in
    /// `invalid_events`), so one bad frame does not end the session.
    /// Returns null once the server closes the socket.
    pub fn next(self: *EventSocket) Error!?Event {
        while (try self.conn.readMessage()) |msg| {
            if (msg.opcode != .text) continue;
            return parseEvent(self.gpa, msg.data) catch |err| switch (err) {
                error.OutOfMemory => return error.OutOfMemory,
                error.InvalidResponse => {
                    self.invalid_events += 1;
                    continue;
                },
            };
        }
        return null;
    }

    /// Wakes a thread blocked in `next` by shutting the TCP stream down.
    /// Use it to apply your own read timeout. Thread-safe. No effect on
    /// sockets made with `fromConn`.
    pub fn interrupt(self: *EventSocket) void {
        if (self.owned) |s| s.interrupt();
    }

    /// Starts the closing handshake with code 1000.
    pub fn close(self: *EventSocket) Error!void {
        return self.conn.close(websocket.CloseCode.normal, "OK");
    }

    /// The close code the server sent, if any.
    pub fn closeCode(self: *const EventSocket) ?u16 {
        return self.conn.close_code;
    }
};

/// Same headers `Client.send` uses: auth, org, project, user agent and the
/// client's default headers, then `extra` (later names win).
fn buildHeaders(client: *Client, headers: *std.ArrayList(std.http.Header), auth: ?[]const u8, extra: []const std.http.Header) Allocator.Error!void {
    const gpa = client.gpa;
    if (auth) |a| try headers.append(gpa, .{ .name = "Authorization", .value = a });
    try headers.append(gpa, .{ .name = "User-Agent", .value = "zigai-sdk/" ++ Client.version });
    if (client.organization) |org| try headers.append(gpa, .{ .name = "OpenAI-Organization", .value = org });
    if (client.project) |p| try headers.append(gpa, .{ .name = "OpenAI-Project", .value = p });
    try appendOverriding(gpa, headers, client.default_headers);
    try appendOverriding(gpa, headers, extra);
}

fn appendOverriding(gpa: Allocator, list: *std.ArrayList(std.http.Header), extra: []const std.http.Header) Allocator.Error!void {
    outer: for (extra) |h| {
        for (list.items) |*existing| {
            if (std.ascii.eqlIgnoreCase(existing.name, h.name)) {
                existing.* = h;
                continue :outer;
            }
        }
        try list.append(gpa, h);
    }
}

/// A query parameter for `buildUrl`. Null values are skipped.
pub const Query = struct { name: []const u8, value: ?[]const u8 };

/// Builds `ws(s)://<base_url><path>?<query>`. `path` must already be
/// escaped (use `Client.pathSegment` for ids). Caller owns the result.
pub fn buildUrl(gpa: Allocator, base_url: []const u8, path: []const u8, query: []const Query) (Allocator.Error || error{InvalidUrl})![]u8 {
    const base = try websocket.wsUrlFromHttp(gpa, std.mem.trimEnd(u8, base_url, "/"));
    defer gpa.free(base);
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    try out.appendSlice(gpa, base);
    try out.appendSlice(gpa, path);
    var first = true;
    for (query) |q| {
        const v = q.value orelse continue;
        try out.append(gpa, if (first) '?' else '&');
        first = false;
        try percentEncode(gpa, &out, q.name);
        try out.append(gpa, '=');
        try percentEncode(gpa, &out, v);
    }
    return out.toOwnedSlice(gpa);
}

fn percentEncode(gpa: Allocator, out: *std.ArrayList(u8), s: []const u8) Allocator.Error!void {
    for (s) |c| {
        if (std.ascii.isAlphanumeric(c) or std.mem.findScalar(u8, "-._~", c) != null) {
            try out.append(gpa, c);
        } else {
            try out.print(gpa, "%{X:0>2}", .{c});
        }
    }
}

/// In-memory server for tests: feeds queued server frames to the client and
/// records the frames the client sends.
pub const TestServer = struct {
    gpa: Allocator,
    input: std.ArrayList(u8) = .empty,
    reader: Io.Reader = undefined,
    output: Io.Writer.Allocating = undefined,
    conn: websocket.Conn = undefined,

    pub fn init(gpa: Allocator) TestServer {
        return .{ .gpa = gpa };
    }

    /// Queues a text frame for the client to read.
    pub fn queueText(self: *TestServer, text: []const u8) !void {
        const f = try websocket.testFrame(self.gpa, true, .text, text);
        defer self.gpa.free(f);
        try self.input.appendSlice(self.gpa, f);
    }

    pub fn queueFrame(self: *TestServer, fin: bool, op: websocket.Opcode, payload: []const u8) !void {
        const f = try websocket.testFrame(self.gpa, fin, op, payload);
        defer self.gpa.free(f);
        try self.input.appendSlice(self.gpa, f);
    }

    /// Call after queueing frames. `self` must not move afterwards.
    pub fn start(self: *TestServer, io: Io) *websocket.Conn {
        self.reader = .fixed(self.input.items);
        self.output = .init(self.gpa);
        self.conn = .init(self.gpa, io, &self.reader, &self.output.writer);
        return &self.conn;
    }

    /// The text payloads of the client's frames, in order. Caller frees
    /// the outer slice and each item.
    pub fn sentTexts(self: *TestServer) ![][]u8 {
        var it: websocket.TestFrameIterator = .{ .bytes = self.output.written(), .gpa = self.gpa };
        defer it.deinit();
        var list: std.ArrayList([]u8) = .empty;
        errdefer {
            for (list.items) |s| self.gpa.free(s);
            list.deinit(self.gpa);
        }
        while (try it.next()) |f| {
            if (f.opcode != .text) continue;
            try list.append(self.gpa, try self.gpa.dupe(u8, f.payload));
        }
        return list.toOwnedSlice(self.gpa);
    }

    pub fn freeTexts(self: *TestServer, texts: [][]u8) void {
        for (texts) |s| self.gpa.free(s);
        self.gpa.free(texts);
    }

    pub fn deinit(self: *TestServer) void {
        self.conn.deinit();
        self.output.deinit();
        self.input.deinit(self.gpa);
    }
};

// Tests

const testing = std.testing;

test buildUrl {
    const gpa = testing.allocator;
    const a = try buildUrl(gpa, "https://api.openai.com/v1/", "/realtime", &.{
        .{ .name = "model", .value = "gpt-realtime" },
        .{ .name = "intent", .value = null },
    });
    defer gpa.free(a);
    try testing.expectEqualStrings("wss://api.openai.com/v1/realtime?model=gpt-realtime", a);

    const b = try buildUrl(gpa, "http://localhost:8080/v1", "/realtime", &.{
        .{ .name = "call_id", .value = "rtc_a b&c" },
    });
    defer gpa.free(b);
    try testing.expectEqualStrings("ws://localhost:8080/v1/realtime?call_id=rtc_a%20b%26c", b);
}

test parseEvent {
    const gpa = testing.allocator;
    var ev = try parseEvent(gpa, "{\"type\":\"session.created\",\"event_id\":\"ev_1\",\"n\":3}");
    defer ev.deinit();
    try testing.expect(ev.is("session.created"));
    try testing.expectEqualStrings("ev_1", ev.string("event_id").?);
    const T = struct { event_id: []const u8, n: u32 };
    const t = try ev.as(T);
    try testing.expectEqual(@as(u32, 3), t.n);

    try testing.expectError(error.InvalidResponse, parseEvent(gpa, "not json"));
    try testing.expectError(error.InvalidResponse, parseEvent(gpa, "[1]"));
    try testing.expectError(error.InvalidResponse, parseEvent(gpa, "{\"type\":1}"));
    try testing.expectError(error.InvalidResponse, parseEvent(gpa, "{\"x\":1}"));
}

test "EventSocket sends JSON and reads events" {
    const gpa = testing.allocator;
    var server: TestServer = .init(gpa);
    defer server.deinit();
    try server.queueText("{\"type\":\"a\"}");
    try server.queueFrame(true, .binary, "skip me");
    try server.queueText("not json");
    try server.queueText("{\"no_type\":1}");
    try server.queueText("{\"type\":\"b\"}");
    try server.queueFrame(true, .close, "\x03\xe8");

    var sock: EventSocket = .fromConn(gpa, server.start(testing.io));
    defer sock.deinit();
    try sock.send(.{ .type = "hello", .skip = @as(?u8, null) });

    var e1 = (try sock.next()).?;
    defer e1.deinit();
    try testing.expect(e1.is("a"));
    var e2 = (try sock.next()).?;
    defer e2.deinit();
    try testing.expect(e2.is("b"));
    try testing.expectEqual(@as(usize, 2), sock.invalid_events);
    try testing.expectEqual(@as(?Event, null), try sock.next());
    try testing.expectEqual(@as(?u16, 1000), sock.closeCode());

    const sent = try server.sentTexts();
    defer server.freeTexts(sent);
    try testing.expectEqual(@as(usize, 1), sent.len);
    try testing.expectEqualStrings("{\"type\":\"hello\"}", sent[0]);
}
