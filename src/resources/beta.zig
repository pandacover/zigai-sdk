//! Beta APIs, ported from openai-node `client.beta`: Assistants and
//! Threads (with messages, runs and run steps). Every request sends
//! `OpenAI-Beta: assistants=v2`.
//!
//! ```zig
//! const beta = zigai.beta.Beta{ .client = &client };
//! const assistant = try beta.assistants().create(.{
//!     .model = "gpt-4o",
//!     .tools = &.{.codeInterpreter()},
//! }, .{});
//! defer assistant.deinit();
//! ```

const std = @import("std");
const Client = @import("../Client.zig");
const common = @import("common.zig");
pub const threads = @import("threads.zig");

const Error = common.Error;
const RequestOptions = common.RequestOptions;
const Parsed = std.json.Parsed;

pub const CursorPage = common.CursorPage;
pub const ListParams = common.ListParams;
pub const Deleted = common.Deleted;

pub const Threads = threads.Threads;

pub const Beta = struct {
    client: *Client,

    pub fn assistants(self: Beta) Assistants {
        return .{ .client = self.client };
    }

    pub fn threads(self: Beta) Threads {
        return .{ .client = self.client };
    }
};

pub const FunctionDefinition = struct {
    name: []const u8,
    description: ?[]const u8 = null,
    /// JSON Schema for the arguments.
    parameters: ?std.json.Value = null,
    strict: ?bool = null,
};

/// An assistant tool: `code_interpreter`, `file_search` or `function`.
/// Used both in requests and responses.
pub const Tool = struct {
    type: []const u8,
    function: ?FunctionDefinition = null,
    /// `{"max_num_results": n, "ranking_options": {...}}` for file_search.
    file_search: ?std.json.Value = null,

    pub fn codeInterpreter() Tool {
        return .{ .type = "code_interpreter" };
    }
    pub fn fileSearch() Tool {
        return .{ .type = "file_search" };
    }
    pub fn functionTool(def: FunctionDefinition) Tool {
        return .{ .type = "function", .function = def };
    }
};

pub const Assistant = struct {
    id: []const u8,
    object: []const u8 = "assistant",
    created_at: i64 = 0,
    name: ?[]const u8 = null,
    description: ?[]const u8 = null,
    model: []const u8 = "",
    instructions: ?[]const u8 = null,
    tools: []const Tool = &.{},
    tool_resources: ?std.json.Value = null,
    metadata: ?std.json.Value = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    /// "auto" or a response format object.
    response_format: ?std.json.Value = null,
};

pub const CreateParams = struct {
    model: []const u8,
    name: ?[]const u8 = null,
    description: ?[]const u8 = null,
    instructions: ?[]const u8 = null,
    tools: ?[]const Tool = null,
    /// e.g. `{"code_interpreter":{"file_ids":[...]},"file_search":{"vector_store_ids":[...]}}`.
    tool_resources: ?std.json.Value = null,
    metadata: ?std.json.Value = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    /// "minimal", "low", "medium" or "high".
    reasoning_effort: ?[]const u8 = null,
    response_format: ?std.json.Value = null,
};

pub const UpdateParams = struct {
    model: ?[]const u8 = null,
    name: ?[]const u8 = null,
    description: ?[]const u8 = null,
    instructions: ?[]const u8 = null,
    tools: ?[]const Tool = null,
    tool_resources: ?std.json.Value = null,
    metadata: ?std.json.Value = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    reasoning_effort: ?[]const u8 = null,
    response_format: ?std.json.Value = null,
};

pub const Assistants = struct {
    client: *Client,

    fn api(self: Assistants) common.Api {
        return .{ .client = self.client, .beta = true };
    }

    pub fn create(self: Assistants, params: CreateParams, opts: RequestOptions) Error!Parsed(Assistant) {
        return self.api().post(Assistant, "/assistants", params, opts);
    }

    pub fn retrieve(self: Assistants, id: []const u8, opts: RequestOptions) Error!Parsed(Assistant) {
        const p = try common.path(self.client.gpa, "/assistants/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().get(Assistant, p, null, opts);
    }

    pub fn update(self: Assistants, id: []const u8, params: UpdateParams, opts: RequestOptions) Error!Parsed(Assistant) {
        const p = try common.path(self.client.gpa, "/assistants/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().post(Assistant, p, params, opts);
    }

    pub fn list(self: Assistants, params: ListParams, opts: RequestOptions) Error!Parsed(CursorPage(Assistant)) {
        return self.api().get(CursorPage(Assistant), "/assistants", params, opts);
    }

    pub fn delete(self: Assistants, id: []const u8, opts: RequestOptions) Error!Parsed(Deleted) {
        const p = try common.path(self.client.gpa, "/assistants/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().delete(Deleted, p, opts);
    }
};

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "assistants create, retrieve, update, list, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const a =
        \\{"id":"asst_1","object":"assistant","created_at":1,"name":"Math","description":null,"model":"gpt-4o",
        \\ "instructions":"Solve it.","tools":[{"type":"code_interpreter"},{"type":"function","function":{"name":"add","parameters":{"type":"object"}}}],
        \\ "tool_resources":{},"metadata":{},"top_p":1.0,"temperature":1.0,"response_format":"auto"}
    ;
    try mock.reply(.{ .body = a });
    try mock.reply(.{ .body = a });
    try mock.reply(.{ .body = a });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ a ++ "],\"first_id\":\"asst_1\",\"last_id\":\"asst_1\",\"has_more\":false}" });
    try mock.reply(.{ .body = "{\"id\":\"asst_1\",\"object\":\"assistant.deleted\",\"deleted\":true}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const assistants = (Beta{ .client = &client }).assistants();

    const created = try assistants.create(.{
        .model = "gpt-4o",
        .name = "Math",
        .instructions = "Solve it.",
        .tools = &.{ .codeInterpreter(), .functionTool(.{ .name = "add" }) },
    }, .{});
    defer created.deinit();
    try testing.expectEqualStrings("add", created.value.tools[1].function.?.name);
    try testing.expectEqualStrings("auto", created.value.response_format.?.string);
    try testing.expectEqualStrings(
        \\{"model":"gpt-4o","name":"Math","instructions":"Solve it.","tools":[{"type":"code_interpreter"},{"type":"function","function":{"name":"add"}}]}
    , mock.requests.items[0].body.?);

    (try assistants.retrieve("asst_1", .{})).deinit();
    (try assistants.update("asst_1", .{ .instructions = "Be brief." }, .{})).deinit();
    (try assistants.list(.{ .order = .asc, .before = "asst_9" }, .{})).deinit();
    const del = try assistants.delete("asst_1", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/assistants/asst_1", r[1].url);
    try testing.expectEqualStrings("{\"instructions\":\"Be brief.\"}", r[2].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/assistants?before=asst_9&order=asc", r[3].url);
    try testing.expectEqual(std.http.Method.DELETE, r[4].method);
    for (r) |req| try testing.expectEqualStrings("assistants=v2", req.header("OpenAI-Beta").?);
}

test "beta header can be overridden per request" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"id\":\"asst_1\"}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const assistants = (Beta{ .client = &client }).assistants();
    (try assistants.retrieve("asst_1", .{ .extra_headers = &.{.{ .name = "openai-beta", .value = "assistants=v3" }} })).deinit();
    try testing.expectEqualStrings("assistants=v3", mock.requests.items[0].header("OpenAI-Beta").?);
}

test {
    _ = threads;
}
