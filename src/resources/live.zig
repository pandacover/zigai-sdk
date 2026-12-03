//! Live API, ported from openai-node's `client.live`.
//!
//! REST: `create` (start a WebRTC session) and `sessions()` with
//! `accept`, `downloadRecording`, `fork`, `hangup`, `refer` and `reject`.
//!
//! WebSocket: `connect` opens a Live session over a WebSocket,
//! `connectSideband` attaches to a running session (for example a WebRTC
//! or SIP call) and `connectFork` opens a fork of a session.
//!
//! ```zig
//! var live: zigai.live.Live = .{ .client = &client };
//! var conn = try live.connect(.{});
//! defer conn.deinit();
//! try conn.send(zigai.live.SessionStartEvent{ .session = .{ .model = "gpt-live-1" } });
//! while (try conn.next()) |msg| switch (msg) {
//!     .event => |event| {
//!         var ev = event;
//!         defer ev.deinit();
//!         ...
//!     },
//!     .raw => |r| { ... },
//! };
//! ```

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");
const transport = @import("../transport.zig");
const event_socket = @import("../event_socket.zig");
const websocket = @import("../websocket.zig");
const realtime = @import("realtime.zig");

pub const Event = event_socket.Event;
pub const SocketOptions = event_socket.SocketOptions;
pub const ConnectError = websocket.ConnectError;

/// `client.live`.
pub const Live = struct {
    client: *Client,

    pub fn sessions(self: Live) Sessions {
        return .{ .client = self.client };
    }

    /// `POST /live/sessions`. Starts a WebRTC Live session from an SDP offer.
    pub fn create(self: Live, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(CreateResponse) {
        return self.client.post(CreateResponse, "/live/sessions", params, opts);
    }

    /// Opens a Live WebSocket session at `/live/sessions`. Send a
    /// `SessionStartEvent` first.
    pub fn connect(self: Live, options: SocketOptions) ConnectError!Connection {
        return Connection.open(self.client, "/live/sessions", options);
    }

    /// Attaches to a running session at `/live/sessions/{id}/attach`.
    pub fn connectSideband(self: Live, session_id: []const u8, options: SocketOptions) ConnectError!Connection {
        return self.connectTo(session_id, "/attach", options);
    }

    /// Opens a fork at `/live/sessions/{id}/fork`. Send a
    /// `ForkSessionStartEvent` first.
    pub fn connectFork(self: Live, session_id: []const u8, options: SocketOptions) ConnectError!Connection {
        return self.connectTo(session_id, "/fork", options);
    }

    fn connectTo(self: Live, session_id: []const u8, suffix: []const u8, options: SocketOptions) ConnectError!Connection {
        const gpa = self.client.gpa;
        const path = try sessionPath(gpa, session_id, suffix);
        defer gpa.free(path);
        return Connection.open(self.client, path, options);
    }
};

fn sessionPath(gpa: Allocator, session_id: []const u8, suffix: []const u8) error{ OutOfMemory, InvalidPathSegment }![]u8 {
    const seg = try Client.pathSegment(gpa, session_id);
    defer gpa.free(seg);
    return std.mem.concat(gpa, u8, &.{ "/live/sessions/", seg, suffix });
}

/// A message from a Live socket. Valid events become `event`. Binary frames,
/// text that is not JSON, and JSON that is not a usable event (no string
/// `type`, or a reserved type name) become `raw`, so one bad frame never
/// ends the session.
pub const Message = union(enum) {
    event: Event,
    /// Valid until the next `next` call.
    raw: struct { data: []const u8, binary: bool },
};

/// An open Live WebSocket. Call `deinit` to close it.
pub const Connection = struct {
    socket: event_socket.EventSocket,

    pub fn open(client: *Client, path: []const u8, options: SocketOptions) ConnectError!Connection {
        const gpa = client.gpa;
        const url = if (options.url) |u|
            try gpa.dupe(u8, u)
        else
            try event_socket.buildUrl(gpa, client.base_url, path, &.{});
        defer gpa.free(url);
        return .{ .socket = try .open(client, url, options) };
    }

    /// Wraps an existing frame connection (used by tests).
    pub fn fromConn(gpa: Allocator, conn: *websocket.Conn) Connection {
        return .{ .socket = .fromConn(gpa, conn) };
    }

    pub fn deinit(self: *Connection) void {
        self.socket.deinit();
    }

    /// Sends any client event, e.g. `SessionStartEvent{...}`, as JSON.
    pub fn send(self: *Connection, event: anytype) event_socket.Error!void {
        return self.socket.send(event);
    }

    pub fn sendRaw(self: *Connection, json: []const u8) event_socket.Error!void {
        return self.socket.sendRaw(json);
    }

    /// Sends a binary frame, like openai-node's `sendRaw` with bytes.
    pub fn sendBinary(self: *Connection, data: []const u8) event_socket.Error!void {
        return self.socket.conn.writeBinary(data);
    }

    /// The next message, or null once the socket closes.
    pub fn next(self: *Connection) event_socket.Error!?Message {
        const msg = (try self.socket.nextMessage()) orelse return null;
        if (msg.opcode != .text) return .{ .raw = .{ .data = msg.data, .binary = true } };
        const raw: Message = .{ .raw = .{ .data = msg.data, .binary = false } };

        var ev = event_socket.parseEvent(self.socket.gpa, msg.data) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            error.InvalidResponse => return raw,
        };
        for (reserved_types) |r| {
            if (std.mem.eql(u8, ev.type, r)) {
                ev.deinit();
                return raw;
            }
        }
        return .{ .event = ev };
    }

    /// Wakes a thread blocked in `next`. See `EventSocket.interrupt`.
    pub fn interrupt(self: *Connection) void {
        self.socket.interrupt();
    }

    pub fn close(self: *Connection) event_socket.Error!void {
        return self.socket.close();
    }

    /// Base64-encodes raw audio and sends `session.input_audio.append`.
    pub fn appendInputAudio(self: *Connection, audio: []const u8) event_socket.Error!void {
        const gpa = self.socket.gpa;
        const enc = std.base64.standard.Encoder;
        const b64 = try gpa.alloc(u8, enc.calcSize(audio.len));
        defer gpa.free(b64);
        _ = enc.encode(b64, audio);
        return self.send(InputAudioAppendEvent{ .audio = b64 });
    }
};

/// Event types openai-node refuses because they clash with its emitter's
/// own events.
const reserved_types = [_][]const u8{ "raw", "close", "event", "reconnecting", "reconnected", "open" };

// Session config

pub const AudioFormat = struct {
    /// "audio/pcm" (rate 16000 or 24000), "audio/pcmu" or "audio/pcma".
    type: []const u8 = "audio/pcm",
    rate: ?u32 = null,
};

pub const AudioOutput = struct {
    /// A built-in voice name. Pass a custom voice through `voice_config`.
    voice: ?[]const u8 = null,
};

pub const SessionAudio = struct {
    format: ?AudioFormat = null,
    output: ?AudioOutput = null,
};

/// Live session config (`SessionConfig` / `MediaSessionConfig`). Null fields
/// are omitted.
pub const SessionConfig = struct {
    /// e.g. "gpt-live-1".
    model: []const u8,
    audio: ?SessionAudio = null,
    instructions: ?[]const u8 = null,
    store: ?bool = null,
    safety_identifier: ?[]const u8 = null,
    /// Seconds of inactivity before the session closes (WebRTC sessions).
    idle_timeout_s: ?u32 = null,
    client: ?std.json.Value = null,
    /// Client, Responses or Decisions delegation config.
    delegation: ?std.json.Value = null,
    /// Initial conversation items.
    input: ?std.json.Value = null,
    triggers: ?std.json.Value = null,
    wake_policy: ?std.json.Value = null,
};

pub const SessionUpdateConfig = struct {
    delegation: ?std.json.Value = null,
    triggers: ?std.json.Value = null,
};

pub const ForkSessionConfig = struct {
    audio: ?SessionAudio = null,
    client: ?std.json.Value = null,
    delegation: ?std.json.Value = null,
    store: ?bool = null,
};

// Client events

pub const SessionStartEvent = struct {
    type: []const u8 = "session.start",
    event_id: ?[]const u8 = null,
    session: SessionConfig,
};

/// `session.start` on a fork socket.
pub const ForkSessionStartEvent = struct {
    type: []const u8 = "session.start",
    event_id: ?[]const u8 = null,
    session: ForkSessionConfig = .{},
};

pub const SessionUpdateEvent = struct {
    type: []const u8 = "session.update",
    event_id: ?[]const u8 = null,
    session: SessionUpdateConfig,
};

pub const InputAudioAppendEvent = struct {
    type: []const u8 = "session.input_audio.append",
    event_id: ?[]const u8 = null,
    /// Base64-encoded audio.
    audio: []const u8,
};

pub const InputAudioMuteEvent = struct {
    type: []const u8 = "session.input_audio.mute",
    event_id: ?[]const u8 = null,
};

pub const InputAudioUnmuteEvent = struct {
    type: []const u8 = "session.input_audio.unmute",
    event_id: ?[]const u8 = null,
};

pub const OutputAudioFixturePlayEvent = struct {
    type: []const u8 = "session.output_audio.fixture.play",
    event_id: ?[]const u8 = null,
    /// Base64-encoded audio.
    audio: []const u8,
};

/// Shared shape of `session.instructions.append`, `session.thinking.append`
/// and `session.commentary.append`. `delegation_id` is always sent, as
/// null when unset, because the API requires the field.
fn ContextAppend(comptime type_name: []const u8) type {
    return struct {
        content: []const u8,
        delegation_id: ?[]const u8 = null,
        event_id: ?[]const u8 = null,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            try jw.beginObject();
            try jw.objectField("type");
            try jw.write(type_name);
            if (self.event_id) |id| {
                try jw.objectField("event_id");
                try jw.write(id);
            }
            try jw.objectField("content");
            try jw.write(self.content);
            try jw.objectField("delegation_id");
            try jw.write(self.delegation_id);
            try jw.endObject();
        }
    };
}

pub const InstructionsAppendEvent = ContextAppend("session.instructions.append");
pub const ThinkingAppendEvent = ContextAppend("session.thinking.append");
pub const CommentaryAppendEvent = ContextAppend("session.commentary.append");

pub const DecisionCreateEvent = struct {
    type: []const u8 = "decision.create",
    event_id: []const u8,
};

pub const DecisionItemCreateEvent = struct {
    type: []const u8 = "decision.item.create",
    event_id: ?[]const u8 = null,
    item: std.json.Value,
};

pub const DecisionItemDeleteEvent = struct {
    type: []const u8 = "decision.item.delete",
    event_id: ?[]const u8 = null,
    item_id: []const u8,
};

pub const ResponseItemCreateEvent = struct {
    type: []const u8 = "response.item.create",
    event_id: ?[]const u8 = null,
    /// A Responses API input item.
    item: std.json.Value,
};

pub const ResponseCreateEvent = struct {
    type: []const u8 = "response.create",
    event_id: ?[]const u8 = null,
};

pub const SessionCloseEvent = struct {
    type: []const u8 = "session.close",
    event_id: ?[]const u8 = null,
};

/// Sideband only: send DTMF digits on a SIP call.
pub const TransportDtmfSendEvent = struct {
    type: []const u8 = "transport.dtmf.send",
    event_id: ?[]const u8 = null,
    event: []const u8,
};

// Server events. Parse with `event.as(T)`.

pub const ErrorDetails = struct {
    code: []const u8 = "",
    message: []const u8 = "",
    type: []const u8 = "",
    client_event_id: ?[]const u8 = null,
    param: ?[]const u8 = null,
};

/// `type: "error"`.
pub const ErrorEvent = struct {
    event_id: []const u8 = "",
    client_event_id: ?[]const u8 = null,
    @"error": ErrorDetails,
};

/// `type: "info"`.
pub const InfoEvent = struct {
    event_id: []const u8 = "",
    code: []const u8 = "",
    message: []const u8 = "",
};

pub const SessionResource = struct {
    id: []const u8,
    expires_at: i64 = 0,
    model: []const u8 = "",
    status: []const u8 = "",
    instructions: ?[]const u8 = null,
    store: ?bool = null,
    audio: ?std.json.Value = null,
    delegation: ?std.json.Value = null,
};

/// `session.started` and `session.updated`.
pub const SessionEvent = struct {
    event_id: []const u8 = "",
    client_event_id: ?[]const u8 = null,
    session: SessionResource,
};

pub const SessionUsage = struct {
    seconds: f64 = 0,
    active_seconds: ?f64 = null,
    paused_seconds: ?f64 = null,
};

/// `session.closed`.
pub const SessionClosedEvent = struct {
    event_id: []const u8 = "",
    /// "close_requested", "expired", "content", "remote_hangup",
    /// "connection_lost".
    reason: []const u8 = "",
    session: ?SessionResource = null,
    usage: ?SessionUsage = null,
};

/// `session.output_audio.delta`. `delta` is base64 audio.
pub const OutputAudioDeltaEvent = struct {
    delta: []const u8,
    start_ms: ?u64 = null,
    end_ms: ?u64 = null,
};

/// `session.input_transcript.delta` and `session.output_transcript.delta`.
pub const TranscriptDeltaEvent = struct {
    event_id: []const u8 = "",
    delta: []const u8,
    start_ms: u64 = 0,
    end_ms: u64 = 0,
};

/// `session.delegation.created`.
pub const DelegationCreatedEvent = struct {
    event_id: []const u8 = "",
    offset_ms: u64 = 0,
    delegation: struct {
        id: []const u8,
        /// "client", "responses" or "decisions".
        target: []const u8 = "",
        response_id: ?[]const u8 = null,
    },
};

/// `response.event`: a Responses API event forwarded by the session.
pub const ResponseEvent = struct {
    event_id: []const u8 = "",
    delegation_id: ?[]const u8 = null,
    event: std.json.Value,
};

/// `decision.event`.
pub const DecisionEvent = struct {
    event_id: []const u8 = "",
    delegation_id: ?[]const u8 = null,
    trigger_id: ?[]const u8 = null,
    event: std.json.Value,
};

// REST

pub const WebRtcTransport = struct {
    /// The SDP offer (request) or answer (response).
    sdp: []const u8,
    type: []const u8 = "webrtc",
};

pub const CreateParams = struct {
    session: SessionConfig,
    transport: WebRtcTransport,
};

pub const CreateResponse = struct {
    session: struct { id: []const u8 },
    transport: WebRtcTransport,
};

pub const AcceptParams = struct {
    session: AcceptSession,
};

/// Session config for accepting an incoming call.
pub const AcceptSession = struct {
    model: []const u8,
    type: []const u8 = "live",
    audio: ?struct { output: ?AudioOutput = null } = null,
    instructions: ?[]const u8 = null,
    store: ?bool = null,
    safety_identifier: ?[]const u8 = null,
    delegation: ?std.json.Value = null,
    input: ?std.json.Value = null,
    triggers: ?std.json.Value = null,
};

pub const ForkParams = struct {
    transport: WebRtcTransport,
    session: ?std.json.Value = null,
};

pub const ForkResponse = CreateResponse;

pub const ReferParams = struct {
    target_uri: []const u8,
};

pub const RejectParams = struct {
    status_code: u16,
};

/// `client.live.sessions`.
pub const Sessions = struct {
    client: *Client,

    /// `POST /live/sessions/{id}/accept`.
    pub fn accept(self: Sessions, session_id: []const u8, params: AcceptParams, opts: Client.RequestOptions) Client.Error!void {
        return realtime.postVoid(self.client, "/live/sessions/", session_id, "/accept", params, opts);
    }

    /// `POST /live/sessions/{id}/hangup`.
    pub fn hangup(self: Sessions, session_id: []const u8, opts: Client.RequestOptions) Client.Error!void {
        return realtime.postVoid(self.client, "/live/sessions/", session_id, "/hangup", null, opts);
    }

    /// `POST /live/sessions/{id}/refer`.
    pub fn refer(self: Sessions, session_id: []const u8, params: ReferParams, opts: Client.RequestOptions) Client.Error!void {
        return realtime.postVoid(self.client, "/live/sessions/", session_id, "/refer", params, opts);
    }

    /// `POST /live/sessions/{id}/reject`.
    pub fn reject(self: Sessions, session_id: []const u8, params: RejectParams, opts: Client.RequestOptions) Client.Error!void {
        return realtime.postVoid(self.client, "/live/sessions/", session_id, "/reject", params, opts);
    }

    /// `POST /live/sessions/{id}/fork`. Forks a session onto a new WebRTC
    /// connection.
    pub fn fork(self: Sessions, session_id: []const u8, params: ForkParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ForkResponse) {
        const gpa = self.client.gpa;
        const path = try sessionPath(gpa, session_id, "/fork");
        defer gpa.free(path);
        return self.client.post(ForkResponse, path, params, opts);
    }

    /// `GET /live/sessions/{id}/content`. Returns the streaming response;
    /// read the recording from `res.body` and call `res.close()`.
    pub fn downloadRecording(self: Sessions, session_id: []const u8, opts: Client.RequestOptions) Client.Error!*transport.Response {
        const gpa = self.client.gpa;
        const path = try sessionPath(gpa, session_id, "/content");
        defer gpa.free(path);
        const headers = try realtime.withHeaders(gpa, &.{.{ .name = "Accept", .value = "application/binary" }}, opts.extra_headers);
        defer gpa.free(headers);
        var o = opts;
        o.extra_headers = headers;
        return self.client.send(.GET, path, null, o);
    }
};

// Tests

const testing = std.testing;
const MockTransport = transport.MockTransport;

fn testClient(mock: *MockTransport) !Client {
    return Client.init(testing.allocator, testing.io, .{ .api_key = "sk-test", .transport = mock.transport() });
}

test "client event JSON shapes" {
    const gpa = testing.allocator;
    const cases = .{
        .{
            SessionStartEvent{ .session = .{
                .model = "gpt-live-1",
                .instructions = "Be kind",
                .audio = .{ .format = .{ .rate = 24000 }, .output = .{ .voice = "marin" } },
            } },
            \\{"type":"session.start","session":{"model":"gpt-live-1","audio":{"format":{"type":"audio/pcm","rate":24000},"output":{"voice":"marin"}},"instructions":"Be kind"}}
            ,
        },
        .{ InputAudioMuteEvent{}, "{\"type\":\"session.input_audio.mute\"}" },
        .{ ThinkingAppendEvent{ .content = "ctx" }, "{\"type\":\"session.thinking.append\",\"content\":\"ctx\",\"delegation_id\":null}" },
        .{
            CommentaryAppendEvent{ .content = "done", .delegation_id = "del_1", .event_id = "e1" },
            "{\"type\":\"session.commentary.append\",\"event_id\":\"e1\",\"content\":\"done\",\"delegation_id\":\"del_1\"}",
        },
        .{ ForkSessionStartEvent{}, "{\"type\":\"session.start\",\"session\":{}}" },
        .{ TransportDtmfSendEvent{ .event = "1" }, "{\"type\":\"transport.dtmf.send\",\"event\":\"1\"}" },
        .{ SessionCloseEvent{}, "{\"type\":\"session.close\"}" },
    };
    inline for (cases) |c| {
        const json = try Client.encodeJson(gpa, c[0]);
        defer gpa.free(json);
        try testing.expectEqualStrings(c[1], json);
    }
}

test "connection returns events and raw messages" {
    const gpa = testing.allocator;
    var server: event_socket.TestServer = .init(gpa);
    defer server.deinit();
    try server.queueText(
        \\{"type":"session.started","event_id":"ev_1","session":{"id":"live_1","expires_at":10,"model":"gpt-live-1","status":"active"}}
    );
    try server.queueText(
        \\{"type":"session.output_transcript.delta","event_id":"ev_2","delta":"Hi","start_ms":0,"end_ms":120}
    );
    try server.queueFrame(true, .binary, &.{ 9, 8 });
    try server.queueText("not json");
    try server.queueText(
        \\{"type":"error","event_id":"ev_3","error":{"code":"bad","message":"nope","type":"invalid_request_error"}}
    );
    try server.queueText("{\"type\":\"open\"}");
    try server.queueFrame(true, .close, "\x03\xe8");

    var conn: Connection = .fromConn(gpa, server.start(testing.io));
    defer conn.deinit();
    try conn.send(SessionStartEvent{ .session = .{ .model = "gpt-live-1" } });
    try conn.appendInputAudio("abc");

    var m1 = (try conn.next()).?;
    defer m1.event.deinit();
    const started = try m1.event.as(SessionEvent);
    try testing.expectEqualStrings("live_1", started.session.id);

    var m2 = (try conn.next()).?;
    defer m2.event.deinit();
    try testing.expectEqualStrings("Hi", (try m2.event.as(TranscriptDeltaEvent)).delta);

    const m3 = (try conn.next()).?;
    try testing.expect(m3.raw.binary);
    try testing.expectEqualSlices(u8, &.{ 9, 8 }, m3.raw.data);

    const m4 = (try conn.next()).?;
    try testing.expect(!m4.raw.binary);
    try testing.expectEqualStrings("not json", m4.raw.data);

    var m5 = (try conn.next()).?;
    defer m5.event.deinit();
    try testing.expectEqualStrings("nope", (try m5.event.as(ErrorEvent)).@"error".message);

    // A reserved type name comes back raw instead of ending the session.
    const m6 = (try conn.next()).?;
    try testing.expectEqualStrings("{\"type\":\"open\"}", m6.raw.data);
    try testing.expectEqual(@as(?Message, null), try conn.next());

    const sent = try server.sentTexts();
    defer server.freeTexts(sent);
    try testing.expectEqualStrings("{\"type\":\"session.start\",\"session\":{\"model\":\"gpt-live-1\"}}", sent[0]);
    try testing.expectEqualStrings("{\"type\":\"session.input_audio.append\",\"audio\":\"YWJj\"}", sent[1]);
}

test "socket URLs" {
    const gpa = testing.allocator;
    const a = try event_socket.buildUrl(gpa, "https://api.openai.com/v1", "/live/sessions", &.{});
    defer gpa.free(a);
    try testing.expectEqualStrings("wss://api.openai.com/v1/live/sessions", a);
    const p = try sessionPath(gpa, "live 1", "/attach");
    defer gpa.free(p);
    try testing.expectEqualStrings("/live/sessions/live%201/attach", p);
    try testing.expectError(error.InvalidPathSegment, sessionPath(gpa, "..", "/fork"));
}

test "create and sessions REST methods" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const answer =
        \\{"session":{"id":"live_1"},"transport":{"sdp":"v=0 answer","type":"webrtc"}}
    ;
    try mock.reply(.{ .body = answer });
    for (0..4) |_| try mock.reply(.{});
    try mock.reply(.{ .body = answer });
    try mock.reply(.{ .body = "RIFFdata" });
    var client = try testClient(&mock);
    defer client.deinit();
    const live: Live = .{ .client = &client };

    const created = try live.create(.{
        .session = .{ .model = "gpt-live-1" },
        .transport = .{ .sdp = "v=0 offer" },
    }, .{});
    defer created.deinit();
    try testing.expectEqualStrings("live_1", created.value.session.id);
    try testing.expectEqualStrings("v=0 answer", created.value.transport.sdp);

    const s = live.sessions();
    try s.accept("live_1", .{ .session = .{ .model = "gpt-live-1" } }, .{});
    try s.hangup("live_1", .{});
    try s.refer("live_1", .{ .target_uri = "sip:a@b" }, .{});
    try s.reject("live_1", .{ .status_code = 486 }, .{});
    const forked = try s.fork("live_1", .{ .transport = .{ .sdp = "v=0 offer2" } }, .{});
    defer forked.deinit();
    const rec = try s.downloadRecording("live_1", .{});
    const bytes = try rec.readAll(testing.allocator, 1024);
    defer testing.allocator.free(bytes);
    rec.close();
    try testing.expectEqualStrings("RIFFdata", bytes);

    const r = mock.requests.items;
    const base = "https://api.openai.com/v1/live/sessions";
    try testing.expectEqualStrings(base, r[0].url);
    try testing.expectEqualStrings(
        \\{"session":{"model":"gpt-live-1"},"transport":{"sdp":"v=0 offer","type":"webrtc"}}
    , r[0].body.?);
    try testing.expectEqualStrings(base ++ "/live_1/accept", r[1].url);
    try testing.expectEqualStrings("{\"session\":{\"model\":\"gpt-live-1\",\"type\":\"live\"}}", r[1].body.?);
    try testing.expectEqualStrings(base ++ "/live_1/hangup", r[2].url);
    try testing.expectEqualStrings(base ++ "/live_1/refer", r[3].url);
    try testing.expectEqualStrings(base ++ "/live_1/reject", r[4].url);
    try testing.expectEqualStrings("{\"status_code\":486}", r[4].body.?);
    try testing.expectEqualStrings(base ++ "/live_1/fork", r[5].url);
    try testing.expectEqualStrings(base ++ "/live_1/content", r[6].url);
    try testing.expectEqual(std.http.Method.GET, r[6].method);
    try testing.expectEqualStrings("application/binary", r[6].header("Accept").?);
}
