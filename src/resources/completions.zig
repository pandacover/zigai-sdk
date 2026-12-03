//! Legacy Completions API (`client.completions()`).
//!
//! OpenAI recommends Chat Completions or Responses for new code. This is
//! kept for models like `gpt-3.5-turbo-instruct` and `davinci-002`.

const std = @import("std");
const Client = @import("../Client.zig");
const sse = @import("../sse.zig");
const chat = @import("chat.zig");

pub const Prompt = union(enum) {
    text: []const u8,
    texts: []const []const u8,
    tokens: []const u32,
    token_lists: []const []const u32,

    pub fn jsonStringify(self: Prompt, jw: anytype) !void {
        switch (self) {
            inline else => |v| try jw.write(v),
        }
    }
};

pub const Stop = union(enum) {
    one: []const u8,
    many: []const []const u8,

    pub fn jsonStringify(self: Stop, jw: anytype) !void {
        switch (self) {
            inline else => |v| try jw.write(v),
        }
    }
};

/// Request body for `POST /completions`. Null fields are omitted.
pub const CreateParams = struct {
    model: []const u8,
    prompt: Prompt,
    best_of: ?u32 = null,
    echo: ?bool = null,
    frequency_penalty: ?f64 = null,
    /// Map of token id (as a string) to bias, e.g. `{"50256": -100}`.
    logit_bias: ?std.json.Value = null,
    logprobs: ?u32 = null,
    max_tokens: ?u32 = null,
    n: ?u32 = null,
    presence_penalty: ?f64 = null,
    seed: ?i64 = null,
    stop: ?Stop = null,
    stream_options: ?chat.StreamOptions = null,
    suffix: ?[]const u8 = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    user: ?[]const u8 = null,
    /// Set by `create` / `createStream`; leave null.
    stream: ?bool = null,
};

pub const Logprobs = struct {
    text_offset: ?[]const u32 = null,
    token_logprobs: ?[]const ?f64 = null,
    tokens: ?[]const []const u8 = null,
    top_logprobs: ?std.json.Value = null,
};

pub const CompletionChoice = struct {
    index: u32 = 0,
    text: []const u8 = "",
    /// "stop", "length" or "content_filter". Null on streamed chunks
    /// before the last one.
    finish_reason: ?[]const u8 = null,
    logprobs: ?Logprobs = null,
};

/// Response of `POST /completions`, and each streamed event.
pub const Completion = struct {
    id: []const u8,
    object: []const u8 = "text_completion",
    created: i64 = 0,
    model: []const u8,
    choices: []const CompletionChoice = &.{},
    system_fingerprint: ?[]const u8 = null,
    usage: ?chat.Usage = null,

    /// Text of the first choice, if any.
    pub fn text(self: Completion) ?[]const u8 {
        if (self.choices.len == 0) return null;
        return self.choices[0].text;
    }
};

pub const CompletionStream = sse.Stream(Completion);

pub const Completions = struct {
    client: *Client,

    /// Creates a completion. Caller must `deinit` the result.
    pub fn create(self: Completions, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Completion) {
        var p = params;
        p.stream = null;
        return self.client.post(Completion, "/completions", p, opts);
    }

    /// Creates a streamed completion. Caller must `deinit` the stream and
    /// every event returned by `next`.
    pub fn createStream(self: Completions, params: CreateParams, opts: Client.RequestOptions) Client.Error!CompletionStream {
        var p = params;
        p.stream = true;
        return self.client.postStream(Completion, "/completions", p, opts);
    }
};

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "completions create" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"id":"cmpl-1","object":"text_completion","created":1,"model":"gpt-3.5-turbo-instruct",
        \\"choices":[{"index":0,"text":" world","finish_reason":"stop","logprobs":{"tokens":[" world"],"token_logprobs":[-0.5],"text_offset":[5],"top_logprobs":[{" world":-0.5}]}}],
        \\"usage":{"prompt_tokens":1,"completion_tokens":1,"total_tokens":2}}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const res = try client.completions().create(.{
        .model = "gpt-3.5-turbo-instruct",
        .prompt = .{ .text = "hello" },
        .max_tokens = 5,
        .stop = .{ .many = &.{"\n"} },
        .logprobs = 1,
    }, .{});
    defer res.deinit();
    try testing.expectEqualStrings(" world", res.value.text().?);
    try testing.expectEqual(@as(?f64, -0.5), res.value.choices[0].logprobs.?.token_logprobs.?[0]);
    try testing.expectEqual(@as(u64, 2), res.value.usage.?.total_tokens);
    try testing.expectEqualStrings(
        \\{"model":"gpt-3.5-turbo-instruct","prompt":"hello","logprobs":1,"max_tokens":5,"stop":["\n"]}
    , mock.requests.items[0].body.?);
}

test "completions stream" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "data: {\"id\":\"c\",\"model\":\"m\",\"choices\":[{\"index\":0,\"text\":\"Hel\"}]}\n\n" ++
        "data: {\"id\":\"c\",\"model\":\"m\",\"choices\":[{\"index\":0,\"text\":\"lo\",\"finish_reason\":\"stop\"}]}\n\n" ++
        "data: [DONE]\n\n" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    var stream = try client.completions().createStream(.{ .model = "m", .prompt = .{ .tokens = &.{ 1, 2 } } }, .{});
    defer stream.deinit();
    var buf: std.ArrayList(u8) = .empty;
    defer buf.deinit(testing.allocator);
    while (try stream.next()) |ev| {
        defer ev.deinit();
        try buf.appendSlice(testing.allocator, ev.value.text() orelse "");
    }
    try testing.expectEqualStrings("Hello", buf.items);
    try testing.expectEqualStrings(
        \\{"model":"m","prompt":[1,2],"stream":true}
    , mock.requests.items[0].body.?);
    try testing.expectEqualStrings("text/event-stream", mock.requests.items[0].header("Accept").?);
}
