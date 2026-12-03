//! Audio API, ported from openai-node `resources/audio`.
//!
//! `speech` turns text into audio. `transcriptions` and `translations`
//! upload audio as multipart/form-data. `voices` and `voiceConsents`
//! manage custom voices.

const std = @import("std");
const Client = @import("../Client.zig");
const sse = @import("../sse.zig");
const transport = @import("../transport.zig");
const util = @import("media_util.zig");

pub const File = util.File;
pub const CursorPage = util.CursorPage;

pub const Audio = struct {
    client: *Client,

    pub fn speech(self: Audio) Speech {
        return .{ .client = self.client };
    }
    pub fn transcriptions(self: Audio) Transcriptions {
        return .{ .client = self.client };
    }
    pub fn translations(self: Audio) Translations {
        return .{ .client = self.client };
    }
    pub fn voices(self: Audio) Voices {
        return .{ .client = self.client };
    }
    pub fn voiceConsents(self: Audio) VoiceConsents {
        return .{ .client = self.client };
    }
};

// Speech

/// A built-in voice name such as "alloy" or "marin", or a custom voice id.
pub const VoiceParam = union(enum) {
    name: []const u8,
    id: []const u8,

    pub fn jsonStringify(self: VoiceParam, jw: anytype) !void {
        switch (self) {
            .name => |n| try jw.write(n),
            .id => |id| try jw.write(.{ .id = id }),
        }
    }
};

pub const SpeechParams = struct {
    input: []const u8,
    /// e.g. "gpt-4o-mini-tts", "tts-1", "tts-1-hd".
    model: []const u8,
    voice: VoiceParam,
    instructions: ?[]const u8 = null,
    response_format: ?enum { mp3, opus, aac, flac, wav, pcm } = null,
    /// 0.25 to 4.0.
    speed: ?f32 = null,
    stream_format: ?enum { sse, audio } = null,
};

pub const Speech = struct {
    client: *Client,

    /// Generates audio and returns the bytes. Caller owns the result.
    pub fn create(self: Speech, params: SpeechParams, opts: Client.RequestOptions) util.DownloadError![]u8 {
        const res = try self.createResponse(params, opts);
        defer res.close();
        return util.readDownload(self.client, res, util.default_max_download);
    }

    /// Like `create`, but returns the raw response so audio can be read as
    /// it arrives. Caller must `close` it.
    pub fn createResponse(self: Speech, params: SpeechParams, opts: Client.RequestOptions) Client.Error!*transport.Response {
        const body = try Client.encodeJson(self.client.gpa, params);
        defer self.client.gpa.free(body);
        return util.sendAccept(self.client, .POST, "/audio/speech", body, "application/octet-stream", opts);
    }
};

// Transcriptions and translations

pub const ResponseFormat = enum { json, text, srt, verbose_json, vtt, diarized_json };

pub const VadConfig = struct {
    type: []const u8 = "server_vad",
    prefix_padding_ms: ?u32 = null,
    silence_duration_ms: ?u32 = null,
    threshold: ?f32 = null,
};

pub const ChunkingStrategy = union(enum) {
    auto,
    server_vad: VadConfig,
};

pub const TranscriptionParams = struct {
    file: File,
    /// e.g. "gpt-4o-transcribe", "gpt-4o-mini-transcribe", "whisper-1".
    model: []const u8,
    chunking_strategy: ?ChunkingStrategy = null,
    /// "logprobs".
    include: ?[]const []const u8 = null,
    keywords: ?[]const []const u8 = null,
    known_speaker_names: ?[]const []const u8 = null,
    /// Data URLs of short speaker samples.
    known_speaker_references: ?[]const []const u8 = null,
    language: ?[]const u8 = null,
    languages: ?[]const []const u8 = null,
    prompt: ?[]const u8 = null,
    response_format: ?ResponseFormat = null,
    /// Set by `create` and `createStream`.
    stream: ?bool = null,
    temperature: ?f32 = null,
    timestamp_granularities: ?[]const enum { word, segment } = null,
};

/// Translations do not support diarized_json.
pub const TranslationResponseFormat = enum { json, text, srt, verbose_json, vtt };

pub const TranslationParams = struct {
    file: File,
    model: []const u8,
    prompt: ?[]const u8 = null,
    response_format: ?TranslationResponseFormat = null,
    temperature: ?f32 = null,
};

pub const Logprob = struct {
    token: ?[]const u8 = null,
    /// UTF-8 bytes of the token.
    bytes: ?[]const u8 = null,
    logprob: ?f64 = null,
};

pub const Segment = struct {
    /// A number for verbose_json, a string for diarized_json.
    id: ?std.json.Value = null,
    start: f64 = 0,
    end: f64 = 0,
    text: []const u8 = "",
    /// diarized_json only.
    speaker: ?[]const u8 = null,
    type: ?[]const u8 = null,
    // verbose_json only.
    avg_logprob: ?f64 = null,
    compression_ratio: ?f64 = null,
    no_speech_prob: ?f64 = null,
    seek: ?i64 = null,
    temperature: ?f64 = null,
    tokens: ?[]const i64 = null,
};

pub const Language = struct {
    code: []const u8,
};

pub const Word = struct {
    word: []const u8,
    start: f64 = 0,
    end: f64 = 0,
};

pub const TranscriptionUsage = struct {
    /// "tokens" or "duration".
    type: []const u8 = "",
    input_tokens: ?u64 = null,
    output_tokens: ?u64 = null,
    total_tokens: ?u64 = null,
    input_token_details: ?struct {
        audio_tokens: ?u64 = null,
        text_tokens: ?u64 = null,
    } = null,
    seconds: ?f64 = null,
};

/// The JSON shapes (json, verbose_json, diarized_json) in one struct.
/// Fields a format does not use are null.
pub const Transcription = struct {
    text: []const u8,
    language: ?[]const u8 = null,
    languages: ?[]const Language = null,
    duration: ?f64 = null,
    task: ?[]const u8 = null,
    segments: ?[]const Segment = null,
    words: ?[]const Word = null,
    logprobs: ?[]const Logprob = null,
    usage: ?TranscriptionUsage = null,
};

pub const Translation = struct {
    text: []const u8,
    language: ?[]const u8 = null,
    duration: ?f64 = null,
    segments: ?[]const Segment = null,
};

/// A streamed transcription event. `type` is "transcript.text.delta",
/// "transcript.text.segment" or "transcript.text.done".
pub const TranscriptionStreamEvent = struct {
    type: []const u8,
    delta: ?[]const u8 = null,
    text: ?[]const u8 = null,
    segment_id: ?[]const u8 = null,
    logprobs: ?[]const Logprob = null,
    languages: ?[]const Language = null,
    usage: ?TranscriptionUsage = null,
    // transcript.text.segment fields.
    id: ?[]const u8 = null,
    start: ?f64 = null,
    end: ?f64 = null,
    speaker: ?[]const u8 = null,
};

pub const TranscriptionStream = sse.Stream(TranscriptionStreamEvent);

pub const Transcriptions = struct {
    client: *Client,

    /// Transcribes audio. Use with json, verbose_json or diarized_json
    /// (the default is json). For text, srt or vtt use `createText`.
    pub fn create(self: Transcriptions, params: TranscriptionParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Transcription) {
        var p = params;
        p.stream = null;
        return util.postMultipart(self.client, Transcription, "/audio/transcriptions", p, opts);
    }

    /// Transcribes audio and returns the raw body, for text, srt or vtt.
    /// Caller owns the result.
    pub fn createText(self: Transcriptions, params: TranscriptionParams, opts: Client.RequestOptions) Client.Error![]u8 {
        var p = params;
        p.stream = null;
        if (p.response_format == null) p.response_format = .text;
        const res = try util.sendMultipart(self.client, "/audio/transcriptions", p, &.{}, opts);
        defer res.close();
        return util.readBody(self.client, res);
    }

    /// Streams the transcription as it is produced.
    pub fn createStream(self: Transcriptions, params: TranscriptionParams, opts: Client.RequestOptions) Client.Error!TranscriptionStream {
        var p = params;
        p.stream = true;
        return util.postMultipartStream(self.client, TranscriptionStreamEvent, "/audio/transcriptions", p, opts);
    }
};

pub const Translations = struct {
    client: *Client,

    /// Translates audio into English. Use with json or verbose_json.
    pub fn create(self: Translations, params: TranslationParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Translation) {
        return util.postMultipart(self.client, Translation, "/audio/translations", params, opts);
    }

    /// Translates audio and returns the raw body, for text, srt or vtt.
    /// Caller owns the result.
    pub fn createText(self: Translations, params: TranslationParams, opts: Client.RequestOptions) Client.Error![]u8 {
        var p = params;
        if (p.response_format == null) p.response_format = .text;
        const res = try util.sendMultipart(self.client, "/audio/translations", p, &.{}, opts);
        defer res.close();
        return util.readBody(self.client, res);
    }
};

// Voices

pub const Voice = struct {
    id: []const u8,
    created_at: i64 = 0,
    name: []const u8 = "",
    object: []const u8 = "audio.voice",
    /// "audio_sample" or "prompt".
    type: []const u8 = "",
    prompt: ?[]const u8 = null,
};

pub const VoiceDeleted = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "audio.voice.deleted",
};

/// Create a voice from a consented audio sample, or from a text prompt.
pub const VoiceCreateParams = union(enum) {
    audio_sample: struct {
        audio_sample: File,
        /// The id of a voice consent recording.
        consent: []const u8,
        name: []const u8,
    },
    prompt: struct {
        name: []const u8,
        prompt: []const u8,
        model: ?[]const u8 = null,
        script_hint: ?[]const u8 = null,
    },
};

pub const Voices = struct {
    client: *Client,

    /// Creates a custom voice.
    pub fn create(self: Voices, params: VoiceCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Voice) {
        return switch (params) {
            .audio_sample => |p| util.postMultipart(self.client, Voice, "/audio/voices", .{
                .audio_sample = p.audio_sample,
                .consent = p.consent,
                .name = p.name,
                .type = "audio_sample",
            }, opts),
            .prompt => |p| util.postMultipart(self.client, Voice, "/audio/voices", .{
                .name = p.name,
                .prompt = p.prompt,
                .type = "prompt",
                .model = p.model,
                .script_hint = p.script_hint,
            }, opts),
        };
    }

    /// Deletes a custom voice.
    pub fn delete(self: Voices, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(VoiceDeleted) {
        const path = try util.idPath(self.client.gpa, "/audio/voices", id, "");
        defer self.client.gpa.free(path);
        return self.client.request(VoiceDeleted, .DELETE, path, null, opts);
    }
};

// Voice consents

pub const VoiceConsent = struct {
    id: []const u8,
    created_at: i64 = 0,
    language: []const u8 = "",
    name: []const u8 = "",
    object: []const u8 = "audio.voice_consent",
};

pub const VoiceConsentDeleted = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "audio.voice_consent",
};

pub const VoiceConsentCreateParams = struct {
    /// BCP 47 tag, e.g. "en-US".
    language: []const u8,
    name: []const u8,
    recording: File,
};

pub const VoiceConsentUpdateParams = struct {
    name: []const u8,
};

pub const VoiceConsentListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
};

pub const VoiceConsents = struct {
    client: *Client,

    /// Uploads a consent recording.
    pub fn create(self: VoiceConsents, params: VoiceConsentCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(VoiceConsent) {
        return util.postMultipart(self.client, VoiceConsent, "/audio/voice_consents", params, opts);
    }

    pub fn retrieve(self: VoiceConsents, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(VoiceConsent) {
        const path = try util.idPath(self.client.gpa, "/audio/voice_consents", id, "");
        defer self.client.gpa.free(path);
        return self.client.request(VoiceConsent, .GET, path, null, opts);
    }

    /// Renames a consent recording.
    pub fn update(self: VoiceConsents, id: []const u8, params: VoiceConsentUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(VoiceConsent) {
        const path = try util.idPath(self.client.gpa, "/audio/voice_consents", id, "");
        defer self.client.gpa.free(path);
        return self.client.post(VoiceConsent, path, params, opts);
    }

    /// Returns one page of consent recordings.
    pub fn list(self: VoiceConsents, params: VoiceConsentListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(CursorPage(VoiceConsent)) {
        const path = try util.withQuery(self.client.gpa, "/audio/voice_consents", params);
        defer self.client.gpa.free(path);
        return self.client.request(CursorPage(VoiceConsent), .GET, path, null, opts);
    }

    pub fn delete(self: VoiceConsents, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(VoiceConsentDeleted) {
        const path = try util.idPath(self.client.gpa, "/audio/voice_consents", id, "");
        defer self.client.gpa.free(path);
        return self.client.request(VoiceConsentDeleted, .DELETE, path, null, opts);
    }
};

const testing = std.testing;
const MockTransport = transport.MockTransport;

fn testClient(mock: *MockTransport) !Client {
    return Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
}

test "speech returns audio bytes" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "ID3\x00\x01" });
    try mock.reply(.{ .body = "RIFF" });
    var client = try testClient(&mock);
    defer client.deinit();
    const audio: Audio = .{ .client = &client };

    const bytes = try audio.speech().create(.{ .model = "gpt-4o-mini-tts", .input = "Hello", .voice = .{ .name = "marin" }, .response_format = .mp3 }, .{});
    defer testing.allocator.free(bytes);
    try testing.expectEqualStrings("ID3\x00\x01", bytes);
    const req = mock.requests.items[0];
    try testing.expectEqualStrings("https://api.openai.com/v1/audio/speech", req.url);
    try testing.expectEqualStrings("application/octet-stream", req.header("Accept").?);
    try testing.expectEqualStrings("application/json", req.header("Content-Type").?);
    try testing.expectEqualStrings(
        \\{"input":"Hello","model":"gpt-4o-mini-tts","voice":"marin","response_format":"mp3"}
    , req.body.?);

    const res = try audio.speech().createResponse(.{ .model = "tts-1", .input = "Hi", .voice = .{ .id = "voice_1" } }, .{});
    defer res.close();
    try testing.expectEqualStrings(
        \\{"input":"Hi","model":"tts-1","voice":{"id":"voice_1"}}
    , mock.requests.items[1].body.?);
}

test "transcriptions create parses verbose_json" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"task":"transcribe","language":"english","duration":1.5,"text":"Hi there","segments":[{"id":0,"seek":0,"start":0.0,"end":1.5,"text":"Hi there","tokens":[1,2],"temperature":0.0,"avg_logprob":-0.2,"compression_ratio":0.9,"no_speech_prob":0.01}],"words":[{"word":"Hi","start":0,"end":0.5}],"usage":{"type":"duration","seconds":2}}
    });
    var client = try testClient(&mock);
    defer client.deinit();
    const audio: Audio = .{ .client = &client };

    const t = try audio.transcriptions().create(.{
        .file = .{ .filename = "a.mp3", .data = "MP3", .content_type = "audio/mpeg" },
        .model = "whisper-1",
        .response_format = .verbose_json,
        .timestamp_granularities = &.{ .word, .segment },
        .chunking_strategy = .auto,
        .temperature = 0,
    }, .{});
    defer t.deinit();
    try testing.expectEqualStrings("Hi there", t.value.text);
    try testing.expectEqual(@as(f64, 1.5), t.value.duration.?);
    try testing.expectEqual(@as(i64, 0), t.value.segments.?[0].id.?.integer);
    try testing.expectEqualStrings("Hi", t.value.words.?[0].word);
    try testing.expectEqualStrings("duration", t.value.usage.?.type);

    const body = mock.requests.items[0].body.?;
    try testing.expect(std.mem.find(u8, body, "name=\"file\"; filename=\"a.mp3\"\r\nContent-Type: audio/mpeg\r\n\r\nMP3\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"model\"\r\n\r\nwhisper-1\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"response_format\"\r\n\r\nverbose_json\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"timestamp_granularities[]\"\r\n\r\nword\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"timestamp_granularities[]\"\r\n\r\nsegment\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"chunking_strategy\"\r\n\r\nauto\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"temperature\"\r\n\r\n0\r\n") != null);
}

test "transcriptions diarized segments, text and stream" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"task":"transcribe","duration":2,"text":"A B","segments":[{"id":"seg_1","type":"transcript.text.segment","speaker":"A","start":0,"end":1,"text":"A"}]}
    });
    try mock.reply(.{ .body = "1\n00:00:00,000 --> 00:00:01,000\nHi\n" });
    try mock.reply(.{ .body = "data: {\"type\":\"transcript.text.delta\",\"delta\":\"Hi\",\"logprobs\":[{\"token\":\"Hi\",\"bytes\":[72,105],\"logprob\":-0.1}]}\n\n" ++
        "data: {\"type\":\"transcript.text.done\",\"text\":\"Hi\",\"usage\":{\"type\":\"tokens\",\"input_tokens\":3,\"output_tokens\":1,\"total_tokens\":4}}\n\n" });
    var client = try testClient(&mock);
    defer client.deinit();
    const tr = (Audio{ .client = &client }).transcriptions();
    const file: File = .{ .filename = "a.wav", .data = "WAV" };

    const d = try tr.create(.{
        .file = file,
        .model = "gpt-4o-transcribe-diarize",
        .response_format = .diarized_json,
        .chunking_strategy = .{ .server_vad = .{ .threshold = 0.5 } },
        .known_speaker_names = &.{"A"},
    }, .{});
    defer d.deinit();
    try testing.expectEqualStrings("seg_1", d.value.segments.?[0].id.?.string);
    try testing.expectEqualStrings("A", d.value.segments.?[0].speaker.?);
    const body0 = mock.requests.items[0].body.?;
    try testing.expect(std.mem.find(u8, body0, "name=\"chunking_strategy[type]\"\r\n\r\nserver_vad\r\n") != null);
    try testing.expect(std.mem.find(u8, body0, "name=\"chunking_strategy[threshold]\"\r\n\r\n0.5\r\n") != null);
    try testing.expect(std.mem.find(u8, body0, "name=\"known_speaker_names[]\"\r\n\r\nA\r\n") != null);

    const srt = try tr.createText(.{ .file = file, .model = "whisper-1", .response_format = .srt }, .{});
    defer testing.allocator.free(srt);
    try testing.expect(std.mem.startsWith(u8, srt, "1\n00:00:00,000"));

    var stream = try tr.createStream(.{ .file = file, .model = "gpt-4o-mini-transcribe" }, .{});
    defer stream.deinit();
    const a = (try stream.next()).?;
    defer a.deinit();
    try testing.expectEqualStrings("Hi", a.value.delta.?);
    try testing.expectEqualStrings("Hi", a.value.logprobs.?[0].bytes.?);
    const b = (try stream.next()).?;
    defer b.deinit();
    try testing.expectEqual(@as(?u64, 4), b.value.usage.?.total_tokens);
    try testing.expect((try stream.next()) == null);
    try testing.expect(std.mem.find(u8, mock.requests.items[2].body.?, "name=\"stream\"\r\n\r\ntrue\r\n") != null);
}

test "translations create and createText" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"text\":\"Hello\"}" });
    try mock.reply(.{ .body = "Hello" });
    var client = try testClient(&mock);
    defer client.deinit();
    const tl = (Audio{ .client = &client }).translations();
    const file: File = .{ .filename = "a.mp3", .data = "MP3" };

    const t = try tl.create(.{ .file = file, .model = "whisper-1" }, .{});
    defer t.deinit();
    try testing.expectEqualStrings("Hello", t.value.text);

    const txt = try tl.createText(.{ .file = file, .model = "whisper-1" }, .{});
    defer testing.allocator.free(txt);
    try testing.expectEqualStrings("Hello", txt);
    try testing.expectEqualStrings("https://api.openai.com/v1/audio/translations", mock.requests.items[1].url);
    try testing.expect(std.mem.find(u8, mock.requests.items[1].body.?, "name=\"response_format\"\r\n\r\ntext\r\n") != null);
}

test "voices and voice consents" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"id\":\"voice_1\",\"object\":\"audio.voice\",\"name\":\"Bob\",\"type\":\"prompt\",\"prompt\":\"warm\"}" });
    try mock.reply(.{ .body = "{\"id\":\"voice_2\",\"object\":\"audio.voice\",\"name\":\"Al\",\"type\":\"audio_sample\"}" });
    try mock.reply(.{ .body = "{\"id\":\"voice_1\",\"object\":\"audio.voice.deleted\",\"deleted\":true}" });
    const consent = "{\"id\":\"cons_1\",\"object\":\"audio.voice_consent\",\"language\":\"en-US\",\"name\":\"Al\",\"created_at\":1}";
    try mock.reply(.{ .body = consent });
    try mock.reply(.{ .body = consent });
    try mock.reply(.{ .body = consent });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ consent ++ "],\"has_more\":false,\"first_id\":\"cons_1\",\"last_id\":\"cons_1\"}" });
    try mock.reply(.{ .body = "{\"id\":\"cons_1\",\"object\":\"audio.voice_consent\",\"deleted\":true}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const audio: Audio = .{ .client = &client };

    const v1 = try audio.voices().create(.{ .prompt = .{ .name = "Bob", .prompt = "warm" } }, .{});
    defer v1.deinit();
    try testing.expectEqualStrings("warm", v1.value.prompt.?);
    const v2 = try audio.voices().create(.{ .audio_sample = .{ .audio_sample = .{ .filename = "s.wav", .data = "WAV" }, .consent = "cons_1", .name = "Al" } }, .{});
    defer v2.deinit();
    const vd = try audio.voices().delete("voice_1", .{});
    defer vd.deinit();
    try testing.expect(vd.value.deleted);

    const c1 = try audio.voiceConsents().create(.{ .language = "en-US", .name = "Al", .recording = .{ .filename = "r.wav", .data = "WAV" } }, .{});
    defer c1.deinit();
    const c2 = try audio.voiceConsents().retrieve("cons_1", .{});
    defer c2.deinit();
    const c3 = try audio.voiceConsents().update("cons_1", .{ .name = "Al" }, .{});
    defer c3.deinit();
    const page = try audio.voiceConsents().list(.{ .limit = 5 }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("en-US", page.value.data[0].language);
    const cd = try audio.voiceConsents().delete("cons_1", .{});
    defer cd.deinit();

    const r = mock.requests.items;
    try testing.expect(std.mem.find(u8, r[0].body.?, "name=\"type\"\r\n\r\nprompt\r\n") != null);
    try testing.expect(std.mem.find(u8, r[0].body.?, "name=\"model\"") == null);
    try testing.expect(std.mem.find(u8, r[1].body.?, "name=\"audio_sample\"; filename=\"s.wav\"") != null);
    try testing.expect(std.mem.find(u8, r[1].body.?, "name=\"type\"\r\n\r\naudio_sample\r\n") != null);
    try testing.expectEqualStrings("https://api.openai.com/v1/audio/voices/voice_1", r[2].url);
    try testing.expect(std.mem.find(u8, r[3].body.?, "name=\"recording\"; filename=\"r.wav\"") != null);
    try testing.expectEqualStrings("https://api.openai.com/v1/audio/voice_consents/cons_1", r[4].url);
    try testing.expectEqual(std.http.Method.POST, r[5].method);
    try testing.expectEqualStrings("{\"name\":\"Al\"}", r[5].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/audio/voice_consents?limit=5", r[6].url);
    try testing.expectEqual(std.http.Method.DELETE, r[7].method);
}
