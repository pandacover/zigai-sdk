//! Realtime API, ported from openai-node's `client.realtime` and
//! `openai/realtime/ws`.
//!
//! REST: `clientSecrets().create`, `calls().create/accept/hangup/refer/reject`
//! and `translations().clientSecrets().create`.
//!
//! WebSocket: `connect` opens a model session, a transcription session or a
//! sideband connection to an existing call. `connectTranslation` opens a
//! realtime translation session.
//!
//! ```zig
//! var rt: zigai.realtime.Realtime = .{ .client = &client };
//! var conn = try rt.connect(.{ .model = "gpt-realtime" }, .{});
//! defer conn.deinit();
//! try conn.send(zigai.realtime.SessionUpdateEvent{ .session = .{ .output_modalities = &.{"text"} } });
//! try conn.sendUserText("Say hello");
//! try conn.send(zigai.realtime.ResponseCreateEvent{});
//! while (try conn.next()) |event| {
//!     var ev = event;
//!     defer ev.deinit();
//!     if (ev.is("response.output_text.delta")) { ... }
//! }
//! ```

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");
const transport = @import("../transport.zig");
const event_socket = @import("../event_socket.zig");
const websocket = @import("../websocket.zig");

pub const Event = event_socket.Event;
pub const SocketOptions = event_socket.SocketOptions;
pub const ConnectError = websocket.ConnectError || error{InvalidConnectTarget};

/// `client.realtime`.
pub const Realtime = struct {
    client: *Client,

    pub fn clientSecrets(self: Realtime) ClientSecrets {
        return .{ .client = self.client };
    }

    pub fn calls(self: Realtime) Calls {
        return .{ .client = self.client };
    }

    pub fn translations(self: Realtime) Translations {
        return .{ .client = self.client };
    }

    /// Opens a Realtime WebSocket. Pass exactly one of `model`,
    /// `intent = .transcription` or `call_id`.
    pub fn connect(self: Realtime, target: ConnectTarget, options: SocketOptions) ConnectError!Connection {
        return Connection.open(self.client, target, options);
    }

    /// Opens a realtime translation WebSocket for `model`.
    pub fn connectTranslation(self: Realtime, model: []const u8, options: SocketOptions) ConnectError!Connection {
        if (model.len == 0) return error.InvalidConnectTarget;
        const url = try ownedUrl(self.client, options, "/realtime/translations", &.{.{ .name = "model", .value = model }});
        defer self.client.gpa.free(url);
        return .{ .socket = try .open(self.client, url, options) };
    }
};

/// What a Realtime socket connects to. Exactly one field must be set.
pub const ConnectTarget = struct {
    /// Start a new session with this model, e.g. "gpt-realtime".
    model: ?[]const u8 = null,
    /// Start a transcription-only session.
    intent: ?enum { transcription } = null,
    /// Attach to an existing call over a sideband control connection.
    call_id: ?[]const u8 = null,
};

/// Builds the Realtime WebSocket URL, like openai-node's `buildRealtimeURL`.
/// Caller owns the result.
pub fn buildUrl(gpa: Allocator, base_url: []const u8, target: ConnectTarget) (Allocator.Error || error{ InvalidUrl, InvalidConnectTarget })![]u8 {
    const set = @as(u8, @intFromBool(target.model != null)) +
        @intFromBool(target.intent != null) + @intFromBool(target.call_id != null);
    if (set != 1) return error.InvalidConnectTarget;
    if (target.model) |m| if (m.len == 0) return error.InvalidConnectTarget;
    if (target.call_id) |c| if (c.len == 0) return error.InvalidConnectTarget;
    return event_socket.buildUrl(gpa, base_url, "/realtime", &.{
        .{ .name = "call_id", .value = target.call_id },
        .{ .name = "intent", .value = if (target.intent != null) "transcription" else null },
        .{ .name = "model", .value = target.model },
    });
}

fn ownedUrl(client: *Client, options: SocketOptions, path: []const u8, query: []const event_socket.Query) ![]u8 {
    if (options.url) |u| return client.gpa.dupe(u8, u);
    return event_socket.buildUrl(client.gpa, client.base_url, path, query);
}

/// An open Realtime WebSocket. Call `deinit` to close it.
pub const Connection = struct {
    socket: event_socket.EventSocket,

    pub fn open(client: *Client, target: ConnectTarget, options: SocketOptions) ConnectError!Connection {
        const url = if (options.url) |u|
            try client.gpa.dupe(u8, u)
        else
            try buildUrl(client.gpa, client.base_url, target);
        defer client.gpa.free(url);
        return .{ .socket = try .open(client, url, options) };
    }

    /// Wraps an existing frame connection (used by tests).
    pub fn fromConn(gpa: Allocator, conn: *websocket.Conn) Connection {
        return .{ .socket = .fromConn(gpa, conn) };
    }

    pub fn deinit(self: *Connection) void {
        self.socket.deinit();
    }

    /// Sends any client event, e.g. `SessionUpdateEvent{...}`, as JSON.
    pub fn send(self: *Connection, event: anytype) event_socket.Error!void {
        return self.socket.send(event);
    }

    pub fn sendRaw(self: *Connection, json: []const u8) event_socket.Error!void {
        return self.socket.sendRaw(json);
    }

    /// The next server event, or null once the socket closes. `error`
    /// events are returned like any other; see `ErrorEvent`. Frames that
    /// are not valid events are skipped and counted in
    /// `socket.invalid_events`. Safe to call while other threads `send`.
    pub fn next(self: *Connection) event_socket.Error!?Event {
        return self.socket.next();
    }

    pub fn close(self: *Connection) event_socket.Error!void {
        return self.socket.close();
    }

    /// Wakes a thread blocked in `next`. See `EventSocket.interrupt`.
    pub fn interrupt(self: *Connection) void {
        self.socket.interrupt();
    }

    /// Base64-encodes raw audio and sends `input_audio_buffer.append`.
    pub fn appendInputAudio(self: *Connection, audio: []const u8) event_socket.Error!void {
        const gpa = self.socket.gpa;
        const enc = std.base64.standard.Encoder;
        const b64 = try gpa.alloc(u8, enc.calcSize(audio.len));
        defer gpa.free(b64);
        _ = enc.encode(b64, audio);
        return self.send(InputAudioBufferAppendEvent{ .audio = b64 });
    }

    /// Adds a user text message to the conversation.
    pub fn sendUserText(self: *Connection, text: []const u8) event_socket.Error!void {
        const content = [_]ContentPart{.{ .type = "input_text", .text = text }};
        return self.send(ConversationItemCreateEvent{ .item = .{
            .type = "message",
            .role = "user",
            .content = &content,
        } });
    }
};

// Session config

pub const AudioFormat = struct {
    /// "audio/pcm", "audio/pcmu" or "audio/pcma".
    type: []const u8 = "audio/pcm",
    /// Only 24000 is supported for "audio/pcm".
    rate: ?u32 = null,
};

pub const AudioTranscription = struct {
    /// e.g. "gpt-4o-transcribe", "whisper-1".
    model: ?[]const u8 = null,
    language: ?[]const u8 = null,
    prompt: ?[]const u8 = null,
};

pub const AudioInput = struct {
    format: ?AudioFormat = null,
    transcription: ?AudioTranscription = null,
    /// `{"type":"server_vad",...}` or `{"type":"semantic_vad",...}`.
    /// Set to `.null` to turn turn detection off.
    turn_detection: ?std.json.Value = null,
    /// `{"type":"near_field"}` or `{"type":"far_field"}`.
    noise_reduction: ?std.json.Value = null,
};

pub const AudioOutput = struct {
    format: ?AudioFormat = null,
    /// e.g. "alloy", "marin", "cedar".
    voice: ?[]const u8 = null,
    speed: ?f64 = null,
};

pub const AudioConfig = struct {
    input: ?AudioInput = null,
    output: ?AudioOutput = null,
};

/// A Realtime session config (`RealtimeSessionCreateRequest`). Null fields
/// are omitted. Also used for transcription sessions with
/// `.type = "transcription"`.
pub const SessionConfig = struct {
    /// "realtime" or "transcription".
    type: []const u8 = "realtime",
    model: ?[]const u8 = null,
    instructions: ?[]const u8 = null,
    /// ["text"] or ["audio"].
    output_modalities: ?[]const []const u8 = null,
    audio: ?AudioConfig = null,
    include: ?[]const []const u8 = null,
    /// Integer or "inf".
    max_output_tokens: ?std.json.Value = null,
    prompt: ?std.json.Value = null,
    reasoning: ?std.json.Value = null,
    tools: ?std.json.Value = null,
    tool_choice: ?std.json.Value = null,
    tracing: ?std.json.Value = null,
    truncation: ?std.json.Value = null,
};

// Client events

pub const SessionUpdateEvent = struct {
    type: []const u8 = "session.update",
    event_id: ?[]const u8 = null,
    session: SessionConfig,
};

pub const InputAudioBufferAppendEvent = struct {
    type: []const u8 = "input_audio_buffer.append",
    event_id: ?[]const u8 = null,
    /// Base64-encoded audio bytes.
    audio: []const u8,
};

pub const InputAudioBufferCommitEvent = struct {
    type: []const u8 = "input_audio_buffer.commit",
    event_id: ?[]const u8 = null,
};

pub const InputAudioBufferClearEvent = struct {
    type: []const u8 = "input_audio_buffer.clear",
    event_id: ?[]const u8 = null,
};

pub const OutputAudioBufferClearEvent = struct {
    type: []const u8 = "output_audio_buffer.clear",
    event_id: ?[]const u8 = null,
};

pub const ContentPart = struct {
    /// "input_text", "input_audio", "input_image", "output_text"...
    type: []const u8,
    text: ?[]const u8 = null,
    /// Base64 audio for "input_audio".
    audio: ?[]const u8 = null,
    transcript: ?[]const u8 = null,
    image_url: ?[]const u8 = null,
    detail: ?[]const u8 = null,
};

/// A conversation item. Use `raw` on the event for item kinds not covered.
pub const ConversationItem = struct {
    /// "message", "function_call" or "function_call_output".
    type: []const u8,
    id: ?[]const u8 = null,
    /// For messages: "user", "assistant" or "system".
    role: ?[]const u8 = null,
    content: ?[]const ContentPart = null,
    /// For function calls and outputs.
    call_id: ?[]const u8 = null,
    name: ?[]const u8 = null,
    arguments: ?[]const u8 = null,
    output: ?[]const u8 = null,
    status: ?[]const u8 = null,
};

pub const ConversationItemCreateEvent = struct {
    type: []const u8 = "conversation.item.create",
    event_id: ?[]const u8 = null,
    item: ConversationItem,
    previous_item_id: ?[]const u8 = null,
};

pub const ConversationItemDeleteEvent = struct {
    type: []const u8 = "conversation.item.delete",
    event_id: ?[]const u8 = null,
    item_id: []const u8,
};

pub const ConversationItemRetrieveEvent = struct {
    type: []const u8 = "conversation.item.retrieve",
    event_id: ?[]const u8 = null,
    item_id: []const u8,
};

pub const ConversationItemTruncateEvent = struct {
    type: []const u8 = "conversation.item.truncate",
    event_id: ?[]const u8 = null,
    item_id: []const u8,
    content_index: u32 = 0,
    audio_end_ms: u64,
};

/// `RealtimeResponseCreateParams`.
pub const ResponseParams = struct {
    instructions: ?[]const u8 = null,
    output_modalities: ?[]const []const u8 = null,
    /// "auto" or "none".
    conversation: ?[]const u8 = null,
    audio: ?struct { output: ?AudioOutput = null } = null,
    input: ?std.json.Value = null,
    max_output_tokens: ?std.json.Value = null,
    metadata: ?std.json.Value = null,
    prompt: ?std.json.Value = null,
    tools: ?std.json.Value = null,
    tool_choice: ?std.json.Value = null,
};

pub const ResponseCreateEvent = struct {
    type: []const u8 = "response.create",
    event_id: ?[]const u8 = null,
    response: ?ResponseParams = null,
};

pub const ResponseCancelEvent = struct {
    type: []const u8 = "response.cancel",
    event_id: ?[]const u8 = null,
    response_id: ?[]const u8 = null,
};

/// Translation sessions only: update the session config.
pub const TranslationSessionUpdateEvent = struct {
    type: []const u8 = "session.update",
    event_id: ?[]const u8 = null,
    session: std.json.Value,
};

/// Translation sessions only: send base64 audio.
pub const TranslationInputAudioAppendEvent = struct {
    type: []const u8 = "session.input_audio_buffer.append",
    event_id: ?[]const u8 = null,
    audio: []const u8,
};

pub const TranslationSessionCloseEvent = struct {
    type: []const u8 = "session.close",
    event_id: ?[]const u8 = null,
};

// Server events. Parse with `event.as(T)`.

pub const ErrorDetails = struct {
    type: []const u8 = "",
    code: ?[]const u8 = null,
    message: []const u8 = "",
    param: ?[]const u8 = null,
    event_id: ?[]const u8 = null,
};

/// `type: "error"`.
pub const ErrorEvent = struct {
    event_id: []const u8 = "",
    @"error": ErrorDetails,
};

/// `session.created` and `session.updated`.
pub const SessionEvent = struct {
    event_id: []const u8 = "",
    session: std.json.Value,
};

/// `response.output_text.delta`, `response.output_audio.delta` and
/// `response.output_audio_transcript.delta`. Audio deltas are base64.
pub const ResponseDeltaEvent = struct {
    event_id: []const u8 = "",
    response_id: []const u8 = "",
    item_id: []const u8 = "",
    output_index: u32 = 0,
    content_index: u32 = 0,
    delta: []const u8,
};

/// `response.output_text.done`.
pub const ResponseTextDoneEvent = struct {
    event_id: []const u8 = "",
    response_id: []const u8 = "",
    item_id: []const u8 = "",
    output_index: u32 = 0,
    content_index: u32 = 0,
    text: []const u8,
};

/// `response.output_audio_transcript.done`.
pub const ResponseAudioTranscriptDoneEvent = struct {
    event_id: []const u8 = "",
    response_id: []const u8 = "",
    item_id: []const u8 = "",
    output_index: u32 = 0,
    content_index: u32 = 0,
    transcript: []const u8,
};

/// `response.function_call_arguments.done`.
pub const FunctionCallArgumentsDoneEvent = struct {
    event_id: []const u8 = "",
    response_id: []const u8 = "",
    item_id: []const u8 = "",
    output_index: u32 = 0,
    call_id: []const u8,
    name: ?[]const u8 = null,
    arguments: []const u8,
};

/// `response.created` and `response.done`.
pub const ResponseEvent = struct {
    event_id: []const u8 = "",
    response: struct {
        id: ?[]const u8 = null,
        /// "completed", "cancelled", "failed", "incomplete", "in_progress".
        status: ?[]const u8 = null,
        output: ?std.json.Value = null,
        usage: ?std.json.Value = null,
        status_details: ?std.json.Value = null,
    },
};

/// `conversation.item.input_audio_transcription.completed`.
pub const InputAudioTranscriptionCompletedEvent = struct {
    event_id: []const u8 = "",
    item_id: []const u8 = "",
    content_index: u32 = 0,
    transcript: []const u8,
};

/// `input_audio_buffer.speech_started` / `speech_stopped`.
pub const SpeechEvent = struct {
    event_id: []const u8 = "",
    item_id: []const u8 = "",
    audio_start_ms: ?u64 = null,
    audio_end_ms: ?u64 = null,
};

// Client secrets

pub const ExpiresAfter = struct {
    anchor: ?[]const u8 = null,
    seconds: ?u32 = null,
};

pub const ClientSecretCreateParams = struct {
    expires_after: ?ExpiresAfter = null,
    session: ?SessionConfig = null,
};

pub const ClientSecretCreateResponse = struct {
    /// The ephemeral key, `ek_...`. Use it as the API key in a browser or
    /// mobile client.
    value: []const u8,
    expires_at: i64 = 0,
    session: ?std.json.Value = null,
};

/// `client.realtime.clientSecrets`.
pub const ClientSecrets = struct {
    client: *Client,

    /// `POST /realtime/client_secrets`.
    pub fn create(self: ClientSecrets, params: ClientSecretCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ClientSecretCreateResponse) {
        return self.client.post(ClientSecretCreateResponse, "/realtime/client_secrets", params, opts);
    }
};

// Translations

pub const Translations = struct {
    client: *Client,

    pub fn clientSecrets(self: Translations) TranslationClientSecrets {
        return .{ .client = self.client };
    }
};

pub const TranslationClientSecretCreateParams = struct {
    /// Translation session config, e.g. `{"model":"...","audio":{...}}`.
    session: std.json.Value,
    expires_after: ?ExpiresAfter = null,
};

pub const TranslationClientSecrets = struct {
    client: *Client,

    /// `POST /realtime/translations/client_secrets`.
    pub fn create(self: TranslationClientSecrets, params: TranslationClientSecretCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ClientSecretCreateResponse) {
        return self.client.post(ClientSecretCreateResponse, "/realtime/translations/client_secrets", params, opts);
    }
};

// Calls (SIP and WebRTC)

pub const CallCreateParams = struct {
    /// The WebRTC SDP offer.
    sdp: []const u8,
    /// Optional session config sent alongside the offer.
    session: ?SessionConfig = null,
};

/// The answer to `calls().create`. Call `deinit`.
pub const CallCreateResult = struct {
    gpa: Allocator,
    /// The SDP answer.
    sdp: []u8,
    /// The `Location` header, e.g. `/v1/realtime/calls/rtc_123`, if sent.
    location: ?[]u8,

    pub fn deinit(self: *CallCreateResult) void {
        self.gpa.free(self.sdp);
        if (self.location) |l| self.gpa.free(l);
    }

    /// The call id from `location`, if present.
    pub fn callId(self: *const CallCreateResult) ?[]const u8 {
        const loc = self.location orelse return null;
        const i = std.mem.lastIndexOfScalar(u8, loc, '/') orelse return loc;
        return loc[i + 1 ..];
    }
};

pub const CallAcceptParams = SessionConfig;

pub const CallReferParams = struct {
    /// e.g. "tel:+14155550123" or "sip:agent@example.com".
    target_uri: []const u8,
};

pub const CallRejectParams = struct {
    /// SIP status code, defaults to 603 on the server.
    status_code: ?u16 = null,
};

/// `client.realtime.calls`.
pub const Calls = struct {
    client: *Client,

    /// `POST /realtime/calls`. Sends the SDP offer as multipart form data
    /// and returns the SDP answer.
    pub fn create(self: Calls, params: CallCreateParams, opts: Client.RequestOptions) Client.Error!CallCreateResult {
        const gpa = self.client.gpa;
        // Random, so it cannot collide with the SDP or session JSON.
        var rand: [12]u8 = undefined;
        self.client.io.random(&rand);
        var boundary_buf: [40]u8 = undefined;
        const boundary = std.fmt.bufPrint(&boundary_buf, "zigai-{x}", .{&rand}) catch unreachable;
        var body: std.ArrayList(u8) = .empty;
        defer body.deinit(gpa);
        try body.print(gpa, "--{s}\r\nContent-Disposition: form-data; name=\"sdp\"\r\nContent-Type: application/sdp\r\n\r\n", .{boundary});
        try body.appendSlice(gpa, params.sdp);
        if (params.session) |s| {
            const json = try Client.encodeJson(gpa, s);
            defer gpa.free(json);
            try body.print(gpa, "\r\n--{s}\r\nContent-Disposition: form-data; name=\"session\"\r\nContent-Type: application/json\r\n\r\n", .{boundary});
            try body.appendSlice(gpa, json);
        }
        try body.print(gpa, "\r\n--{s}--\r\n", .{boundary});

        var ct_buf: [80]u8 = undefined;
        const content_type = std.fmt.bufPrint(&ct_buf, "multipart/form-data; boundary={s}", .{boundary}) catch unreachable;
        const headers = try withHeaders(gpa, &.{
            .{ .name = "Accept", .value = "application/sdp" },
            .{ .name = "Content-Type", .value = content_type },
        }, opts.extra_headers);
        defer gpa.free(headers);
        var o = opts;
        o.extra_headers = headers;

        const res = try self.client.send(.POST, "/realtime/calls", body.items, o);
        defer res.close();
        const location: ?[]u8 = if (res.header("location")) |l| try gpa.dupe(u8, l) else null;
        errdefer if (location) |l| gpa.free(l);
        const sdp = res.readAll(gpa, Client.max_body_len) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            error.StreamTooLong => return error.InvalidResponse,
            error.ReadFailed => return error.ApiConnection,
        };
        return .{ .gpa = gpa, .sdp = sdp, .location = location };
    }

    /// `POST /realtime/calls/{call_id}/accept`.
    pub fn accept(self: Calls, call_id: []const u8, params: CallAcceptParams, opts: Client.RequestOptions) Client.Error!void {
        return postVoid(self.client, "/realtime/calls/", call_id, "/accept", params, opts);
    }

    /// `POST /realtime/calls/{call_id}/hangup`.
    pub fn hangup(self: Calls, call_id: []const u8, opts: Client.RequestOptions) Client.Error!void {
        return postVoid(self.client, "/realtime/calls/", call_id, "/hangup", null, opts);
    }

    /// `POST /realtime/calls/{call_id}/refer`.
    pub fn refer(self: Calls, call_id: []const u8, params: CallReferParams, opts: Client.RequestOptions) Client.Error!void {
        return postVoid(self.client, "/realtime/calls/", call_id, "/refer", params, opts);
    }

    /// `POST /realtime/calls/{call_id}/reject`.
    pub fn reject(self: Calls, call_id: []const u8, params: CallRejectParams, opts: Client.RequestOptions) Client.Error!void {
        return postVoid(self.client, "/realtime/calls/", call_id, "/reject", params, opts);
    }
};

/// POSTs `params` (or no body when null) to `prefix ++ id ++ suffix` and
/// discards the response. Shared with the Live API.
pub fn postVoid(client: *Client, prefix: []const u8, id: []const u8, suffix: []const u8, params: anytype, opts: Client.RequestOptions) Client.Error!void {
    const gpa = client.gpa;
    const seg = Client.pathSegment(gpa, id) catch |err| switch (err) {
        error.OutOfMemory => return error.OutOfMemory,
        error.InvalidPathSegment => return error.InvalidPathSegment,
    };
    defer gpa.free(seg);
    const path = try std.mem.concat(gpa, u8, &.{ prefix, seg, suffix });
    defer gpa.free(path);

    const body: ?[]u8 = if (@TypeOf(params) == @TypeOf(null)) null else try Client.encodeJson(gpa, params);
    defer if (body) |b| gpa.free(b);

    const headers = try withHeaders(gpa, &.{.{ .name = "Accept", .value = "*/*" }}, opts.extra_headers);
    defer gpa.free(headers);
    var o = opts;
    o.extra_headers = headers;
    const res = try client.send(.POST, path, body, o);
    _ = res.body.discardRemaining() catch {};
    res.close();
}

/// `ours` followed by the caller's headers, so the caller's win.
pub fn withHeaders(gpa: Allocator, ours: []const std.http.Header, theirs: []const std.http.Header) Allocator.Error![]std.http.Header {
    return std.mem.concat(gpa, std.http.Header, &.{ ours, theirs });
}

// Tests

const testing = std.testing;
const MockTransport = transport.MockTransport;

fn testClient(mock: *MockTransport) !Client {
    return Client.init(testing.allocator, testing.io, .{ .api_key = "sk-test", .transport = mock.transport() });
}

test buildUrl {
    const gpa = testing.allocator;
    const base = "https://api.openai.com/v1";
    const a = try buildUrl(gpa, base, .{ .model = "gpt-realtime" });
    defer gpa.free(a);
    try testing.expectEqualStrings("wss://api.openai.com/v1/realtime?model=gpt-realtime", a);
    const b = try buildUrl(gpa, base, .{ .intent = .transcription });
    defer gpa.free(b);
    try testing.expectEqualStrings("wss://api.openai.com/v1/realtime?intent=transcription", b);
    const c = try buildUrl(gpa, "http://localhost:9000/v1/", .{ .call_id = "rtc_1" });
    defer gpa.free(c);
    try testing.expectEqualStrings("ws://localhost:9000/v1/realtime?call_id=rtc_1", c);

    try testing.expectError(error.InvalidConnectTarget, buildUrl(gpa, base, .{}));
    try testing.expectError(error.InvalidConnectTarget, buildUrl(gpa, base, .{ .model = "m", .call_id = "c" }));
    try testing.expectError(error.InvalidConnectTarget, buildUrl(gpa, base, .{ .model = "" }));
}

test "client event JSON shapes" {
    const gpa = testing.allocator;
    const cases = .{
        .{
            SessionUpdateEvent{ .session = .{
                .model = "gpt-realtime",
                .output_modalities = &.{"text"},
                .audio = .{ .input = .{ .format = .{ .rate = 24000 }, .turn_detection = .null } },
            } },
            \\{"type":"session.update","session":{"type":"realtime","model":"gpt-realtime","output_modalities":["text"],"audio":{"input":{"format":{"type":"audio/pcm","rate":24000},"turn_detection":null}}}}
            ,
        },
        .{ InputAudioBufferCommitEvent{}, "{\"type\":\"input_audio_buffer.commit\"}" },
        .{ ResponseCreateEvent{ .response = .{ .instructions = "be brief" } }, "{\"type\":\"response.create\",\"response\":{\"instructions\":\"be brief\"}}" },
        .{ ResponseCancelEvent{}, "{\"type\":\"response.cancel\"}" },
        .{
            ConversationItemCreateEvent{ .item = .{ .type = "function_call_output", .call_id = "c1", .output = "{}" } },
            "{\"type\":\"conversation.item.create\",\"item\":{\"type\":\"function_call_output\",\"call_id\":\"c1\",\"output\":\"{}\"}}",
        },
        .{
            ConversationItemTruncateEvent{ .item_id = "i", .audio_end_ms = 1500 },
            "{\"type\":\"conversation.item.truncate\",\"item_id\":\"i\",\"content_index\":0,\"audio_end_ms\":1500}",
        },
    };
    inline for (cases) |c| {
        const json = try Client.encodeJson(gpa, c[0]);
        defer gpa.free(json);
        try testing.expectEqualStrings(c[1], json);
    }
}

test "connection sends events and parses server events" {
    const gpa = testing.allocator;
    var server: event_socket.TestServer = .init(gpa);
    defer server.deinit();
    try server.queueText(
        \\{"type":"session.created","event_id":"ev_1","session":{"id":"sess_1","model":"gpt-realtime"}}
    );
    try server.queueText(
        \\{"type":"response.output_text.delta","event_id":"ev_2","response_id":"r","item_id":"i","output_index":0,"content_index":0,"delta":"Hel"}
    );
    try server.queueText(
        \\{"type":"response.function_call_arguments.done","event_id":"ev_3","call_id":"call_1","name":"get_weather","arguments":"{\"city\":\"Paris\"}"}
    );
    try server.queueText(
        \\{"type":"error","event_id":"ev_4","error":{"type":"invalid_request_error","code":"bad","message":"nope","param":null,"event_id":"c_1"}}
    );
    try server.queueText(
        \\{"type":"response.done","event_id":"ev_5","response":{"id":"r","status":"completed","usage":{"total_tokens":5}}}
    );

    var conn: Connection = .fromConn(gpa, server.start(testing.io));
    defer conn.deinit();

    try conn.send(SessionUpdateEvent{ .session = .{ .instructions = "hi" } });
    try conn.sendUserText("Hello");
    try conn.appendInputAudio(&.{ 1, 2, 3 });
    try conn.send(ResponseCreateEvent{});

    var e1 = (try conn.next()).?;
    defer e1.deinit();
    try testing.expect(e1.is("session.created"));
    const s = try e1.as(SessionEvent);
    try testing.expectEqualStrings("sess_1", s.session.object.get("id").?.string);

    var e2 = (try conn.next()).?;
    defer e2.deinit();
    try testing.expectEqualStrings("Hel", (try e2.as(ResponseDeltaEvent)).delta);

    var e3 = (try conn.next()).?;
    defer e3.deinit();
    const fc = try e3.as(FunctionCallArgumentsDoneEvent);
    try testing.expectEqualStrings("call_1", fc.call_id);
    try testing.expectEqualStrings("{\"city\":\"Paris\"}", fc.arguments);

    var e4 = (try conn.next()).?;
    defer e4.deinit();
    try testing.expect(e4.is("error"));
    const err_ev = try e4.as(ErrorEvent);
    try testing.expectEqualStrings("nope", err_ev.@"error".message);
    try testing.expectEqualStrings("c_1", err_ev.@"error".event_id.?);

    var e5 = (try conn.next()).?;
    defer e5.deinit();
    try testing.expectEqualStrings("completed", (try e5.as(ResponseEvent)).response.status.?);

    // The test input ends without a close frame.
    try testing.expectError(error.ConnectionClosed, conn.next());

    const sent = try server.sentTexts();
    defer server.freeTexts(sent);
    try testing.expectEqual(@as(usize, 4), sent.len);
    try testing.expectEqualStrings(
        \\{"type":"session.update","session":{"type":"realtime","instructions":"hi"}}
    , sent[0]);
    try testing.expectEqualStrings(
        \\{"type":"conversation.item.create","item":{"type":"message","role":"user","content":[{"type":"input_text","text":"Hello"}]}}
    , sent[1]);
    try testing.expectEqualStrings(
        \\{"type":"input_audio_buffer.append","audio":"AQID"}
    , sent[2]);
    try testing.expectEqualStrings("{\"type\":\"response.create\"}", sent[3]);
}

test "client secrets create" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"value":"ek_123","expires_at":1700000000,"session":{"type":"realtime","model":"gpt-realtime"}}
    });
    var client = try testClient(&mock);
    defer client.deinit();
    const rt: Realtime = .{ .client = &client };

    const res = try rt.clientSecrets().create(.{
        .expires_after = .{ .anchor = "created_at", .seconds = 600 },
        .session = .{ .model = "gpt-realtime" },
    }, .{});
    defer res.deinit();
    try testing.expectEqualStrings("ek_123", res.value.value);
    try testing.expectEqual(@as(i64, 1700000000), res.value.expires_at);

    const req = mock.requests.items[0];
    try testing.expectEqualStrings("https://api.openai.com/v1/realtime/client_secrets", req.url);
    try testing.expectEqualStrings(
        \\{"expires_after":{"anchor":"created_at","seconds":600},"session":{"type":"realtime","model":"gpt-realtime"}}
    , req.body.?);
}

test "translation client secrets create" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"value\":\"ek_t\",\"expires_at\":1}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const rt: Realtime = .{ .client = &client };
    var session: std.json.ObjectMap = .empty;
    defer session.deinit(testing.allocator);
    try session.put(testing.allocator, "model", .{ .string = "gpt-realtime-translate" });
    const res = try rt.translations().clientSecrets().create(.{ .session = .{ .object = session } }, .{});
    defer res.deinit();
    try testing.expectEqualStrings("ek_t", res.value.value);
    try testing.expectEqualStrings("https://api.openai.com/v1/realtime/translations/client_secrets", mock.requests.items[0].url);
}

test "calls create sends multipart SDP and returns the answer" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{
        .status = 201,
        .headers = &.{.{ .name = "Location", .value = "/v1/realtime/calls/rtc_abc" }},
        .body = "v=0\r\nanswer",
    });
    var client = try testClient(&mock);
    defer client.deinit();
    const rt: Realtime = .{ .client = &client };

    var res = try rt.calls().create(.{ .sdp = "v=0\r\noffer", .session = .{ .model = "gpt-realtime" } }, .{});
    defer res.deinit();
    try testing.expectEqualStrings("v=0\r\nanswer", res.sdp);
    try testing.expectEqualStrings("rtc_abc", res.callId().?);

    const req = mock.requests.items[0];
    try testing.expectEqualStrings("https://api.openai.com/v1/realtime/calls", req.url);
    try testing.expectEqualStrings("application/sdp", req.header("Accept").?);
    const ct = req.header("Content-Type").?;
    try testing.expect(std.mem.startsWith(u8, ct, "multipart/form-data; boundary=zigai-"));
    const boundary = ct["multipart/form-data; boundary=".len..];
    try testing.expectEqual(@as(usize, "zigai-".len + 24), boundary.len);
    for (boundary["zigai-".len..]) |c| try testing.expect(std.ascii.isHex(c));
    const body = req.body.?;
    try testing.expect(std.mem.indexOf(u8, body, "name=\"sdp\"\r\nContent-Type: application/sdp\r\n\r\nv=0\r\noffer\r\n") != null);
    try testing.expect(std.mem.indexOf(u8, body, "name=\"session\"\r\nContent-Type: application/json\r\n\r\n{\"type\":\"realtime\",\"model\":\"gpt-realtime\"}") != null);
}

test "calls accept, hangup, refer, reject" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    for (0..4) |_| try mock.reply(.{});
    try mock.reply(.{ .status = 404, .body = "{\"error\":{\"message\":\"no call\"}}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const calls: Calls = .{ .client = &client };

    try calls.accept("rtc_1", .{ .model = "gpt-realtime", .instructions = "hi" }, .{});
    try calls.hangup("rtc_1", .{});
    try calls.refer("rtc_1", .{ .target_uri = "tel:+14155550123" }, .{});
    try calls.reject("rtc_1", .{ .status_code = 486 }, .{});
    try testing.expectError(error.NotFound, calls.hangup("rtc_2", .{}));
    try testing.expectError(error.InvalidPathSegment, calls.hangup("..", .{}));

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/realtime/calls/rtc_1/accept", r[0].url);
    try testing.expectEqualStrings("{\"type\":\"realtime\",\"model\":\"gpt-realtime\",\"instructions\":\"hi\"}", r[0].body.?);
    try testing.expectEqualStrings("*/*", r[0].header("Accept").?);
    try testing.expectEqualStrings("https://api.openai.com/v1/realtime/calls/rtc_1/hangup", r[1].url);
    try testing.expectEqual(@as(?[]const u8, null), r[1].body);
    try testing.expectEqualStrings("{\"target_uri\":\"tel:+14155550123\"}", r[2].body.?);
    try testing.expectEqualStrings("{\"status_code\":486}", r[3].body.?);
}

/// A one-shot WebSocket server on 127.0.0.1 for the loopback test.
const LoopbackServer = struct {
    server: std.Io.net.Server,
    target: [256]u8 = undefined,
    target_len: usize = 0,
    auth: [64]u8 = undefined,
    auth_len: usize = 0,
    received: [256]u8 = undefined,
    received_len: usize = 0,
    failed: bool = false,

    fn run(self: *LoopbackServer, io: std.Io) void {
        self.serve(io) catch {
            self.failed = true;
        };
    }

    fn serve(self: *LoopbackServer, io: std.Io) !void {
        const stream = try self.server.accept(io);
        defer stream.close(io);
        var recv_buf: [4096]u8 = undefined;
        var send_buf: [4096]u8 = undefined;
        var sr = stream.reader(io, &recv_buf);
        var sw = stream.writer(io, &send_buf);
        var http_server: std.http.Server = .init(&sr.interface, &sw.interface);
        var request = try http_server.receiveHead();

        const t = request.head.target;
        @memcpy(self.target[0..t.len], t);
        self.target_len = t.len;
        var it = request.iterateHeaders();
        while (it.next()) |h| {
            if (std.ascii.eqlIgnoreCase(h.name, "authorization")) {
                @memcpy(self.auth[0..h.value.len], h.value);
                self.auth_len = h.value.len;
            }
        }

        const key = switch (request.upgradeRequested()) {
            .websocket => |k| k orelse return error.NoKey,
            else => return error.NotWebSocket,
        };
        var ws = try request.respondWebSocket(.{ .key = key });
        try ws.flush();

        const msg = try ws.readSmallMessage();
        @memcpy(self.received[0..msg.data.len], msg.data);
        self.received_len = msg.data.len;

        try ws.writeMessage("{\"type\":\"session.created\",\"event_id\":\"ev_1\",\"session\":{}}", .text);
        try ws.writeMessage("\x03\xe8", .connection_close);
        // Wait for the client's close reply.
        _ = ws.readSmallMessage() catch {};
    }
};

test "loopback: connect, send and receive over a real socket" {
    const io = testing.io;
    var addr = try std.Io.net.IpAddress.parseIp4("127.0.0.1", 0);
    var srv: LoopbackServer = .{ .server = try addr.listen(io, .{ .reuse_address = true }) };
    defer srv.server.deinit(io);
    const port = srv.server.socket.address.getPort();
    var addr_for_wake = try std.Io.net.IpAddress.parseIp4("127.0.0.1", port);

    const thread = try std.Thread.spawn(.{}, LoopbackServer.run, .{ &srv, io });

    var base_buf: [64]u8 = undefined;
    const base = try std.fmt.bufPrint(&base_buf, "http://127.0.0.1:{d}/v1", .{port});
    var client = try Client.init(testing.allocator, io, .{ .api_key = "sk-loop", .base_url = base });
    defer client.deinit();
    const rt: Realtime = .{ .client = &client };

    var conn = rt.connect(.{ .model = "gpt-realtime" }, .{}) catch |err| {
        // Unblock the server's accept() so join() cannot hang.
        if (addr_for_wake.connect(io, .{ .mode = .stream })) |st| st.close(io) else |_| {}
        thread.join();
        return err;
    };
    var closed = false;
    defer if (!closed) conn.deinit();
    try conn.send(ResponseCreateEvent{});
    var ev = (try conn.next()).?;
    defer ev.deinit();
    try testing.expect(ev.is("session.created"));
    try testing.expectEqual(@as(?Event, null), try conn.next());
    try testing.expectEqual(@as(?u16, 1000), conn.socket.closeCode());
    conn.deinit();
    closed = true;
    thread.join();

    try testing.expect(!srv.failed);
    try testing.expectEqualStrings("/v1/realtime?model=gpt-realtime", srv.target[0..srv.target_len]);
    try testing.expectEqualStrings("Bearer sk-loop", srv.auth[0..srv.auth_len]);
    try testing.expectEqualStrings("{\"type\":\"response.create\"}", srv.received[0..srv.received_len]);
}

/// Accepts one connection, optionally completes the WebSocket handshake,
/// then reads until EOF without ever answering.
fn silentServer(server: *std.Io.net.Server, io: std.Io, upgrade: bool) void {
    const stream = server.accept(io) catch return;
    defer stream.close(io);
    var recv_buf: [4096]u8 = undefined;
    var send_buf: [4096]u8 = undefined;
    var sr = stream.reader(io, &recv_buf);
    var sw = stream.writer(io, &send_buf);
    if (upgrade) {
        var http_server: std.http.Server = .init(&sr.interface, &sw.interface);
        var request = http_server.receiveHead() catch return;
        const key = switch (request.upgradeRequested()) {
            .websocket => |k| k orelse return,
            else => return,
        };
        var ws = request.respondWebSocket(.{ .key = key }) catch return;
        ws.flush() catch return;
    }
    _ = sr.interface.discardRemaining() catch {};
}

fn elapsedMs(io: std.Io, start: std.Io.Timestamp) i64 {
    return start.durationTo(std.Io.Timestamp.now(io, .awake)).toMilliseconds();
}

test "loopback: handshake and close time out instead of hanging" {
    const io = testing.io;
    inline for (.{ false, true }) |upgrade| {
        var addr = try std.Io.net.IpAddress.parseIp4("127.0.0.1", 0);
        var server = try addr.listen(io, .{ .reuse_address = true });
        defer server.deinit(io);
        const port = server.socket.address.getPort();
        const thread = try std.Thread.spawn(.{}, silentServer, .{ &server, io, upgrade });
        defer thread.join();

        var base_buf: [64]u8 = undefined;
        const base = try std.fmt.bufPrint(&base_buf, "http://127.0.0.1:{d}/v1", .{port});
        var client = try Client.init(testing.allocator, io, .{ .api_key = "sk", .base_url = base });
        defer client.deinit();
        const rt: Realtime = .{ .client = &client };
        const opts: SocketOptions = .{ .handshake_timeout_ms = 200, .close_timeout_ms = 200 };

        const start = std.Io.Timestamp.now(io, .awake);
        if (upgrade) {
            // The server never answers our close frame; deinit gives up.
            var conn = try rt.connect(.{ .model = "m" }, opts);
            conn.deinit();
        } else {
            // The server never sends the upgrade response.
            try testing.expectError(error.Timeout, rt.connect(.{ .model = "m" }, opts));
        }
        const ms = elapsedMs(io, start);
        try testing.expect(ms >= 150);
        try testing.expect(ms < 5000);
    }
}
