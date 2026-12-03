//! Chat Completions API (`client.chat().completions()`).

const std = @import("std");
const Client = @import("../Client.zig");
const sse = @import("../sse.zig");

pub const Role = enum { system, developer, user, assistant, tool, function };

/// One piece of multi-part user content.
pub const ContentPart = union(enum) {
    text: []const u8,
    image_url: struct { url: []const u8, detail: ?[]const u8 = null },

    pub fn jsonStringify(self: ContentPart, jw: anytype) !void {
        try jw.beginObject();
        switch (self) {
            .text => |t| {
                try jw.objectField("type");
                try jw.write("text");
                try jw.objectField("text");
                try jw.write(t);
            },
            .image_url => |img| {
                try jw.objectField("type");
                try jw.write("image_url");
                try jw.objectField("image_url");
                try jw.beginObject();
                try jw.objectField("url");
                try jw.write(img.url);
                if (img.detail) |d| {
                    try jw.objectField("detail");
                    try jw.write(d);
                }
                try jw.endObject();
            },
        }
        try jw.endObject();
    }
};

/// Message content: a plain string or a list of parts.
pub const Content = union(enum) {
    text: []const u8,
    parts: []const ContentPart,

    pub fn jsonStringify(self: Content, jw: anytype) !void {
        switch (self) {
            .text => |t| try jw.write(t),
            .parts => |p| try jw.write(p),
        }
    }
};

pub const FunctionCall = struct {
    name: []const u8,
    /// JSON-encoded arguments, as produced by the model.
    arguments: []const u8,
};

pub const ToolCall = struct {
    id: []const u8,
    type: []const u8 = "function",
    function: FunctionCall,
};

/// A message sent to the model.
pub const Message = struct {
    role: Role,
    content: ?Content = null,
    name: ?[]const u8 = null,
    /// Set on assistant messages that called tools.
    tool_calls: ?[]const ToolCall = null,
    /// Set on `tool` messages.
    tool_call_id: ?[]const u8 = null,

    pub fn system(text: []const u8) Message {
        return .{ .role = .system, .content = .{ .text = text } };
    }
    pub fn developer(text: []const u8) Message {
        return .{ .role = .developer, .content = .{ .text = text } };
    }
    pub fn user(text: []const u8) Message {
        return .{ .role = .user, .content = .{ .text = text } };
    }
    pub fn assistant(text: []const u8) Message {
        return .{ .role = .assistant, .content = .{ .text = text } };
    }
    pub fn toolResult(tool_call_id: []const u8, text: []const u8) Message {
        return .{ .role = .tool, .content = .{ .text = text }, .tool_call_id = tool_call_id };
    }
};

pub const FunctionDefinition = struct {
    name: []const u8,
    description: ?[]const u8 = null,
    /// JSON Schema for the arguments.
    parameters: ?std.json.Value = null,
    strict: ?bool = null,
};

pub const Tool = struct {
    type: []const u8 = "function",
    function: FunctionDefinition,
};

pub const StreamOptions = struct {
    include_usage: ?bool = null,
};

/// Request body for `POST /chat/completions`. Null fields are omitted.
pub const CreateParams = struct {
    model: []const u8,
    messages: []const Message,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    n: ?u32 = null,
    max_completion_tokens: ?u32 = null,
    /// Deprecated by OpenAI in favour of `max_completion_tokens`.
    max_tokens: ?u32 = null,
    stop: ?[]const []const u8 = null,
    presence_penalty: ?f64 = null,
    frequency_penalty: ?f64 = null,
    logit_bias: ?std.json.Value = null,
    logprobs: ?bool = null,
    top_logprobs: ?u32 = null,
    seed: ?i64 = null,
    user: ?[]const u8 = null,
    tools: ?[]const Tool = null,
    /// "none", "auto", "required" or `{"type":"function","function":{"name":...}}`.
    tool_choice: ?std.json.Value = null,
    parallel_tool_calls: ?bool = null,
    /// e.g. `{"type":"json_object"}` or a `json_schema` object.
    response_format: ?std.json.Value = null,
    reasoning_effort: ?[]const u8 = null,
    service_tier: ?[]const u8 = null,
    store: ?bool = null,
    metadata: ?std.json.Value = null,
    stream_options: ?StreamOptions = null,
    /// Set by `create` / `createStream`; leave null.
    stream: ?bool = null,
};

pub const Usage = struct {
    prompt_tokens: u64 = 0,
    completion_tokens: u64 = 0,
    total_tokens: u64 = 0,
    prompt_tokens_details: ?std.json.Value = null,
    completion_tokens_details: ?std.json.Value = null,
};

pub const ResponseMessage = struct {
    role: Role = .assistant,
    content: ?[]const u8 = null,
    refusal: ?[]const u8 = null,
    tool_calls: ?[]const ToolCall = null,
    annotations: ?std.json.Value = null,
};

pub const Choice = struct {
    index: u32 = 0,
    message: ResponseMessage,
    finish_reason: ?[]const u8 = null,
    logprobs: ?std.json.Value = null,
};

/// Response of `POST /chat/completions`.
pub const ChatCompletion = struct {
    id: []const u8,
    object: []const u8 = "chat.completion",
    created: i64 = 0,
    model: []const u8,
    choices: []const Choice,
    usage: ?Usage = null,
    system_fingerprint: ?[]const u8 = null,
    service_tier: ?[]const u8 = null,

    /// Text of the first choice, if any.
    pub fn text(self: ChatCompletion) ?[]const u8 {
        if (self.choices.len == 0) return null;
        return self.choices[0].message.content;
    }
};

pub const ToolCallDelta = struct {
    index: u32 = 0,
    id: ?[]const u8 = null,
    type: ?[]const u8 = null,
    function: ?struct {
        name: ?[]const u8 = null,
        arguments: ?[]const u8 = null,
    } = null,
};

pub const Delta = struct {
    role: ?Role = null,
    content: ?[]const u8 = null,
    refusal: ?[]const u8 = null,
    tool_calls: ?[]const ToolCallDelta = null,
};

pub const ChunkChoice = struct {
    index: u32 = 0,
    delta: Delta = .{},
    finish_reason: ?[]const u8 = null,
    logprobs: ?std.json.Value = null,
};

/// One streamed event of a chat completion.
pub const ChatCompletionChunk = struct {
    id: []const u8,
    object: []const u8 = "chat.completion.chunk",
    created: i64 = 0,
    model: []const u8,
    choices: []const ChunkChoice = &.{},
    usage: ?Usage = null,
    system_fingerprint: ?[]const u8 = null,

    /// Content delta of the first choice, if any.
    pub fn text(self: ChatCompletionChunk) ?[]const u8 {
        if (self.choices.len == 0) return null;
        return self.choices[0].delta.content;
    }
};

pub const ChatCompletionStream = sse.Stream(ChatCompletionChunk);

pub const Chat = struct {
    client: *Client,

    pub fn completions(self: Chat) Completions {
        return .{ .client = self.client };
    }
};

pub const Completions = struct {
    client: *Client,

    /// Creates a chat completion. Caller must `deinit` the result.
    pub fn create(self: Completions, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ChatCompletion) {
        var p = params;
        p.stream = null;
        return self.client.post(ChatCompletion, "/chat/completions", p, opts);
    }

    /// Creates a streamed chat completion. Caller must `deinit` the stream
    /// and every chunk returned by `next`.
    pub fn createStream(self: Completions, params: CreateParams, opts: Client.RequestOptions) Client.Error!ChatCompletionStream {
        var p = params;
        p.stream = true;
        return self.client.postStream(ChatCompletionChunk, "/chat/completions", p, opts);
    }
};

// Tests

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "chat create sends params and parses response" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"id":"chatcmpl-1","object":"chat.completion","created":1700000000,"model":"gpt-4o-mini",
        \\ "choices":[{"index":0,"message":{"role":"assistant","content":"Hi there!","refusal":null},
        \\ "logprobs":null,"finish_reason":"stop"}],
        \\ "usage":{"prompt_tokens":9,"completion_tokens":3,"total_tokens":12},"unknown_field":true}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "sk-test", .transport = mock.transport() });
    defer client.deinit();

    const res = try client.chat().completions().create(.{
        .model = "gpt-4o-mini",
        .messages = &.{
            .system("Be brief."),
            .{ .role = .user, .content = .{ .parts = &.{
                .{ .text = "What is this?" },
                .{ .image_url = .{ .url = "https://example.com/a.png" } },
            } } },
        },
        .temperature = 0.5,
    }, .{});
    defer res.deinit();

    try testing.expectEqualStrings("Hi there!", res.value.text().?);
    try testing.expectEqualStrings("stop", res.value.choices[0].finish_reason.?);
    try testing.expectEqual(@as(u64, 12), res.value.usage.?.total_tokens);

    const req = mock.requests.items[0];
    try testing.expectEqualStrings("https://api.openai.com/v1/chat/completions", req.url);
    try testing.expectEqualStrings(
        \\{"model":"gpt-4o-mini","messages":[{"role":"system","content":"Be brief."},{"role":"user","content":[{"type":"text","text":"What is this?"},{"type":"image_url","image_url":{"url":"https://example.com/a.png"}}]}],"temperature":0.5}
    , req.body.?);
}

test "chat create parses tool calls" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"id":"c","model":"m","choices":[{"index":0,"finish_reason":"tool_calls","message":{"role":"assistant","content":null,
        \\ "tool_calls":[{"id":"call_1","type":"function","function":{"name":"get_weather","arguments":"{\"city\":\"Paris\"}"}}]}}]}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    var schema = try std.json.parseFromSlice(std.json.Value, testing.allocator,
        \\{"type":"object","properties":{"city":{"type":"string"}}}
    , .{});
    defer schema.deinit();

    const res = try client.chat().completions().create(.{
        .model = "m",
        .messages = &.{.user("Weather in Paris?")},
        .tools = &.{.{ .function = .{ .name = "get_weather", .parameters = schema.value } }},
    }, .{});
    defer res.deinit();

    const call = res.value.choices[0].message.tool_calls.?[0];
    try testing.expectEqualStrings("call_1", call.id);
    try testing.expectEqualStrings("get_weather", call.function.name);
    try testing.expectEqualStrings("{\"city\":\"Paris\"}", call.function.arguments);
    try testing.expect(std.mem.indexOf(u8, mock.requests.items[0].body.?,
        \\"tools":[{"type":"function","function":{"name":"get_weather","parameters":{"type":"object","properties":{"city":{"type":"string"}}}}}]
    ) != null);
}

test "chat createStream yields chunks" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .headers = &.{.{ .name = "content-type", .value = "text/event-stream" }}, .body =
        \\data: {"id":"c","object":"chat.completion.chunk","created":1,"model":"m","choices":[{"index":0,"delta":{"role":"assistant","content":""}}]}
        \\
        \\data: {"id":"c","object":"chat.completion.chunk","created":1,"model":"m","choices":[{"index":0,"delta":{"content":"Hel"}}]}
        \\
        \\data: {"id":"c","object":"chat.completion.chunk","created":1,"model":"m","choices":[{"index":0,"delta":{"content":"lo"},"finish_reason":"stop"}]}
        \\
        \\data: {"id":"c","object":"chat.completion.chunk","created":1,"model":"m","choices":[],"usage":{"prompt_tokens":1,"completion_tokens":2,"total_tokens":3}}
        \\
        \\data: [DONE]
        \\
        \\
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    var stream = try client.chat().completions().createStream(.{
        .model = "m",
        .messages = &.{.user("Say hello")},
        .stream_options = .{ .include_usage = true },
    }, .{});
    defer stream.deinit();

    var text: std.ArrayList(u8) = .empty;
    defer text.deinit(testing.allocator);
    var total: u64 = 0;
    while (try stream.next()) |chunk| {
        defer chunk.deinit();
        if (chunk.value.text()) |t| try text.appendSlice(testing.allocator, t);
        if (chunk.value.usage) |u| total = u.total_tokens;
    }
    try testing.expectEqualStrings("Hello", text.items);
    try testing.expectEqual(@as(u64, 3), total);

    const req = mock.requests.items[0];
    try testing.expectEqualStrings("text/event-stream", req.header("accept").?);
    try testing.expect(std.mem.endsWith(u8, req.body.?, "\"stream_options\":{\"include_usage\":true},\"stream\":true}"));
}
