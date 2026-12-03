//! Fine-tuning API (`client.fineTuning()`): jobs, job events and
//! checkpoints, checkpoint permissions, and alpha grader tools.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");
const paging = @import("paging.zig");
const graders = @import("graders.zig");
const tagged = @import("tagged.zig");

pub const Metadata = paging.Metadata;
pub const Grader = graders.Grader;

/// A hyperparameter that is either "auto" or a number.
pub fn AutoOr(comptime T: type) type {
    return union(enum) {
        auto,
        value: T,

        const Self = @This();

        pub fn jsonStringify(self: Self, jw: anytype) !void {
            switch (self) {
                .auto => try jw.write("auto"),
                .value => |v| try jw.write(v),
            }
        }

        pub fn jsonParse(a: Allocator, source: anytype, options: std.json.ParseOptions) !Self {
            if (try source.peekNextTokenType() == .string) {
                const s = try std.json.innerParse([]const u8, a, source, options);
                return if (std.mem.eql(u8, s, "auto")) .auto else error.UnexpectedToken;
            }
            return .{ .value = try std.json.innerParse(T, a, source, options) };
        }

        pub fn jsonParseFromValue(a: Allocator, v: std.json.Value, options: std.json.ParseOptions) !Self {
            return switch (v) {
                .string => |s| if (std.mem.eql(u8, s, "auto")) .auto else error.UnexpectedToken,
                else => .{ .value = try std.json.innerParseFromValue(T, a, v, options) },
            };
        }
    };
}

pub const Hyperparameters = struct {
    batch_size: ?AutoOr(u32) = null,
    learning_rate_multiplier: ?AutoOr(f64) = null,
    n_epochs: ?AutoOr(u32) = null,
};

pub const DpoHyperparameters = struct {
    batch_size: ?AutoOr(u32) = null,
    beta: ?AutoOr(f64) = null,
    learning_rate_multiplier: ?AutoOr(f64) = null,
    n_epochs: ?AutoOr(u32) = null,
};

pub const ReinforcementHyperparameters = struct {
    batch_size: ?AutoOr(u32) = null,
    compute_multiplier: ?AutoOr(f64) = null,
    eval_interval: ?AutoOr(u32) = null,
    eval_samples: ?AutoOr(u32) = null,
    learning_rate_multiplier: ?AutoOr(f64) = null,
    n_epochs: ?AutoOr(u32) = null,
    /// "default", "low", "medium" or "high".
    reasoning_effort: ?[]const u8 = null,
};

pub const SupervisedMethod = struct {
    hyperparameters: ?Hyperparameters = null,
};

pub const DpoMethod = struct {
    hyperparameters: ?DpoHyperparameters = null,
};

pub const ReinforcementMethod = struct {
    grader: Grader,
    hyperparameters: ?ReinforcementHyperparameters = null,
};

/// The fine-tuning method. JSON is `{"type":"dpo","dpo":{...}}`. An
/// unknown method type in a response parses as `.raw`.
pub const Method = union(enum) {
    supervised: SupervisedMethod,
    dpo: DpoMethod,
    reinforcement: ReinforcementMethod,
    raw: std.json.Value,

    pub fn jsonStringify(self: Method, jw: anytype) !void {
        return tagged.write(self, jw, .nested);
    }
    pub fn jsonParse(a: Allocator, source: anytype, options: std.json.ParseOptions) !Method {
        return tagged.parse(Method, a, try std.json.Value.jsonParse(a, source, options), options, .nested, .own);
    }
    pub fn jsonParseFromValue(a: Allocator, v: std.json.Value, options: std.json.ParseOptions) !Method {
        return tagged.parse(Method, a, v, options, .nested, .copy);
    }
};

pub const WandbIntegration = struct {
    project: []const u8,
    entity: ?[]const u8 = null,
    name: ?[]const u8 = null,
    tags: ?[]const []const u8 = null,
};

/// A job integration. JSON is `{"type":"wandb","wandb":{...}}`. Unknown
/// integration types in a response parse as `.raw`.
pub const Integration = union(enum) {
    wandb: WandbIntegration,
    raw: std.json.Value,

    pub fn jsonStringify(self: Integration, jw: anytype) !void {
        return tagged.write(self, jw, .nested);
    }
    pub fn jsonParse(a: Allocator, source: anytype, options: std.json.ParseOptions) !Integration {
        return tagged.parse(Integration, a, try std.json.Value.jsonParse(a, source, options), options, .nested, .own);
    }
    pub fn jsonParseFromValue(a: Allocator, v: std.json.Value, options: std.json.ParseOptions) !Integration {
        return tagged.parse(Integration, a, v, options, .nested, .copy);
    }
};

pub const JobError = struct {
    code: []const u8 = "",
    message: []const u8 = "",
    param: ?[]const u8 = null,
};

pub const FineTuningJob = struct {
    id: []const u8,
    object: []const u8 = "fine_tuning.job",
    created_at: i64 = 0,
    model: []const u8,
    organization_id: []const u8 = "",
    /// "validating_files", "queued", "running", "succeeded", "failed" or
    /// "cancelled". A string so new values parse.
    status: []const u8,
    training_file: []const u8,
    validation_file: ?[]const u8 = null,
    fine_tuned_model: ?[]const u8 = null,
    finished_at: ?i64 = null,
    estimated_finish: ?i64 = null,
    @"error": ?JobError = null,
    hyperparameters: ?Hyperparameters = null,
    result_files: []const []const u8 = &.{},
    seed: ?i64 = null,
    trained_tokens: ?u64 = null,
    integrations: ?[]const Integration = null,
    metadata: ?Metadata = null,
    method: ?Method = null,
};

pub const FineTuningJobEvent = struct {
    id: []const u8,
    object: []const u8 = "fine_tuning.job.event",
    created_at: i64 = 0,
    /// "info", "warn" or "error".
    level: []const u8 = "info",
    message: []const u8 = "",
    /// "message" or "metrics".
    type: ?[]const u8 = null,
    data: ?std.json.Value = null,
};

pub const CheckpointMetrics = struct {
    full_valid_loss: ?f64 = null,
    full_valid_mean_token_accuracy: ?f64 = null,
    step: ?f64 = null,
    train_loss: ?f64 = null,
    train_mean_token_accuracy: ?f64 = null,
    valid_loss: ?f64 = null,
    valid_mean_token_accuracy: ?f64 = null,
};

pub const FineTuningJobCheckpoint = struct {
    id: []const u8,
    object: []const u8 = "fine_tuning.job.checkpoint",
    created_at: i64 = 0,
    fine_tuned_model_checkpoint: []const u8,
    fine_tuning_job_id: []const u8,
    step_number: u64 = 0,
    metrics: CheckpointMetrics = .{},
};

pub const CreateParams = struct {
    /// Base model, e.g. "gpt-4o-mini" or "gpt-4.1-mini-2025-04-14".
    model: []const u8,
    /// Id of an uploaded `.jsonl` file with purpose `fine-tune`.
    training_file: []const u8,
    /// Deprecated by OpenAI in favour of `method`.
    hyperparameters: ?Hyperparameters = null,
    integrations: ?[]const Integration = null,
    metadata: ?Metadata = null,
    method: ?Method = null,
    seed: ?i64 = null,
    /// Up to 64 characters added to the fine-tuned model name.
    suffix: ?[]const u8 = null,
    validation_file: ?[]const u8 = null,
};

pub const ListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    /// Only jobs whose metadata has all these pairs.
    metadata: ?Metadata = null,
};

pub const CursorParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
};

pub const FineTuning = struct {
    client: *Client,

    pub fn jobs(self: FineTuning) Jobs {
        return .{ .client = self.client };
    }
    pub fn checkpoints(self: FineTuning) Checkpoints {
        return .{ .client = self.client };
    }
    pub fn alpha(self: FineTuning) Alpha {
        return .{ .client = self.client };
    }
};

pub const Jobs = struct {
    client: *Client,

    /// Starts a job that creates a new model from a dataset.
    pub fn create(self: Jobs, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FineTuningJob) {
        return self.client.post(FineTuningJob, "/fine_tuning/jobs", params, opts);
    }

    pub fn retrieve(self: Jobs, job_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FineTuningJob) {
        return self.jobRequest(.GET, "/fine_tuning/jobs/{s}", job_id, opts);
    }

    /// Lists your organization's fine-tuning jobs, one page at a time.
    pub fn list(self: Jobs, params: ListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(paging.CursorPage(FineTuningJob)) {
        return paging.getList(self.client, FineTuningJob, "/fine_tuning/jobs", params, opts);
    }

    pub fn cancel(self: Jobs, job_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FineTuningJob) {
        return self.jobRequest(.POST, "/fine_tuning/jobs/{s}/cancel", job_id, opts);
    }

    pub fn pause(self: Jobs, job_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FineTuningJob) {
        return self.jobRequest(.POST, "/fine_tuning/jobs/{s}/pause", job_id, opts);
    }

    pub fn @"resume"(self: Jobs, job_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FineTuningJob) {
        return self.jobRequest(.POST, "/fine_tuning/jobs/{s}/resume", job_id, opts);
    }

    /// Lists status updates for a job.
    pub fn listEvents(self: Jobs, job_id: []const u8, params: CursorParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(paging.CursorPage(FineTuningJobEvent)) {
        const path = try paging.idPath(self.client.gpa, "/fine_tuning/jobs/{s}/events", .{job_id});
        defer self.client.gpa.free(path);
        return paging.getList(self.client, FineTuningJobEvent, path, params, opts);
    }

    /// `client.fineTuning().jobs().checkpoints()`.
    pub fn checkpoints(self: Jobs) JobCheckpoints {
        return .{ .client = self.client };
    }

    fn jobRequest(self: Jobs, method: std.http.Method, comptime fmt: []const u8, job_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FineTuningJob) {
        const path = try paging.idPath(self.client.gpa, fmt, .{job_id});
        defer self.client.gpa.free(path);
        return self.client.request(FineTuningJob, method, path, null, opts);
    }
};

pub const JobCheckpoints = struct {
    client: *Client,

    /// Lists checkpoints for a fine-tuning job.
    pub fn list(self: JobCheckpoints, job_id: []const u8, params: CursorParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(paging.CursorPage(FineTuningJobCheckpoint)) {
        const path = try paging.idPath(self.client.gpa, "/fine_tuning/jobs/{s}/checkpoints", .{job_id});
        defer self.client.gpa.free(path);
        return paging.getList(self.client, FineTuningJobCheckpoint, path, params, opts);
    }
};

// Checkpoint permissions

pub const Permission = struct {
    id: []const u8,
    object: []const u8 = "checkpoint.permission",
    created_at: i64 = 0,
    project_id: []const u8,
};

pub const PermissionDeleted = struct {
    id: []const u8,
    object: []const u8 = "checkpoint.permission",
    deleted: bool,
};

pub const PermissionCreateParams = struct {
    project_ids: []const []const u8,
};

pub const PermissionOrder = enum { ascending, descending };

pub const PermissionListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?PermissionOrder = null,
    project_id: ?[]const u8 = null,
};

pub const Checkpoints = struct {
    client: *Client,

    pub fn permissions(self: Checkpoints) Permissions {
        return .{ .client = self.client };
    }
};

pub const Permissions = struct {
    client: *Client,

    /// Shares a fine-tuned model checkpoint with other projects. Needs an
    /// admin API key.
    pub fn create(self: Permissions, checkpoint: []const u8, params: PermissionCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(paging.Page(Permission)) {
        const path = try paging.idPath(self.client.gpa, "/fine_tuning/checkpoints/{s}/permissions", .{checkpoint});
        defer self.client.gpa.free(path);
        return self.client.post(paging.Page(Permission), path, params, adminAuth(opts));
    }

    /// Lists the permissions of a checkpoint. Needs an admin API key.
    pub fn list(self: Permissions, checkpoint: []const u8, params: PermissionListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(paging.CursorPage(Permission)) {
        const path = try paging.idPath(self.client.gpa, "/fine_tuning/checkpoints/{s}/permissions", .{checkpoint});
        defer self.client.gpa.free(path);
        return paging.getList(self.client, Permission, path, params, adminAuth(opts));
    }

    /// Deprecated in openai-node in favour of `list`. Same request.
    pub const retrieve = list;

    /// Removes a project's access to a checkpoint. Needs an admin API key.
    pub fn delete(self: Permissions, checkpoint: []const u8, permission_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(PermissionDeleted) {
        const path = try paging.idPath(self.client.gpa, "/fine_tuning/checkpoints/{s}/permissions/{s}", .{ checkpoint, permission_id });
        defer self.client.gpa.free(path);
        return self.client.request(PermissionDeleted, .DELETE, path, null, adminAuth(opts));
    }

    /// These endpoints authenticate with the admin key, like openai-node's
    /// `adminAPIKeyAuth`.
    fn adminAuth(opts: Client.RequestOptions) Client.RequestOptions {
        var o = opts;
        o.auth = .admin_api_key;
        return o;
    }
};

// Alpha

pub const Alpha = struct {
    client: *Client,

    pub fn graders(self: Alpha) Graders {
        return .{ .client = self.client };
    }
};

pub const Graders = struct {
    client: *Client,

    /// Runs a grader on one model sample.
    pub fn run(self: Graders, params: graders.RunParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(graders.RunResponse) {
        return self.client.post(graders.RunResponse, "/fine_tuning/alpha/graders/run", params, opts);
    }

    /// Checks that a grader is well formed.
    pub fn validate(self: Graders, params: graders.ValidateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(graders.ValidateResponse) {
        return self.client.post(graders.ValidateResponse, "/fine_tuning/alpha/graders/validate", params, opts);
    }
};

// Tests

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

const job_json =
    \\{"id":"ftjob-1","object":"fine_tuning.job","created_at":1,"model":"gpt-4o-mini","organization_id":"org",
    \\"status":"running","training_file":"file-t","validation_file":null,"fine_tuned_model":null,"finished_at":null,
    \\"error":null,"hyperparameters":{"batch_size":"auto","learning_rate_multiplier":1.8,"n_epochs":3},
    \\"result_files":[],"seed":42,"trained_tokens":null,"metadata":{"team":"ml"},
    \\"method":{"type":"supervised","supervised":{"hyperparameters":{"n_epochs":"auto"}}}}
;

test "fine-tuning job create, retrieve, cancel, pause, resume" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    for (0..5) |_| try mock.reply(.{ .body = job_json });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const jobs = client.fineTuning().jobs();

    const job = try jobs.create(.{
        .model = "gpt-4o-mini",
        .training_file = "file-t",
        .suffix = "demo",
        .method = .{ .supervised = .{ .hyperparameters = .{ .n_epochs = .auto, .learning_rate_multiplier = .{ .value = 0.5 } } } },
        .integrations = &.{.{ .wandb = .{ .project = "p", .tags = &.{"x"} } }},
    }, .{});
    defer job.deinit();
    try testing.expectEqualStrings("running", job.value.status);
    const hp = job.value.hyperparameters.?;
    try testing.expect(hp.batch_size.? == .auto);
    try testing.expectEqual(@as(f64, 1.8), hp.learning_rate_multiplier.?.value);
    try testing.expectEqual(@as(u32, 3), hp.n_epochs.?.value);
    try testing.expectEqualStrings("ml", job.value.metadata.?.map.get("team").?);
    try testing.expect(job.value.method.?.supervised.hyperparameters.?.n_epochs.? == .auto);
    try testing.expectEqualStrings(
        \\{"model":"gpt-4o-mini","training_file":"file-t","integrations":[{"type":"wandb","wandb":{"project":"p","tags":["x"]}}],"method":{"type":"supervised","supervised":{"hyperparameters":{"learning_rate_multiplier":0.5,"n_epochs":"auto"}}},"suffix":"demo"}
    , mock.requests.items[0].body.?);

    (try jobs.retrieve("ftjob-1", .{})).deinit();
    (try jobs.cancel("ftjob-1", .{})).deinit();
    (try jobs.pause("ftjob-1", .{})).deinit();
    (try jobs.@"resume"("ftjob-1", .{})).deinit();

    const base = "https://api.openai.com/v1/fine_tuning/jobs";
    try testing.expectEqualStrings(base, mock.requests.items[0].url);
    try testing.expectEqualStrings(base ++ "/ftjob-1", mock.requests.items[1].url);
    try testing.expectEqual(std.http.Method.GET, mock.requests.items[1].method);
    try testing.expectEqualStrings(base ++ "/ftjob-1/cancel", mock.requests.items[2].url);
    try testing.expectEqualStrings(base ++ "/ftjob-1/pause", mock.requests.items[3].url);
    try testing.expectEqualStrings(base ++ "/ftjob-1/resume", mock.requests.items[4].url);
    for (mock.requests.items[2..]) |r| try testing.expectEqual(std.http.Method.POST, r.method);
}

test "fine-tuning list jobs, events and checkpoints" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ job_json ++ "],\"has_more\":false}" });
    try mock.reply(.{ .body =
        \\{"object":"list","has_more":true,"data":[{"id":"ev-1","object":"fine_tuning.job.event","created_at":2,"level":"info","message":"Step 1/10","type":"metrics","data":{"step":1,"train_loss":0.5}}]}
    });
    try mock.reply(.{ .body =
        \\{"object":"list","has_more":false,"first_id":"cp-1","last_id":"cp-1","data":[{"id":"cp-1","object":"fine_tuning.job.checkpoint","created_at":3,"fine_tuned_model_checkpoint":"ft:gpt-4o-mini:org::abc:ckpt-step-10","fine_tuning_job_id":"ftjob-1","step_number":10,"metrics":{"step":10,"train_loss":0.25}}]}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const jobs = client.fineTuning().jobs();

    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const md = try paging.parseMetadataLeaky(arena.allocator(), "{\"team\":\"ml\"}");

    const page = try jobs.list(.{ .limit = 10, .metadata = md }, .{});
    defer page.deinit();
    try testing.expectEqual(@as(usize, 1), page.value.data.len);
    try testing.expectEqualStrings("https://api.openai.com/v1/fine_tuning/jobs?limit=10&metadata[team]=ml", mock.requests.items[0].url);

    const events = try jobs.listEvents("ftjob-1", .{ .after = "ev-0" }, .{});
    defer events.deinit();
    try testing.expectEqualStrings("Step 1/10", events.value.data[0].message);
    try testing.expect(events.value.has_more);
    try testing.expectEqualStrings("https://api.openai.com/v1/fine_tuning/jobs/ftjob-1/events?after=ev-0", mock.requests.items[1].url);

    const cps = try jobs.checkpoints().list("ftjob-1", .{}, .{});
    defer cps.deinit();
    try testing.expectEqual(@as(u64, 10), cps.value.data[0].step_number);
    try testing.expectEqual(@as(?f64, 0.25), cps.value.data[0].metrics.train_loss);
    try testing.expectEqualStrings("https://api.openai.com/v1/fine_tuning/jobs/ftjob-1/checkpoints", mock.requests.items[2].url);
}

test "fine-tuning checkpoint permissions" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"list","data":[{"id":"cp_perm_1","object":"checkpoint.permission","created_at":1,"project_id":"proj_1"}]}
    });
    try mock.reply(.{ .body =
        \\{"object":"list","has_more":false,"data":[{"id":"cp_perm_1","created_at":1,"project_id":"proj_1"}],"first_id":"cp_perm_1","last_id":"cp_perm_1"}
    });
    try mock.reply(.{ .body =
        \\{"id":"cp_perm_1","object":"checkpoint.permission","deleted":true}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .admin_api_key = "adm", .transport = mock.transport() });
    defer client.deinit();
    const perms = client.fineTuning().checkpoints().permissions();
    const ckpt = "ft:gpt-4o-mini:org::abc:ckpt-step-10";

    const created = try perms.create(ckpt, .{ .project_ids = &.{"proj_1"} }, .{});
    defer created.deinit();
    try testing.expectEqualStrings("proj_1", created.value.data[0].project_id);
    try testing.expectEqualStrings("https://api.openai.com/v1/fine_tuning/checkpoints/" ++ ckpt ++ "/permissions", mock.requests.items[0].url);
    try testing.expectEqualStrings(
        \\{"project_ids":["proj_1"]}
    , mock.requests.items[0].body.?);

    const listed = try perms.list(ckpt, .{ .order = .descending, .project_id = "proj_1" }, .{});
    defer listed.deinit();
    try testing.expectEqualStrings("https://api.openai.com/v1/fine_tuning/checkpoints/" ++ ckpt ++ "/permissions?order=descending&project_id=proj_1", mock.requests.items[1].url);

    const del = try perms.delete(ckpt, "cp_perm_1", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);
    try testing.expectEqual(std.http.Method.DELETE, mock.requests.items[2].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/fine_tuning/checkpoints/" ++ ckpt ++ "/permissions/cp_perm_1", mock.requests.items[2].url);
    // All permission calls use the admin key.
    for (mock.requests.items[0..3]) |r| try testing.expectEqualStrings("Bearer adm", r.header("Authorization").?);
}

test "fine-tuning alpha graders run and validate" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"reward":1.0,"metadata":{"name":"exact","type":"string_check","execution_time":0.01,"sampled_model_name":null,"token_usage":null,"scores":{},
        \\"errors":{"formula_parse_error":false,"invalid_variable_error":false,"model_grader_parse_error":false,"model_grader_refusal_error":false,"model_grader_server_error":false,"model_grader_server_error_details":null,"other_error":false,"python_grader_runtime_error":false,"python_grader_runtime_error_details":null,"python_grader_server_error":false,"python_grader_server_error_type":null,"sample_parse_error":false,"truncated_observation_error":false,"unresponsive_reward_error":false}},
        \\"sub_rewards":{},"model_grader_token_usage_per_model":{}}
    });
    try mock.reply(.{ .body =
        \\{"grader":{"type":"string_check","name":"exact","input":"{{sample.output_text}}","reference":"{{item.answer}}","operation":"eq"}}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const grader: Grader = .{ .string_check = .{
        .name = "exact",
        .input = "{{sample.output_text}}",
        .reference = "{{item.answer}}",
        .operation = "eq",
    } };
    var item = try std.json.parseFromSlice(std.json.Value, testing.allocator, "{\"answer\":\"4\"}", .{});
    defer item.deinit();

    const res = try client.fineTuning().alpha().graders().run(.{ .grader = grader, .model_sample = "4", .item = item.value }, .{});
    defer res.deinit();
    try testing.expectEqual(@as(f64, 1.0), res.value.reward);
    try testing.expectEqualStrings("string_check", res.value.metadata.?.type);
    try testing.expect(!res.value.metadata.?.errors.?.other_error);
    try testing.expectEqualStrings(
        \\{"grader":{"type":"string_check","name":"exact","input":"{{sample.output_text}}","reference":"{{item.answer}}","operation":"eq"},"model_sample":"4","item":{"answer":"4"}}
    , mock.requests.items[0].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/fine_tuning/alpha/graders/run", mock.requests.items[0].url);

    const v = try client.fineTuning().alpha().graders().validate(.{ .grader = grader }, .{});
    defer v.deinit();
    switch (v.value.grader.?) {
        .string_check => |g| try testing.expectEqualStrings("{{item.answer}}", g.reference),
        else => return error.TestUnexpectedResult,
    }
    try testing.expectEqualStrings("https://api.openai.com/v1/fine_tuning/alpha/graders/validate", mock.requests.items[1].url);
}

test "reinforcement method serializes its grader" {
    const m: Method = .{ .reinforcement = .{
        .grader = .{ .python = .{ .name = "py", .source = "def grade(s, i): return 1" } },
        .hyperparameters = .{ .reasoning_effort = "low", .eval_interval = .{ .value = 5 } },
    } };
    const s = try Client.encodeJson(testing.allocator, m);
    defer testing.allocator.free(s);
    try testing.expectEqualStrings(
        \\{"type":"reinforcement","reinforcement":{"grader":{"type":"python","name":"py","source":"def grade(s, i): return 1"},"hyperparameters":{"eval_interval":5,"reasoning_effort":"low"}}}
    , s);
}

test "unknown integration and method types still parse" {
    const json =
        \\{"id":"ftjob-2","model":"m","status":"queued","training_file":"f",
        \\"integrations":[{"type":"wandb","wandb":{"project":"p"}},{"type":"other","other":{"x":1}}],
        \\"method":{"type":"future","future":{}}}
    ;
    const job = try std.json.parseFromSlice(FineTuningJob, testing.allocator, json, .{ .ignore_unknown_fields = true });
    defer job.deinit();
    try testing.expectEqualStrings("p", job.value.integrations.?[0].wandb.project);
    try testing.expect(job.value.integrations.?[1] == .raw);
    try testing.expect(job.value.method.? == .raw);
}

test "AutoOr rejects strings other than auto" {
    try testing.expectError(error.UnexpectedToken, std.json.parseFromSlice(AutoOr(u32), testing.allocator, "\"big\"", .{}));
    const p = try std.json.parseFromSlice(AutoOr(u32), testing.allocator, "7", .{});
    defer p.deinit();
    try testing.expectEqual(@as(u32, 7), p.value.value);
}
