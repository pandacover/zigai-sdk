//! Evals API (`client.evals()`): evals, eval runs and run output items.

const std = @import("std");
const Value = std.json.Value;
const Client = @import("../Client.zig");
const paging = @import("paging.zig");
const graders = @import("graders.zig");

pub const Metadata = paging.Metadata;
pub const Order = paging.Order;
pub const Grader = graders.Grader;

/// Where an eval's items come from and their schema.
pub const DataSourceConfig = union(enum) {
    /// Your own items, described by a JSON Schema.
    custom: struct {
        item_schema: Value,
        include_sample_schema: ?bool = null,
    },
    /// Items taken from stored Responses / Chat Completions logs.
    logs: struct { metadata: ?Value = null },
    /// Deprecated by OpenAI in favour of `logs`.
    stored_completions: struct { metadata: ?Value = null },

    pub fn jsonStringify(self: DataSourceConfig, jw: anytype) !void {
        try jw.beginObject();
        try jw.objectField("type");
        try jw.write(@tagName(self));
        switch (self) {
            inline else => |c| inline for (comptime std.meta.fieldNames(@TypeOf(c)), comptime std.meta.fieldTypes(@TypeOf(c))) |f_name, f_type| {
                const v = @field(c, f_name);
                if (@typeInfo(f_type) != .optional or v != null) {
                    try jw.objectField(f_name);
                    try jw.write(v);
                }
            },
        }
        try jw.endObject();
    }
};

pub const Eval = struct {
    id: []const u8,
    object: []const u8 = "eval",
    created_at: i64 = 0,
    name: []const u8 = "",
    metadata: ?Metadata = null,
    /// `{"type":"custom"|"logs"|"stored_completions","schema":{...}}`.
    data_source_config: ?Value = null,
    testing_criteria: []const Grader = &.{},
};

pub const EvalDeleted = struct {
    object: []const u8 = "eval.deleted",
    deleted: bool,
    eval_id: []const u8,
};

pub const CreateParams = struct {
    data_source_config: DataSourceConfig,
    /// Graders that decide pass or fail. `text_similarity` needs
    /// `pass_threshold`.
    testing_criteria: []const Grader,
    metadata: ?Metadata = null,
    name: ?[]const u8 = null,
};

pub const UpdateParams = struct {
    metadata: ?Metadata = null,
    name: ?[]const u8 = null,
};

pub const ListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
    order_by: ?enum { created_at, updated_at } = null,
};

// Runs

/// Where a run reads items from.
pub const RunSource = union(enum) {
    /// Inline items: each `{"item": {...}, "sample": {...}?}`.
    file_content: []const Value,
    file_id: []const u8,
    /// Any other source (`stored_completions`, `responses`) as raw JSON.
    raw: Value,

    pub fn jsonStringify(self: RunSource, jw: anytype) !void {
        switch (self) {
            .raw => |v| try jw.write(v),
            .file_content => |items| {
                try jw.beginObject();
                try jw.objectField("type");
                try jw.write("file_content");
                try jw.objectField("content");
                try jw.write(items);
                try jw.endObject();
            },
            .file_id => |id| {
                try jw.beginObject();
                try jw.objectField("type");
                try jw.write("file_id");
                try jw.objectField("id");
                try jw.write(id);
                try jw.endObject();
            },
        }
    }
};

/// How a run builds its model inputs.
pub const InputMessages = union(enum) {
    /// Messages with `{{item.field}}` templates.
    template: []const graders.InputMessage,
    /// A path into each item, e.g. "item.input_trajectory".
    item_reference: []const u8,

    pub fn jsonStringify(self: InputMessages, jw: anytype) !void {
        try jw.beginObject();
        try jw.objectField("type");
        try jw.write(@tagName(self));
        switch (self) {
            .template => |t| {
                try jw.objectField("template");
                try jw.write(t);
            },
            .item_reference => |r| {
                try jw.objectField("item_reference");
                try jw.write(r);
            },
        }
        try jw.endObject();
    }
};

pub const RunSamplingParams = struct {
    max_completion_tokens: ?u32 = null,
    reasoning_effort: ?[]const u8 = null,
    seed: ?i64 = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    response_format: ?Value = null,
    tools: ?Value = null,
    /// Responses data source only.
    text: ?Value = null,
};

/// What a run evaluates.
pub const RunDataSource = union(enum) {
    /// Grade items that already hold the samples.
    jsonl: struct { source: RunSource },
    /// Sample a model with Chat Completions, then grade.
    completions: ModelDataSource,
    /// Sample a model with the Responses API, then grade.
    responses: ModelDataSource,
    raw: Value,

    pub const ModelDataSource = struct {
        source: RunSource,
        input_messages: ?InputMessages = null,
        model: ?[]const u8 = null,
        sampling_params: ?RunSamplingParams = null,
    };

    pub fn jsonStringify(self: RunDataSource, jw: anytype) !void {
        switch (self) {
            .raw => |v| try jw.write(v),
            inline else => |d, tag| {
                try jw.beginObject();
                try jw.objectField("type");
                try jw.write(@tagName(tag));
                inline for (comptime std.meta.fieldNames(@TypeOf(d)), comptime std.meta.fieldTypes(@TypeOf(d))) |f_name, f_type| {
                    const v = @field(d, f_name);
                    if (@typeInfo(f_type) != .optional or v != null) {
                        try jw.objectField(f_name);
                        try jw.write(v);
                    }
                }
                try jw.endObject();
            },
        }
    }
};

pub const EvalApiError = struct {
    code: []const u8 = "",
    message: []const u8 = "",
};

pub const ResultCounts = struct {
    errored: u64 = 0,
    failed: u64 = 0,
    passed: u64 = 0,
    total: u64 = 0,
};

pub const PerModelUsage = struct {
    model_name: []const u8 = "",
    invocation_count: u64 = 0,
    prompt_tokens: u64 = 0,
    completion_tokens: u64 = 0,
    cached_tokens: u64 = 0,
    total_tokens: u64 = 0,
};

pub const PerTestingCriteriaResult = struct {
    testing_criteria: []const u8 = "",
    passed: u64 = 0,
    failed: u64 = 0,
};

pub const Run = struct {
    id: []const u8,
    object: []const u8 = "eval.run",
    eval_id: []const u8,
    created_at: i64 = 0,
    name: []const u8 = "",
    model: ?[]const u8 = null,
    /// "queued", "in_progress", "completed", "canceled" or "failed".
    status: []const u8,
    report_url: ?[]const u8 = null,
    metadata: ?Metadata = null,
    @"error": ?EvalApiError = null,
    result_counts: ResultCounts = .{},
    per_model_usage: ?[]const PerModelUsage = null,
    per_testing_criteria_results: ?[]const PerTestingCriteriaResult = null,
    /// The run's data source as raw JSON.
    data_source: ?Value = null,
};

pub const RunDeleted = struct {
    object: ?[]const u8 = null,
    deleted: ?bool = null,
    run_id: ?[]const u8 = null,
};

pub const RunCreateParams = struct {
    data_source: RunDataSource,
    metadata: ?Metadata = null,
    name: ?[]const u8 = null,
};

pub const RunListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
    status: ?enum { queued, in_progress, completed, canceled, failed } = null,
};

// Output items

pub const OutputItemResult = struct {
    name: []const u8 = "",
    passed: bool = false,
    score: f64 = 0,
    type: ?[]const u8 = null,
    sample: ?Value = null,
};

pub const OutputItemSample = struct {
    model: []const u8 = "",
    finish_reason: []const u8 = "",
    input: []const struct { role: []const u8 = "", content: []const u8 = "" } = &.{},
    output: []const struct { role: ?[]const u8 = null, content: ?[]const u8 = null } = &.{},
    @"error": ?EvalApiError = null,
    max_completion_tokens: ?u64 = null,
    seed: ?i64 = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    usage: ?struct {
        cached_tokens: u64 = 0,
        completion_tokens: u64 = 0,
        prompt_tokens: u64 = 0,
        total_tokens: u64 = 0,
    } = null,
};

pub const OutputItem = struct {
    id: []const u8,
    object: []const u8 = "eval.run.output_item",
    eval_id: []const u8,
    run_id: []const u8,
    created_at: i64 = 0,
    status: []const u8 = "",
    datasource_item_id: u64 = 0,
    datasource_item: ?Value = null,
    results: []const OutputItemResult = &.{},
    sample: ?OutputItemSample = null,
};

pub const OutputItemListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
    status: ?enum { fail, pass } = null,
};

// Resources

pub const Evals = struct {
    client: *Client,

    /// Creates an eval: a data source config plus testing criteria.
    pub fn create(self: Evals, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Eval) {
        return self.client.post(Eval, "/evals", params, opts);
    }

    pub fn retrieve(self: Evals, eval_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Eval) {
        const path = try paging.idPath(self.client.gpa, "/evals/{s}", .{eval_id});
        defer self.client.gpa.free(path);
        return self.client.request(Eval, .GET, path, null, opts);
    }

    /// Updates an eval's name or metadata.
    pub fn update(self: Evals, eval_id: []const u8, params: UpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Eval) {
        const path = try paging.idPath(self.client.gpa, "/evals/{s}", .{eval_id});
        defer self.client.gpa.free(path);
        return self.client.post(Eval, path, params, opts);
    }

    /// Lists evals for the project, one page at a time.
    pub fn list(self: Evals, params: ListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(paging.CursorPage(Eval)) {
        return paging.getList(self.client, Eval, "/evals", params, opts);
    }

    pub fn delete(self: Evals, eval_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(EvalDeleted) {
        const path = try paging.idPath(self.client.gpa, "/evals/{s}", .{eval_id});
        defer self.client.gpa.free(path);
        return self.client.request(EvalDeleted, .DELETE, path, null, opts);
    }

    /// `client.evals().runs()`.
    pub fn runs(self: Evals) Runs {
        return .{ .client = self.client };
    }
};

pub const Runs = struct {
    client: *Client,

    /// Starts a run of an eval over a data source.
    pub fn create(self: Runs, eval_id: []const u8, params: RunCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Run) {
        const path = try paging.idPath(self.client.gpa, "/evals/{s}/runs", .{eval_id});
        defer self.client.gpa.free(path);
        return self.client.post(Run, path, params, opts);
    }

    pub fn retrieve(self: Runs, eval_id: []const u8, run_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Run) {
        return self.runRequest(Run, .GET, "/evals/{s}/runs/{s}", eval_id, run_id, opts);
    }

    /// Lists the runs of an eval, one page at a time.
    pub fn list(self: Runs, eval_id: []const u8, params: RunListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(paging.CursorPage(Run)) {
        const path = try paging.idPath(self.client.gpa, "/evals/{s}/runs", .{eval_id});
        defer self.client.gpa.free(path);
        return paging.getList(self.client, Run, path, params, opts);
    }

    pub fn delete(self: Runs, eval_id: []const u8, run_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(RunDeleted) {
        return self.runRequest(RunDeleted, .DELETE, "/evals/{s}/runs/{s}", eval_id, run_id, opts);
    }

    /// Cancels an in-progress run.
    pub fn cancel(self: Runs, eval_id: []const u8, run_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Run) {
        return self.runRequest(Run, .POST, "/evals/{s}/runs/{s}/cancel", eval_id, run_id, opts);
    }

    /// `client.evals().runs().outputItems()`.
    pub fn outputItems(self: Runs) OutputItems {
        return .{ .client = self.client };
    }

    fn runRequest(self: Runs, comptime T: type, method: std.http.Method, comptime fmt: []const u8, eval_id: []const u8, run_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(T) {
        const path = try paging.idPath(self.client.gpa, fmt, .{ eval_id, run_id });
        defer self.client.gpa.free(path);
        return self.client.request(T, method, path, null, opts);
    }
};

pub const OutputItems = struct {
    client: *Client,

    pub fn retrieve(self: OutputItems, eval_id: []const u8, run_id: []const u8, output_item_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(OutputItem) {
        const path = try paging.idPath(self.client.gpa, "/evals/{s}/runs/{s}/output_items/{s}", .{ eval_id, run_id, output_item_id });
        defer self.client.gpa.free(path);
        return self.client.request(OutputItem, .GET, path, null, opts);
    }

    /// Lists the graded items of a run, one page at a time.
    pub fn list(self: OutputItems, eval_id: []const u8, run_id: []const u8, params: OutputItemListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(paging.CursorPage(OutputItem)) {
        const path = try paging.idPath(self.client.gpa, "/evals/{s}/runs/{s}/output_items", .{ eval_id, run_id });
        defer self.client.gpa.free(path);
        return paging.getList(self.client, OutputItem, path, params, opts);
    }
};

// Tests

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

const eval_json =
    \\{"id":"eval_1","object":"eval","created_at":1,"name":"Math","metadata":null,
    \\"data_source_config":{"type":"custom","schema":{"type":"object"}},
    \\"testing_criteria":[{"type":"string_check","name":"exact","input":"{{sample.output_text}}","reference":"{{item.answer}}","operation":"eq"},
    \\{"type":"text_similarity","name":"sim","input":"a","reference":"b","evaluation_metric":"fuzzy_match","pass_threshold":0.8}]}
;

test "evals create, retrieve, update, list, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = eval_json });
    try mock.reply(.{ .body = eval_json });
    try mock.reply(.{ .body = eval_json });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ eval_json ++ "],\"has_more\":false,\"first_id\":\"eval_1\",\"last_id\":\"eval_1\"}" });
    try mock.reply(.{ .body =
        \\{"object":"eval.deleted","deleted":true,"eval_id":"eval_1"}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const evals = client.evals();

    var schema = try std.json.parseFromSlice(Value, testing.allocator,
        \\{"type":"object","properties":{"question":{"type":"string"},"answer":{"type":"string"}}}
    , .{});
    defer schema.deinit();

    const created = try evals.create(.{
        .name = "Math",
        .data_source_config = .{ .custom = .{ .item_schema = schema.value, .include_sample_schema = true } },
        .testing_criteria = &.{
            .{ .string_check = .{ .name = "exact", .input = "{{sample.output_text}}", .reference = "{{item.answer}}", .operation = "eq" } },
            .{ .text_similarity = .{ .name = "sim", .input = "a", .reference = "b", .evaluation_metric = "fuzzy_match", .pass_threshold = 0.8 } },
        },
    }, .{});
    defer created.deinit();
    try testing.expectEqualStrings("Math", created.value.name);
    try testing.expectEqual(@as(?f64, 0.8), created.value.testing_criteria[1].text_similarity.pass_threshold);
    try testing.expectEqualStrings(
        \\{"data_source_config":{"type":"custom","item_schema":{"type":"object","properties":{"question":{"type":"string"},"answer":{"type":"string"}}},"include_sample_schema":true},"testing_criteria":[{"type":"string_check","name":"exact","input":"{{sample.output_text}}","reference":"{{item.answer}}","operation":"eq"},{"type":"text_similarity","name":"sim","input":"a","reference":"b","evaluation_metric":"fuzzy_match","pass_threshold":0.8}],"name":"Math"}
    , mock.requests.items[0].body.?);

    (try evals.retrieve("eval_1", .{})).deinit();
    (try evals.update("eval_1", .{ .name = "Math v2" }, .{})).deinit();
    try testing.expectEqualStrings(
        \\{"name":"Math v2"}
    , mock.requests.items[2].body.?);
    try testing.expectEqual(std.http.Method.POST, mock.requests.items[2].method);

    const page = try evals.list(.{ .limit = 5, .order = .asc, .order_by = .updated_at }, .{});
    defer page.deinit();
    try testing.expectEqual(@as(usize, 1), page.value.data.len);
    try testing.expectEqualStrings("https://api.openai.com/v1/evals?limit=5&order=asc&order_by=updated_at", mock.requests.items[3].url);

    const del = try evals.delete("eval_1", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);
    try testing.expectEqual(std.http.Method.DELETE, mock.requests.items[4].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/evals/eval_1", mock.requests.items[4].url);
}

test "evals logs data source config" {
    const s = try Client.encodeJson(testing.allocator, DataSourceConfig{ .logs = .{} });
    defer testing.allocator.free(s);
    try testing.expectEqualStrings("{\"type\":\"logs\"}", s);
}

const run_json =
    \\{"id":"evalrun_1","object":"eval.run","eval_id":"eval_1","created_at":2,"name":"r","model":"gpt-4o-mini",
    \\"status":"completed","report_url":"https://platform.openai.com/evals/eval_1","metadata":null,"error":null,
    \\"result_counts":{"errored":0,"failed":1,"passed":3,"total":4},
    \\"per_model_usage":[{"model_name":"gpt-4o-mini","invocation_count":4,"prompt_tokens":40,"completion_tokens":8,"cached_tokens":0,"total_tokens":48}],
    \\"per_testing_criteria_results":[{"testing_criteria":"exact","passed":3,"failed":1}],
    \\"data_source":{"type":"completions","source":{"type":"file_id","id":"file-1"}}}
;

test "eval runs create, retrieve, list, cancel, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = run_json });
    try mock.reply(.{ .body = run_json });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ run_json ++ "],\"has_more\":false}" });
    try mock.reply(.{ .body = run_json });
    try mock.reply(.{ .body =
        \\{"object":"eval.run.deleted","deleted":true,"run_id":"evalrun_1"}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const runs = client.evals().runs();

    var item = try std.json.parseFromSlice(Value, testing.allocator,
        \\{"item":{"question":"2+2?","answer":"4"}}
    , .{});
    defer item.deinit();

    const run = try runs.create("eval_1", .{
        .name = "r",
        .data_source = .{ .completions = .{
            .source = .{ .file_content = &.{item.value} },
            .model = "gpt-4o-mini",
            .input_messages = .{ .template = &.{
                .init("developer", "Answer with a number."),
                .init("user", "{{item.question}}"),
            } },
            .sampling_params = .{ .temperature = 0, .max_completion_tokens = 16 },
        } },
    }, .{});
    defer run.deinit();
    try testing.expectEqual(@as(u64, 3), run.value.result_counts.passed);
    try testing.expectEqual(@as(u64, 48), run.value.per_model_usage.?[0].total_tokens);
    try testing.expectEqualStrings("https://api.openai.com/v1/evals/eval_1/runs", mock.requests.items[0].url);
    try testing.expectEqualStrings(
        \\{"data_source":{"type":"completions","source":{"type":"file_content","content":[{"item":{"question":"2+2?","answer":"4"}}]},"input_messages":{"type":"template","template":[{"role":"developer","content":"Answer with a number."},{"role":"user","content":"{{item.question}}"}]},"model":"gpt-4o-mini","sampling_params":{"max_completion_tokens":16,"temperature":0}},"name":"r"}
    , mock.requests.items[0].body.?);

    (try runs.retrieve("eval_1", "evalrun_1", .{})).deinit();
    try testing.expectEqualStrings("https://api.openai.com/v1/evals/eval_1/runs/evalrun_1", mock.requests.items[1].url);

    const page = try runs.list("eval_1", .{ .status = .completed, .order = .desc }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("https://api.openai.com/v1/evals/eval_1/runs?order=desc&status=completed", mock.requests.items[2].url);

    (try runs.cancel("eval_1", "evalrun_1", .{})).deinit();
    try testing.expectEqual(std.http.Method.POST, mock.requests.items[3].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/evals/eval_1/runs/evalrun_1/cancel", mock.requests.items[3].url);

    const del = try runs.delete("eval_1", "evalrun_1", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted.?);
    try testing.expectEqual(std.http.Method.DELETE, mock.requests.items[4].method);
}

test "eval run jsonl data source" {
    const s = try Client.encodeJson(testing.allocator, RunCreateParams{
        .data_source = .{ .jsonl = .{ .source = .{ .file_id = "file-9" } } },
    });
    defer testing.allocator.free(s);
    try testing.expectEqualStrings(
        \\{"data_source":{"type":"jsonl","source":{"type":"file_id","id":"file-9"}}}
    , s);
}

test "eval run output items" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const item_json =
        \\{"id":"outputitem_1","object":"eval.run.output_item","eval_id":"eval_1","run_id":"evalrun_1","created_at":3,
        \\"status":"pass","datasource_item_id":0,"datasource_item":{"answer":"4"},
        \\"results":[{"name":"exact","passed":true,"score":1.0,"type":"string_check","sample":null}],
        \\"sample":{"model":"gpt-4o-mini","finish_reason":"stop","input":[{"role":"user","content":"2+2?"}],"output":[{"role":"assistant","content":"4"}],
        \\"error":{"code":"","message":""},"max_completion_tokens":16,"seed":1,"temperature":0,"top_p":1,
        \\"usage":{"cached_tokens":0,"completion_tokens":1,"prompt_tokens":10,"total_tokens":11}}}
    ;
    try mock.reply(.{ .body = item_json });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ item_json ++ "],\"has_more\":false}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const items = client.evals().runs().outputItems();

    const got = try items.retrieve("eval_1", "evalrun_1", "outputitem_1", .{});
    defer got.deinit();
    try testing.expect(got.value.results[0].passed);
    try testing.expectEqualStrings("4", got.value.sample.?.output[0].content.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/evals/eval_1/runs/evalrun_1/output_items/outputitem_1", mock.requests.items[0].url);

    const page = try items.list("eval_1", "evalrun_1", .{ .status = .fail, .limit = 20 }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("https://api.openai.com/v1/evals/eval_1/runs/evalrun_1/output_items?limit=20&status=fail", mock.requests.items[1].url);
}
