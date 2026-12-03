//! Responses API (`client.responses()`), OpenAI's newer generation API.

const std = @import("std");
const Client = @import("../Client.zig");
const sse = @import("../sse.zig");

/// One input item. Use `raw` for item types not modelled here.
pub const InputItem = union(enum) {
    message: struct { role: []const u8, content: []const u8 },
    function_call_output: struct { call_id: []const u8, output: []const u8 },
    raw: std.json.Value,

    pub fn jsonStringify(self: InputItem, jw: anytype) !void {
        switch (self) {
            .message => |m| {
                try jw.beginObject();
                try jw.objectField("type");
                try jw.write("message");
                try jw.objectField("role");
                try jw.write(m.role);
                try jw.objectField("content");
                try jw.write(m.content);
                try jw.endObject();
            },
            .function_call_output => |f| {
                try jw.beginObject();
                try jw.objectField("type");
                try jw.write("function_call_output");
                try jw.objectField("call_id");
                try jw.write(f.call_id);
                try jw.objectField("output");
                try jw.write(f.output);
                try jw.endObject();
            },
            .raw => |v| try jw.write(v),
        }
    }
};

pub const Input = union(enum) {
    text: []const u8,
    items: []const InputItem,

    pub fn jsonStringify(self: Input, jw: anytype) !void {
        switch (self) {
            .text => |t| try jw.write(t),
            .items => |i| try jw.write(i),
        }
    }
};

pub const Reasoning = struct {
    /// "minimal", "low", "medium" or "high".
    effort: ?[]const u8 = null,
    /// "auto", "concise" or "detailed".
    summary: ?[]const u8 = null,
};

/// Request body for `POST /responses`. Null fields are omitted.
pub const CreateParams = struct {
    model: []const u8,
    input: ?Input = null,
    instructions: ?[]const u8 = null,
    max_output_tokens: ?u32 = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    previous_response_id: ?[]const u8 = null,
    store: ?bool = null,
    background: ?bool = null,
    /// Array of tool definitions, passed through as JSON.
    tools: ?std.json.Value = null,
    tool_choice: ?std.json.Value = null,
    parallel_tool_calls: ?bool = null,
    /// Text output config, e.g. `{"format":{"type":"json_schema",...}}`.
    text: ?std.json.Value = null,
    reasoning: ?Reasoning = null,
    include: ?[]const []const u8 = null,
    metadata: ?std.json.Value = null,
    truncation: ?[]const u8 = null,
    service_tier: ?[]const u8 = null,
    user: ?[]const u8 = null,
    /// Set by `create` / `createStream`; leave null.
    stream: ?bool = null,
};

pub const OutputContent = struct {
    /// "output_text", "refusal", "reasoning_text"...
    type: []const u8,
    text: ?[]const u8 = null,
    refusal: ?[]const u8 = null,
    annotations: ?std.json.Value = null,
};

/// An item in `Response.output`. Fields not used by an item type are null.
pub const OutputItem = struct {
    /// "message", "function_call", "reasoning", "web_search_call"...
    type: []const u8,
    id: ?[]const u8 = null,
    status: ?[]const u8 = null,
    role: ?[]const u8 = null,
    content: ?[]const OutputContent = null,
    /// function_call fields
    name: ?[]const u8 = null,
    arguments: ?[]const u8 = null,
    call_id: ?[]const u8 = null,
    /// reasoning summary parts
    summary: ?std.json.Value = null,
};

pub const Usage = struct {
    input_tokens: u64 = 0,
    output_tokens: u64 = 0,
    total_tokens: u64 = 0,
    input_tokens_details: ?std.json.Value = null,
    output_tokens_details: ?std.json.Value = null,
};

pub const Response = struct {
    id: []const u8,
    object: []const u8 = "response",
    created_at: f64 = 0,
    /// "completed", "failed", "in_progress", "incomplete", "queued", "cancelled".
    status: ?[]const u8 = null,
    model: []const u8 = "",
    output: []const OutputItem = &.{},
    usage: ?Usage = null,
    @"error": ?std.json.Value = null,
    incomplete_details: ?std.json.Value = null,
    previous_response_id: ?[]const u8 = null,
    metadata: ?std.json.Value = null,

    /// Joins all `output_text` parts of message items, like openai-node's
    /// `response.output_text`. Caller owns the result.
    pub fn outputText(self: Response, gpa: std.mem.Allocator) std.mem.Allocator.Error![]u8 {
        var out: std.ArrayList(u8) = .empty;
        errdefer out.deinit(gpa);
        for (self.output) |item| {
            if (!std.mem.eql(u8, item.type, "message")) continue;
            for (item.content orelse continue) |c| {
                if (std.mem.eql(u8, c.type, "output_text")) {
                    if (c.text) |t| try out.appendSlice(gpa, t);
                }
            }
        }
        return out.toOwnedSlice(gpa);
    }
};

/// A streamed event. Check `type`, e.g. "response.output_text.delta",
/// "response.completed". Fields not used by an event type are null.
pub const StreamEvent = struct {
    type: []const u8,
    sequence_number: ?u64 = null,
    response: ?Response = null,
    item: ?OutputItem = null,
    item_id: ?[]const u8 = null,
    output_index: ?u32 = null,
    content_index: ?u32 = null,
    /// Text or arguments delta.
    delta: ?[]const u8 = null,
    /// Final text on "*.done" events.
    text: ?[]const u8 = null,
    arguments: ?[]const u8 = null,
    part: ?std.json.Value = null,
};

pub const ResponseStream = sse.Stream(StreamEvent);

pub const Responses = struct {
    client: *Client,

    /// Creates a model response. Caller must `deinit` the result.
    pub fn create(self: Responses, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Response) {
        var p = params;
        p.stream = null;
        return self.client.post(Response, "/responses", p, opts);
    }

    /// Creates a streamed model response.
    pub fn createStream(self: Responses, params: CreateParams, opts: Client.RequestOptions) Client.Error!ResponseStream {
        var p = params;
        p.stream = true;
        return self.client.postStream(StreamEvent, "/responses", p, opts);
    }

    /// Fetches a stored response by id.
    pub fn retrieve(self: Responses, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Response) {
        const path = try responsePath(self.client.gpa, id, "");
        defer self.client.gpa.free(path);
        return self.client.request(Response, .GET, path, null, opts);
    }

    /// Cancels a background response.
    pub fn cancel(self: Responses, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Response) {
        const path = try responsePath(self.client.gpa, id, "/cancel");
        defer self.client.gpa.free(path);
        return self.client.request(Response, .POST, path, null, opts);
    }

    /// Deletes a stored response.
    pub fn delete(self: Responses, id: []const u8, opts: Client.RequestOptions) Client.Error!void {
        const path = try responsePath(self.client.gpa, id, "");
        defer self.client.gpa.free(path);
        const res = try self.client.send(.DELETE, path, null, opts);
        res.close();
    }
};

fn responsePath(gpa: std.mem.Allocator, id: []const u8, suffix: []const u8) ![]u8 {
    const seg = try Client.pathSegment(gpa, id);
    defer gpa.free(seg);
    return std.fmt.allocPrint(gpa, "/responses/{s}{s}", .{ seg, suffix });
}

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

const sample_response =
    \\{"id":"resp_1","object":"response","created_at":1741476542,"status":"completed","model":"gpt-4.1",
    \\ "output":[
    \\  {"type":"reasoning","id":"rs_1","summary":[]},
    \\  {"type":"message","id":"msg_1","status":"completed","role":"assistant",
    \\   "content":[{"type":"output_text","text":"Hello, ","annotations":[]},{"type":"output_text","text":"world!","annotations":[]}]},
    \\  {"type":"function_call","id":"fc_1","call_id":"call_1","name":"lookup","arguments":"{}","status":"completed"}
    \\ ],
    \\ "usage":{"input_tokens":5,"output_tokens":4,"total_tokens":9},"tools":[],"text":{"format":{"type":"text"}}}
;

test "responses create sends input and parses output" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = sample_response });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const res = try client.responses().create(.{
        .model = "gpt-4.1",
        .instructions = "Be nice.",
        .input = .{ .items = &.{
            .{ .message = .{ .role = "user", .content = "Hi" } },
            .{ .function_call_output = .{ .call_id = "call_0", .output = "42" } },
        } },
        .reasoning = .{ .effort = "low" },
    }, .{});
    defer res.deinit();

    const text = try res.value.outputText(testing.allocator);
    defer testing.allocator.free(text);
    try testing.expectEqualStrings("Hello, world!", text);
    try testing.expectEqualStrings("completed", res.value.status.?);
    try testing.expectEqualStrings("lookup", res.value.output[2].name.?);
    try testing.expectEqual(@as(u64, 9), res.value.usage.?.total_tokens);

    try testing.expectEqualStrings(
        \\{"model":"gpt-4.1","input":[{"type":"message","role":"user","content":"Hi"},{"type":"function_call_output","call_id":"call_0","output":"42"}],"instructions":"Be nice.","reasoning":{"effort":"low"}}
    , mock.requests.items[0].body.?);
}

test "responses createStream yields typed events" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\event: response.created
        \\data: {"type":"response.created","sequence_number":0,"response":{"id":"resp_1","status":"in_progress","output":[]}}
        \\
        \\event: response.output_text.delta
        \\data: {"type":"response.output_text.delta","sequence_number":1,"item_id":"msg_1","output_index":0,"content_index":0,"delta":"Hi"}
        \\
        \\event: response.output_text.delta
        \\data: {"type":"response.output_text.delta","sequence_number":2,"item_id":"msg_1","output_index":0,"content_index":0,"delta":"!"}
        \\
        \\event: response.completed
        \\data: {"type":"response.completed","sequence_number":3,"response":{"id":"resp_1","status":"completed","output":[]}}
        \\
        \\
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    var stream = try client.responses().createStream(.{ .model = "gpt-4.1", .input = .{ .text = "Hi" } }, .{});
    defer stream.deinit();

    var text: std.ArrayList(u8) = .empty;
    defer text.deinit(testing.allocator);
    var final_status: ?[]u8 = null;
    defer if (final_status) |s| testing.allocator.free(s);
    while (try stream.next()) |ev| {
        defer ev.deinit();
        if (std.mem.eql(u8, ev.value.type, "response.output_text.delta")) {
            try text.appendSlice(testing.allocator, ev.value.delta.?);
        } else if (std.mem.eql(u8, ev.value.type, "response.completed")) {
            final_status = try testing.allocator.dupe(u8, ev.value.response.?.status.?);
        }
    }
    try testing.expectEqualStrings("Hi!", text.items);
    try testing.expectEqualStrings("completed", final_status.?);
    try testing.expectEqualStrings(
        \\{"model":"gpt-4.1","input":"Hi","stream":true}
    , mock.requests.items[0].body.?);
}

test "responses retrieve, cancel, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = sample_response });
    try mock.reply(.{ .body = "{\"id\":\"resp_1\",\"status\":\"cancelled\"}" });
    try mock.reply(.{ .body = "{\"id\":\"resp_1\",\"object\":\"response\",\"deleted\":true}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const got = try client.responses().retrieve("resp_1", .{});
    got.deinit();
    const cancelled = try client.responses().cancel("resp_1", .{});
    defer cancelled.deinit();
    try testing.expectEqualStrings("cancelled", cancelled.value.status.?);
    try client.responses().delete("resp_1", .{});

    try testing.expectEqualStrings("https://api.openai.com/v1/responses/resp_1", mock.requests.items[0].url);
    try testing.expectEqual(std.http.Method.POST, mock.requests.items[1].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/responses/resp_1/cancel", mock.requests.items[1].url);
    try testing.expectEqual(std.http.Method.DELETE, mock.requests.items[2].method);
}
