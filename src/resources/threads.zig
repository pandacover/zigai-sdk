//! Threads, messages, runs and run steps (`client.beta.threads`), ported
//! from openai-node. Reach them through `zigai.beta.Beta`.
//!
//! ```zig
//! const t = (zigai.beta.Beta{ .client = &client }).threads();
//! const run = try t.createAndRunPoll(.{
//!     .assistant_id = "asst_123",
//!     .thread = .{ .messages = &.{.user("What is 2 + 2?")} },
//! }, .{}, .{});
//! defer run.deinit();
//! ```

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");
const common = @import("common.zig");
const sse = @import("../sse.zig");
const errors = @import("../errors.zig");
const transport = @import("../transport.zig");
const Tool = @import("beta.zig").Tool;

const Error = common.Error;
const RequestOptions = common.RequestOptions;
const Parsed = std.json.Parsed;

pub const CursorPage = common.CursorPage;
pub const ListParams = common.ListParams;
pub const Order = common.Order;
pub const Deleted = common.Deleted;

// Threads

pub const Thread = struct {
    id: []const u8,
    object: []const u8 = "thread",
    created_at: i64 = 0,
    metadata: ?std.json.Value = null,
    tool_resources: ?std.json.Value = null,
};

pub const CreateParams = struct {
    messages: ?[]const MessageCreateParams = null,
    metadata: ?std.json.Value = null,
    tool_resources: ?std.json.Value = null,
};

pub const UpdateParams = struct {
    metadata: ?std.json.Value = null,
    tool_resources: ?std.json.Value = null,
};

pub const CreateAndRunParams = struct {
    assistant_id: []const u8,
    /// The thread to create. Empty when null.
    thread: ?CreateParams = null,
    model: ?[]const u8 = null,
    instructions: ?[]const u8 = null,
    tools: ?[]const Tool = null,
    tool_resources: ?std.json.Value = null,
    metadata: ?std.json.Value = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    max_prompt_tokens: ?u32 = null,
    max_completion_tokens: ?u32 = null,
    truncation_strategy: ?TruncationStrategy = null,
    /// "none", "auto", "required" or `{"type":"function","function":{"name":...}}`.
    tool_choice: ?std.json.Value = null,
    parallel_tool_calls: ?bool = null,
    response_format: ?std.json.Value = null,
    /// Set by the stream methods; leave null.
    stream: ?bool = null,
};

pub const TruncationStrategy = struct {
    /// "auto" or "last_messages".
    type: []const u8,
    last_messages: ?u32 = null,
};

pub const PollOptions = struct {
    /// Fixed wait between checks. Defaults to the server hint or 5 seconds.
    interval_ms: ?u64 = null,
};

pub const Threads = struct {
    client: *Client,

    fn api(self: Threads) common.Api {
        return .{ .client = self.client, .beta = true };
    }

    pub fn messages(self: Threads) Messages {
        return .{ .client = self.client };
    }

    pub fn runs(self: Threads) Runs {
        return .{ .client = self.client };
    }

    pub fn create(self: Threads, params: CreateParams, opts: RequestOptions) Error!Parsed(Thread) {
        return self.api().post(Thread, "/threads", params, opts);
    }

    pub fn retrieve(self: Threads, thread_id: []const u8, opts: RequestOptions) Error!Parsed(Thread) {
        const p = try common.path(self.client.gpa, "/threads/{s}", .{thread_id});
        defer self.client.gpa.free(p);
        return self.api().get(Thread, p, null, opts);
    }

    pub fn update(self: Threads, thread_id: []const u8, params: UpdateParams, opts: RequestOptions) Error!Parsed(Thread) {
        const p = try common.path(self.client.gpa, "/threads/{s}", .{thread_id});
        defer self.client.gpa.free(p);
        return self.api().post(Thread, p, params, opts);
    }

    pub fn delete(self: Threads, thread_id: []const u8, opts: RequestOptions) Error!Parsed(Deleted) {
        const p = try common.path(self.client.gpa, "/threads/{s}", .{thread_id});
        defer self.client.gpa.free(p);
        return self.api().delete(Deleted, p, opts);
    }

    /// Creates a thread and starts a run on it.
    pub fn createAndRun(self: Threads, params: CreateAndRunParams, opts: RequestOptions) Error!Parsed(Run) {
        var p = params;
        p.stream = null;
        return self.api().post(Run, "/threads/runs", p, opts);
    }

    /// Creates a thread, starts a run and waits for it to stop.
    pub fn createAndRunPoll(self: Threads, params: CreateAndRunParams, poll_opts: PollOptions, opts: RequestOptions) Error!Parsed(Run) {
        const run = try self.createAndRun(params, opts);
        defer run.deinit();
        return self.runs().poll(run.value.thread_id, run.value.id, poll_opts, opts);
    }

    /// Creates a thread and streams the run's events.
    pub fn createAndRunStream(self: Threads, params: CreateAndRunParams, opts: RequestOptions) Error!AssistantStream {
        var p = params;
        p.stream = true;
        return openStream(self.client, "/threads/runs", p, opts);
    }
};

// Messages

pub const Role = enum { user, assistant };

/// One part of a message's content.
pub const ContentPartParam = union(enum) {
    text: []const u8,
    image_file: struct { file_id: []const u8, detail: ?[]const u8 = null },
    image_url: struct { url: []const u8, detail: ?[]const u8 = null },

    pub fn jsonStringify(self: ContentPartParam, jw: anytype) !void {
        try jw.beginObject();
        try jw.objectField("type");
        try jw.write(@tagName(self));
        switch (self) {
            inline else => |v, tag| {
                try jw.objectField(@tagName(tag));
                try jw.write(v);
            },
        }
        try jw.endObject();
    }
};

pub const MessageContentParam = union(enum) {
    text: []const u8,
    parts: []const ContentPartParam,

    pub fn jsonStringify(self: MessageContentParam, jw: anytype) !void {
        switch (self) {
            inline else => |v| try jw.write(v),
        }
    }
};

pub const Attachment = struct {
    file_id: []const u8,
    /// e.g. `&.{ .{ .type = "file_search" } }`.
    tools: ?[]const struct { type: []const u8 } = null,
};

pub const MessageCreateParams = struct {
    role: Role,
    content: MessageContentParam,
    attachments: ?[]const Attachment = null,
    metadata: ?std.json.Value = null,

    pub fn user(text: []const u8) MessageCreateParams {
        return .{ .role = .user, .content = .{ .text = text } };
    }
    pub fn assistant(text: []const u8) MessageCreateParams {
        return .{ .role = .assistant, .content = .{ .text = text } };
    }
};

pub const Text = struct {
    value: []const u8 = "",
    annotations: ?std.json.Value = null,
};

/// One block of message content. Check `type`: "text", "image_file",
/// "image_url" or "refusal".
pub const MessageContent = struct {
    type: []const u8,
    text: ?Text = null,
    image_file: ?std.json.Value = null,
    image_url: ?std.json.Value = null,
    refusal: ?[]const u8 = null,
};

pub const Message = struct {
    id: []const u8,
    object: []const u8 = "thread.message",
    created_at: i64 = 0,
    thread_id: []const u8 = "",
    /// "user" or "assistant".
    role: []const u8 = "",
    content: []const MessageContent = &.{},
    assistant_id: ?[]const u8 = null,
    run_id: ?[]const u8 = null,
    attachments: ?std.json.Value = null,
    /// "in_progress", "incomplete" or "completed".
    status: ?[]const u8 = null,
    completed_at: ?i64 = null,
    incomplete_at: ?i64 = null,
    incomplete_details: ?std.json.Value = null,
    metadata: ?std.json.Value = null,

    /// Joins the text of all text blocks. Caller owns the result.
    pub fn textAlloc(self: Message, gpa: Allocator) Allocator.Error![]u8 {
        var out: std.ArrayList(u8) = .empty;
        errdefer out.deinit(gpa);
        for (self.content) |c| {
            if (c.text) |t| try out.appendSlice(gpa, t.value);
        }
        return out.toOwnedSlice(gpa);
    }
};

pub const MessageListParams = struct {
    after: ?[]const u8 = null,
    before: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
    /// Only messages created by this run.
    run_id: ?[]const u8 = null,
};

pub const Messages = struct {
    client: *Client,

    fn api(self: Messages) common.Api {
        return .{ .client = self.client, .beta = true };
    }

    pub fn create(self: Messages, thread_id: []const u8, params: MessageCreateParams, opts: RequestOptions) Error!Parsed(Message) {
        const p = try common.path(self.client.gpa, "/threads/{s}/messages", .{thread_id});
        defer self.client.gpa.free(p);
        return self.api().post(Message, p, params, opts);
    }

    pub fn retrieve(self: Messages, thread_id: []const u8, message_id: []const u8, opts: RequestOptions) Error!Parsed(Message) {
        const p = try common.path(self.client.gpa, "/threads/{s}/messages/{s}", .{ thread_id, message_id });
        defer self.client.gpa.free(p);
        return self.api().get(Message, p, null, opts);
    }

    /// Replaces the message's metadata.
    pub fn update(self: Messages, thread_id: []const u8, message_id: []const u8, metadata: std.json.Value, opts: RequestOptions) Error!Parsed(Message) {
        const p = try common.path(self.client.gpa, "/threads/{s}/messages/{s}", .{ thread_id, message_id });
        defer self.client.gpa.free(p);
        return self.api().post(Message, p, .{ .metadata = metadata }, opts);
    }

    pub fn list(self: Messages, thread_id: []const u8, params: MessageListParams, opts: RequestOptions) Error!Parsed(CursorPage(Message)) {
        const p = try common.path(self.client.gpa, "/threads/{s}/messages", .{thread_id});
        defer self.client.gpa.free(p);
        return self.api().get(CursorPage(Message), p, params, opts);
    }

    pub fn delete(self: Messages, thread_id: []const u8, message_id: []const u8, opts: RequestOptions) Error!Parsed(Deleted) {
        const p = try common.path(self.client.gpa, "/threads/{s}/messages/{s}", .{ thread_id, message_id });
        defer self.client.gpa.free(p);
        return self.api().delete(Deleted, p, opts);
    }
};

// Runs

pub const RequiredToolCall = struct {
    id: []const u8,
    type: []const u8 = "function",
    function: struct { name: []const u8, arguments: []const u8 = "" },
};

pub const RequiredAction = struct {
    type: []const u8 = "submit_tool_outputs",
    submit_tool_outputs: struct { tool_calls: []const RequiredToolCall = &.{} } = .{},
};

pub const Usage = struct {
    prompt_tokens: u64 = 0,
    completion_tokens: u64 = 0,
    total_tokens: u64 = 0,
};

pub const LastError = struct {
    code: []const u8 = "",
    message: []const u8 = "",
};

pub const Run = struct {
    id: []const u8,
    object: []const u8 = "thread.run",
    created_at: i64 = 0,
    thread_id: []const u8 = "",
    assistant_id: []const u8 = "",
    /// "queued", "in_progress", "requires_action", "cancelling",
    /// "cancelled", "failed", "completed", "incomplete" or "expired".
    status: []const u8 = "",
    /// Set when `status` is "requires_action": the tool calls to answer
    /// with `submitToolOutputs`.
    required_action: ?RequiredAction = null,
    last_error: ?LastError = null,
    expires_at: ?i64 = null,
    started_at: ?i64 = null,
    cancelled_at: ?i64 = null,
    failed_at: ?i64 = null,
    completed_at: ?i64 = null,
    incomplete_details: ?std.json.Value = null,
    model: []const u8 = "",
    instructions: []const u8 = "",
    tools: []const Tool = &.{},
    metadata: ?std.json.Value = null,
    usage: ?Usage = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    max_prompt_tokens: ?u32 = null,
    max_completion_tokens: ?u32 = null,
    truncation_strategy: ?std.json.Value = null,
    response_format: ?std.json.Value = null,
    tool_choice: ?std.json.Value = null,
    parallel_tool_calls: bool = true,
};

pub const RunCreateParams = struct {
    assistant_id: []const u8,
    /// Sent as a query parameter, e.g.
    /// "step_details.tool_calls[*].file_search.results[*].content".
    include: ?[]const []const u8 = null,
    model: ?[]const u8 = null,
    instructions: ?[]const u8 = null,
    additional_instructions: ?[]const u8 = null,
    additional_messages: ?[]const MessageCreateParams = null,
    tools: ?[]const Tool = null,
    metadata: ?std.json.Value = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
    max_prompt_tokens: ?u32 = null,
    max_completion_tokens: ?u32 = null,
    truncation_strategy: ?TruncationStrategy = null,
    tool_choice: ?std.json.Value = null,
    parallel_tool_calls: ?bool = null,
    reasoning_effort: ?[]const u8 = null,
    response_format: ?std.json.Value = null,
    /// Set by the stream methods; leave null.
    stream: ?bool = null,

    pub fn jsonStringify(self: RunCreateParams, jw: anytype) !void {
        try common.writeObjectExcept(self, jw, &.{"include"});
    }
};

pub const ToolOutput = struct {
    tool_call_id: []const u8,
    output: []const u8,
};

const SubmitBody = struct {
    tool_outputs: []const ToolOutput,
    stream: ?bool = null,
};

const run_intermediate: []const []const u8 = &.{ "queued", "in_progress", "cancelling" };
const run_terminal: []const []const u8 = &.{ "requires_action", "cancelled", "completed", "failed", "expired", "incomplete" };

pub const Runs = struct {
    client: *Client,

    fn api(self: Runs) common.Api {
        return .{ .client = self.client, .beta = true };
    }

    pub fn steps(self: Runs) Steps {
        return .{ .client = self.client };
    }

    fn createPath(self: Runs, thread_id: []const u8, include: ?[]const []const u8) Error![]u8 {
        const base = try common.path(self.client.gpa, "/threads/{s}/runs", .{thread_id});
        defer self.client.gpa.free(base);
        return common.withQuery(self.client.gpa, base, .{ .include = include });
    }

    /// Starts a run on a thread.
    pub fn create(self: Runs, thread_id: []const u8, params: RunCreateParams, opts: RequestOptions) Error!Parsed(Run) {
        const p = try self.createPath(thread_id, params.include);
        defer self.client.gpa.free(p);
        var body = params;
        body.stream = null;
        return self.api().post(Run, p, body, opts);
    }

    /// Starts a run and waits for it to stop.
    pub fn createAndPoll(self: Runs, thread_id: []const u8, params: RunCreateParams, poll_opts: PollOptions, opts: RequestOptions) Error!Parsed(Run) {
        const run = try self.create(thread_id, params, opts);
        defer run.deinit();
        return self.poll(thread_id, run.value.id, poll_opts, opts);
    }

    /// Starts a run and streams its events, like openai-node's
    /// `runs.stream` / `runs.createAndStream`.
    pub fn createStream(self: Runs, thread_id: []const u8, params: RunCreateParams, opts: RequestOptions) Error!AssistantStream {
        const p = try self.createPath(thread_id, params.include);
        defer self.client.gpa.free(p);
        var body = params;
        body.stream = true;
        return openStream(self.client, p, body, opts);
    }

    pub fn retrieve(self: Runs, thread_id: []const u8, run_id: []const u8, opts: RequestOptions) Error!Parsed(Run) {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs/{s}", .{ thread_id, run_id });
        defer self.client.gpa.free(p);
        return self.api().get(Run, p, null, opts);
    }

    /// Replaces the run's metadata.
    pub fn update(self: Runs, thread_id: []const u8, run_id: []const u8, metadata: std.json.Value, opts: RequestOptions) Error!Parsed(Run) {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs/{s}", .{ thread_id, run_id });
        defer self.client.gpa.free(p);
        return self.api().post(Run, p, .{ .metadata = metadata }, opts);
    }

    pub fn list(self: Runs, thread_id: []const u8, params: ListParams, opts: RequestOptions) Error!Parsed(CursorPage(Run)) {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs", .{thread_id});
        defer self.client.gpa.free(p);
        return self.api().get(CursorPage(Run), p, params, opts);
    }

    pub fn cancel(self: Runs, thread_id: []const u8, run_id: []const u8, opts: RequestOptions) Error!Parsed(Run) {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs/{s}/cancel", .{ thread_id, run_id });
        defer self.client.gpa.free(p);
        return self.api().post(Run, p, null, opts);
    }

    /// Waits until the run leaves "queued", "in_progress" and "cancelling".
    /// Returns on "requires_action" too, so tool calls can be answered.
    pub fn poll(self: Runs, thread_id: []const u8, run_id: []const u8, poll_opts: PollOptions, opts: RequestOptions) Error!Parsed(Run) {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs/{s}", .{ thread_id, run_id });
        defer self.client.gpa.free(p);
        return self.api().poll(Run, p, run_intermediate, run_terminal, poll_opts.interval_ms, opts);
    }

    /// Answers a run in "requires_action" with tool results.
    pub fn submitToolOutputs(self: Runs, thread_id: []const u8, run_id: []const u8, tool_outputs: []const ToolOutput, opts: RequestOptions) Error!Parsed(Run) {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs/{s}/submit_tool_outputs", .{ thread_id, run_id });
        defer self.client.gpa.free(p);
        return self.api().post(Run, p, SubmitBody{ .tool_outputs = tool_outputs }, opts);
    }

    /// Submits tool outputs and waits for the run to stop again.
    pub fn submitToolOutputsAndPoll(self: Runs, thread_id: []const u8, run_id: []const u8, tool_outputs: []const ToolOutput, poll_opts: PollOptions, opts: RequestOptions) Error!Parsed(Run) {
        const run = try self.submitToolOutputs(thread_id, run_id, tool_outputs, opts);
        run.deinit();
        return self.poll(thread_id, run_id, poll_opts, opts);
    }

    /// Submits tool outputs and streams the rest of the run.
    pub fn submitToolOutputsStream(self: Runs, thread_id: []const u8, run_id: []const u8, tool_outputs: []const ToolOutput, opts: RequestOptions) Error!AssistantStream {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs/{s}/submit_tool_outputs", .{ thread_id, run_id });
        defer self.client.gpa.free(p);
        return openStream(self.client, p, SubmitBody{ .tool_outputs = tool_outputs, .stream = true }, opts);
    }
};

// Run steps

pub const RunStep = struct {
    id: []const u8,
    object: []const u8 = "thread.run.step",
    created_at: i64 = 0,
    run_id: []const u8 = "",
    assistant_id: []const u8 = "",
    thread_id: []const u8 = "",
    /// "message_creation" or "tool_calls".
    type: []const u8 = "",
    /// "in_progress", "cancelled", "failed", "completed" or "expired".
    status: []const u8 = "",
    /// `{"type":"message_creation","message_creation":{"message_id":...}}`
    /// or `{"type":"tool_calls","tool_calls":[...]}`.
    step_details: ?std.json.Value = null,
    last_error: ?LastError = null,
    expired_at: ?i64 = null,
    cancelled_at: ?i64 = null,
    failed_at: ?i64 = null,
    completed_at: ?i64 = null,
    metadata: ?std.json.Value = null,
    usage: ?Usage = null,
};

pub const StepListParams = struct {
    after: ?[]const u8 = null,
    before: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
    include: ?[]const []const u8 = null,
};

pub const Steps = struct {
    client: *Client,

    fn api(self: Steps) common.Api {
        return .{ .client = self.client, .beta = true };
    }

    pub fn retrieve(
        self: Steps,
        thread_id: []const u8,
        run_id: []const u8,
        step_id: []const u8,
        params: struct { include: ?[]const []const u8 = null },
        opts: RequestOptions,
    ) Error!Parsed(RunStep) {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs/{s}/steps/{s}", .{ thread_id, run_id, step_id });
        defer self.client.gpa.free(p);
        return self.api().get(RunStep, p, params, opts);
    }

    pub fn list(self: Steps, thread_id: []const u8, run_id: []const u8, params: StepListParams, opts: RequestOptions) Error!Parsed(CursorPage(RunStep)) {
        const p = try common.path(self.client.gpa, "/threads/{s}/runs/{s}/steps", .{ thread_id, run_id });
        defer self.client.gpa.free(p);
        return self.api().get(CursorPage(RunStep), p, params, opts);
    }
};

// Streaming

pub const TextDelta = struct {
    value: ?[]const u8 = null,
    annotations: ?std.json.Value = null,
};

pub const MessageContentDelta = struct {
    index: u32 = 0,
    /// "text", "image_file", "image_url" or "refusal".
    type: []const u8,
    text: ?TextDelta = null,
    image_file: ?std.json.Value = null,
    image_url: ?std.json.Value = null,
    refusal: ?[]const u8 = null,
};

pub const MessageDeltaEvent = struct {
    id: []const u8,
    object: []const u8 = "thread.message.delta",
    delta: struct {
        role: ?[]const u8 = null,
        content: []const MessageContentDelta = &.{},
    } = .{},
};

pub const RunStepDeltaEvent = struct {
    id: []const u8,
    object: []const u8 = "thread.run.step.delta",
    delta: struct { step_details: ?std.json.Value = null } = .{},
};

/// A streamed assistant event, like openai-node's `AssistantStreamEvent`.
pub const StreamEvent = struct {
    /// e.g. "thread.run.created", "thread.message.delta",
    /// "thread.run.requires_action", "thread.run.completed".
    event: []const u8,
    data: Data,

    pub const Data = union(enum) {
        thread: Thread,
        run: Run,
        run_step: RunStep,
        run_step_delta: RunStepDeltaEvent,
        message: Message,
        message_delta: MessageDeltaEvent,
        /// Any event this SDK does not know yet.
        other: std.json.Value,
    };

    /// The text of the first text part of a "thread.message.delta" event,
    /// if any. Deltas usually carry one part; use `appendText` to get all.
    pub fn textDelta(self: StreamEvent) ?[]const u8 {
        if (self.data != .message_delta) return null;
        for (self.data.message_delta.delta.content) |c| {
            if (c.text) |t| if (t.value) |v| return v;
        }
        return null;
    }

    /// Appends the text of every text part of a "thread.message.delta"
    /// event to `out`. Calling this for each event rebuilds the message
    /// text, like the snapshots openai-node's `AssistantStream` keeps.
    pub fn appendText(self: StreamEvent, gpa: Allocator, out: *std.ArrayList(u8)) Allocator.Error!void {
        if (self.data != .message_delta) return;
        for (self.data.message_delta.delta.content) |c| {
            if (c.text) |t| if (t.value) |v| try out.appendSlice(gpa, v);
        }
    }
};

fn openStream(client: *Client, p: []const u8, body_params: anytype, opts: RequestOptions) Error!AssistantStream {
    const api: common.Api = .{ .client = client, .beta = true };
    const body = try Client.encodeJson(client.gpa, body_params);
    defer client.gpa.free(body);
    const o = try api.options(opts, &.{.{ .name = "Accept", .value = "text/event-stream" }});
    defer api.freeOpts(opts, o);
    const res = try client.send(.POST, p, body, o);
    return .init(client.gpa, res, opts.error_info);
}

/// A stream of assistant events. Each `next` result must be `deinit`ed.
/// Ends after the `done` event. An `error` event returns
/// `error.StreamError` and fills `error_info` when given.
pub const AssistantStream = struct {
    gpa: Allocator,
    response: *transport.Response,
    reader: sse.EventReader,
    done: bool = false,
    error_info: ?*errors.ErrorInfo = null,

    pub fn init(gpa: Allocator, response: *transport.Response, error_info: ?*errors.ErrorInfo) AssistantStream {
        return .{ .gpa = gpa, .response = response, .reader = .init(gpa, response.body), .error_info = error_info };
    }

    pub fn deinit(self: *AssistantStream) void {
        self.reader.deinit();
        self.response.close();
    }

    pub fn next(self: *AssistantStream) !?Parsed(StreamEvent) {
        while (!self.done) {
            const ev = (try self.reader.next()) orelse {
                self.done = true;
                return null;
            };
            const name = ev.event orelse "";
            if (std.mem.eql(u8, name, "done") or std.mem.eql(u8, ev.data, "[DONE]")) {
                self.done = true;
                return null;
            }
            const is_error_event = std.mem.eql(u8, name, "error");
            if (is_error_event or try hasErrorField(self.gpa, ev.data)) {
                self.done = true;
                if (self.error_info) |info| {
                    const wrapped = if (is_error_event)
                        try std.fmt.allocPrint(self.gpa, "{{\"error\":{s}}}", .{ev.data})
                    else
                        try self.gpa.dupe(u8, ev.data);
                    defer self.gpa.free(wrapped);
                    try info.set(self.gpa, null, wrapped, self.response.header("x-request-id"));
                }
                return error.StreamError;
            }
            return try parseEvent(self.gpa, name, ev.data);
        }
        return null;
    }
};

/// True when the payload has a non-null top-level `error` field. Scans the
/// tokens without building a tree.
fn hasErrorField(gpa: Allocator, data: []const u8) !bool {
    var scanner: std.json.Scanner = .initCompleteInput(gpa, data);
    defer scanner.deinit();
    if ((scanner.next() catch return false) != .object_begin) return false;
    while (true) {
        const tok = scanner.nextAlloc(gpa, .alloc_if_needed) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            else => return false,
        };
        switch (tok) {
            .object_end => return false,
            .string, .allocated_string => |key| {
                const is_error = std.mem.eql(u8, key, "error");
                if (tok == .allocated_string) gpa.free(key);
                if (is_error) {
                    return (scanner.peekNextTokenType() catch return false) != .null;
                }
                scanner.skipValue() catch return false;
            },
            else => return false,
        }
    }
}

fn parseEvent(gpa: Allocator, name: []const u8, data: []const u8) !Parsed(StreamEvent) {
    const arena = try gpa.create(std.heap.ArenaAllocator);
    arena.* = .init(gpa);
    errdefer {
        arena.deinit();
        gpa.destroy(arena);
    }
    const a = arena.allocator();
    // The event name picks the type, so known events are parsed once,
    // straight into their struct.
    const parsed: StreamEvent.Data = if (std.mem.eql(u8, name, "thread.created"))
        .{ .thread = try parseAs(Thread, a, data) }
    else if (std.mem.eql(u8, name, "thread.run.step.delta"))
        .{ .run_step_delta = try parseAs(RunStepDeltaEvent, a, data) }
    else if (std.mem.startsWith(u8, name, "thread.run.step."))
        .{ .run_step = try parseAs(RunStep, a, data) }
    else if (std.mem.startsWith(u8, name, "thread.run."))
        .{ .run = try parseAs(Run, a, data) }
    else if (std.mem.eql(u8, name, "thread.message.delta"))
        .{ .message_delta = try parseAs(MessageDeltaEvent, a, data) }
    else if (std.mem.startsWith(u8, name, "thread.message."))
        .{ .message = try parseAs(Message, a, data) }
    else
        .{ .other = try parseAs(std.json.Value, a, data) };
    return .{ .arena = arena, .value = .{ .event = try a.dupe(u8, name), .data = parsed } };
}

fn parseAs(comptime T: type, a: Allocator, data: []const u8) !T {
    return std.json.parseFromSliceLeaky(T, a, data, .{
        .ignore_unknown_fields = true,
        .allocate = .alloc_always,
    }) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        else => error.InvalidResponse,
    };
}

// Tests

const testing = std.testing;
const MockTransport = transport.MockTransport;

fn testClient(mock: *MockTransport) !Client {
    return Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
}

test "threads create, retrieve, update, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const t = "{\"id\":\"thread_1\",\"object\":\"thread\",\"created_at\":1,\"metadata\":{},\"tool_resources\":null}";
    try mock.reply(.{ .body = t });
    try mock.reply(.{ .body = t });
    try mock.reply(.{ .body = t });
    try mock.reply(.{ .body = "{\"id\":\"thread_1\",\"object\":\"thread.deleted\",\"deleted\":true}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const threads: Threads = .{ .client = &client };

    const created = try threads.create(.{ .messages = &.{
        .user("Hi"),
        .{ .role = .user, .content = .{ .parts = &.{
            .{ .text = "Look:" },
            .{ .image_url = .{ .url = "https://x/y.png", .detail = "low" } },
        } }, .attachments = &.{.{ .file_id = "file_1", .tools = &.{.{ .type = "file_search" }} }} },
    } }, .{});
    defer created.deinit();
    try testing.expectEqualStrings("thread_1", created.value.id);
    try testing.expectEqualStrings(
        \\{"messages":[{"role":"user","content":"Hi"},{"role":"user","content":[{"type":"text","text":"Look:"},{"type":"image_url","image_url":{"url":"https://x/y.png","detail":"low"}}],"attachments":[{"file_id":"file_1","tools":[{"type":"file_search"}]}]}]}
    , mock.requests.items[0].body.?);

    (try threads.retrieve("thread_1", .{})).deinit();
    (try threads.update("thread_1", .{ .tool_resources = .null }, .{})).deinit();
    const del = try threads.delete("thread_1", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1", r[1].url);
    try testing.expectEqualStrings("{\"tool_resources\":null}", r[2].body.?);
    try testing.expectEqual(std.http.Method.DELETE, r[3].method);
    for (r) |req| try testing.expectEqualStrings("assistants=v2", req.header("OpenAI-Beta").?);
}

test "messages create, list, retrieve, update, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const m =
        \\{"id":"msg_1","object":"thread.message","created_at":1,"thread_id":"thread_1","role":"assistant","status":"completed",
        \\ "content":[{"type":"text","text":{"value":"Hello ","annotations":[]}},{"type":"text","text":{"value":"there","annotations":[]}}],
        \\ "assistant_id":"asst_1","run_id":"run_1","attachments":[],"metadata":{}}
    ;
    try mock.reply(.{ .body = m });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ m ++ "],\"first_id\":\"msg_1\",\"last_id\":\"msg_1\",\"has_more\":false}" });
    try mock.reply(.{ .body = m });
    try mock.reply(.{ .body = m });
    try mock.reply(.{ .body = "{\"id\":\"msg_1\",\"object\":\"thread.message.deleted\",\"deleted\":true}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const messages = (Threads{ .client = &client }).messages();

    const created = try messages.create("thread_1", .user("Hi"), .{});
    defer created.deinit();
    const text = try created.value.textAlloc(testing.allocator);
    defer testing.allocator.free(text);
    try testing.expectEqualStrings("Hello there", text);

    const page = try messages.list("thread_1", .{ .run_id = "run_1", .order = .asc }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("assistant", page.value.data[0].role);
    (try messages.retrieve("thread_1", "msg_1", .{})).deinit();
    (try messages.update("thread_1", "msg_1", .{ .object = .empty }, .{})).deinit();
    (try messages.delete("thread_1", "msg_1", .{})).deinit();

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/messages", r[0].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/messages?order=asc&run_id=run_1", r[1].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/messages/msg_1", r[2].url);
    try testing.expectEqualStrings("{\"metadata\":{}}", r[3].body.?);
    try testing.expectEqual(std.http.Method.DELETE, r[4].method);
}

const run_json =
    \\{"id":"run_1","object":"thread.run","created_at":1,"thread_id":"thread_1","assistant_id":"asst_1","status":"queued",
    \\ "model":"gpt-4o","instructions":"","tools":[],"metadata":{},"parallel_tool_calls":true}
;

test "runs create sends include as query and polls to requires_action" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = run_json });
    try mock.reply(.{ .body = "{\"id\":\"run_1\",\"thread_id\":\"thread_1\",\"status\":\"in_progress\"}" });
    try mock.reply(.{ .body =
        \\{"id":"run_1","thread_id":"thread_1","status":"requires_action","required_action":{"type":"submit_tool_outputs",
        \\ "submit_tool_outputs":{"tool_calls":[{"id":"call_1","type":"function","function":{"name":"add","arguments":"{\"a\":1,\"b\":2}"}}]}}}
    });
    try mock.reply(.{ .body = "{\"id\":\"run_1\",\"thread_id\":\"thread_1\",\"status\":\"queued\"}" });
    try mock.reply(.{ .body = "{\"id\":\"run_1\",\"thread_id\":\"thread_1\",\"status\":\"completed\",\"usage\":{\"prompt_tokens\":3,\"completion_tokens\":2,\"total_tokens\":5}}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const runs = (Threads{ .client = &client }).runs();

    const run = try runs.createAndPoll("thread_1", .{
        .assistant_id = "asst_1",
        .include = &.{"step_details.tool_calls[*].file_search.results[*].content"},
        .additional_messages = &.{.user("Add 1 and 2")},
        .truncation_strategy = .{ .type = "last_messages", .last_messages = 4 },
    }, .{ .interval_ms = 0 }, .{});
    defer run.deinit();
    try testing.expectEqualStrings("requires_action", run.value.status);
    const call = run.value.required_action.?.submit_tool_outputs.tool_calls[0];
    try testing.expectEqualStrings("add", call.function.name);

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/runs?include%5B%5D=step_details.tool_calls%5B%2A%5D.file_search.results%5B%2A%5D.content", r[0].url);
    try testing.expectEqualStrings(
        \\{"assistant_id":"asst_1","additional_messages":[{"role":"user","content":"Add 1 and 2"}],"truncation_strategy":{"type":"last_messages","last_messages":4}}
    , r[0].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/runs/run_1", r[1].url);

    const done = try runs.submitToolOutputsAndPoll("thread_1", "run_1", &.{.{ .tool_call_id = call.id, .output = "3" }}, .{ .interval_ms = 0 }, .{});
    defer done.deinit();
    try testing.expectEqualStrings("completed", done.value.status);
    try testing.expectEqual(@as(u64, 5), done.value.usage.?.total_tokens);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/runs/run_1/submit_tool_outputs", mock.requests.items[3].url);
    try testing.expectEqualStrings("{\"tool_outputs\":[{\"tool_call_id\":\"call_1\",\"output\":\"3\"}]}", mock.requests.items[3].body.?);
}

test "runs retrieve, update, list, cancel and steps" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = run_json });
    try mock.reply(.{ .body = run_json });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ run_json ++ "],\"has_more\":true,\"last_id\":\"run_1\"}" });
    try mock.reply(.{ .body = "{\"id\":\"run_1\",\"status\":\"cancelling\"}" });
    const step =
        \\{"id":"step_1","object":"thread.run.step","run_id":"run_1","thread_id":"thread_1","type":"message_creation","status":"completed",
        \\ "step_details":{"type":"message_creation","message_creation":{"message_id":"msg_1"}}}
    ;
    try mock.reply(.{ .body = step });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ step ++ "],\"has_more\":false}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const runs = (Threads{ .client = &client }).runs();

    (try runs.retrieve("thread_1", "run_1", .{})).deinit();
    (try runs.update("thread_1", "run_1", .{ .object = .empty }, .{})).deinit();
    const page = try runs.list("thread_1", .{ .limit = 1 }, .{});
    defer page.deinit();
    try testing.expect(page.value.has_more);
    const cancelled = try runs.cancel("thread_1", "run_1", .{});
    defer cancelled.deinit();
    try testing.expectEqualStrings("cancelling", cancelled.value.status);

    const s = try runs.steps().retrieve("thread_1", "run_1", "step_1", .{}, .{});
    defer s.deinit();
    try testing.expectEqualStrings("msg_1", s.value.step_details.?.object.get("message_creation").?.object.get("message_id").?.string);
    (try runs.steps().list("thread_1", "run_1", .{ .order = .desc }, .{})).deinit();

    const r = mock.requests.items;
    try testing.expectEqual(std.http.Method.POST, r[1].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/runs?limit=1", r[2].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/runs/run_1/cancel", r[3].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/runs/run_1/steps/step_1", r[4].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/thread_1/runs/run_1/steps?order=desc", r[5].url);
}

test "createAndRunPoll creates a thread and waits" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = run_json });
    try mock.reply(.{ .body = "{\"id\":\"run_1\",\"thread_id\":\"thread_1\",\"status\":\"completed\"}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const threads: Threads = .{ .client = &client };

    const run = try threads.createAndRunPoll(.{
        .assistant_id = "asst_1",
        .thread = .{ .messages = &.{.user("2+2?")} },
        .tool_choice = .{ .string = "auto" },
    }, .{ .interval_ms = 0 }, .{});
    defer run.deinit();
    try testing.expectEqualStrings("completed", run.value.status);
    try testing.expectEqualStrings("https://api.openai.com/v1/threads/runs", mock.requests.items[0].url);
    try testing.expectEqualStrings(
        \\{"assistant_id":"asst_1","thread":{"messages":[{"role":"user","content":"2+2?"}]},"tool_choice":"auto"}
    , mock.requests.items[0].body.?);
}

test "run stream yields typed assistant events" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\event: thread.run.created
        \\data: {"id":"run_1","object":"thread.run","thread_id":"thread_1","status":"queued"}
        \\
        \\event: thread.run.step.created
        \\data: {"id":"step_1","object":"thread.run.step","status":"in_progress","type":"message_creation"}
        \\
        \\event: thread.message.created
        \\data: {"id":"msg_1","object":"thread.message","role":"assistant","content":[],"status":"in_progress"}
        \\
        \\event: thread.message.delta
        \\data: {"id":"msg_1","object":"thread.message.delta","delta":{"content":[{"index":0,"type":"text","text":{"value":"Hel"}}]}}
        \\
        \\event: thread.message.delta
        \\data: {"id":"msg_1","object":"thread.message.delta","delta":{"content":[{"index":0,"type":"text","text":{"value":"l"}},{"index":1,"type":"text","text":{"value":"o"}}]}}
        \\
        \\event: thread.run.step.delta
        \\data: {"id":"step_1","object":"thread.run.step.delta","delta":{"step_details":{"type":"tool_calls"}}}
        \\
        \\event: thread.run.completed
        \\data: {"id":"run_1","object":"thread.run","thread_id":"thread_1","status":"completed"}
        \\
        \\event: done
        \\data: [DONE]
        \\
        \\
    });
    var client = try testClient(&mock);
    defer client.deinit();
    const runs = (Threads{ .client = &client }).runs();

    var stream = try runs.createStream("thread_1", .{ .assistant_id = "asst_1" }, .{});
    defer stream.deinit();

    var text: std.ArrayList(u8) = .empty;
    defer text.deinit(testing.allocator);
    var names: std.ArrayList(u8) = .empty;
    defer names.deinit(testing.allocator);
    var final_status: ?[]u8 = null;
    defer if (final_status) |s| testing.allocator.free(s);
    while (try stream.next()) |ev| {
        defer ev.deinit();
        try names.appendSlice(testing.allocator, @tagName(ev.value.data));
        try names.append(testing.allocator, ' ');
        try ev.value.appendText(testing.allocator, &text);
        if (std.mem.eql(u8, ev.value.event, "thread.run.completed")) {
            final_status = try testing.allocator.dupe(u8, ev.value.data.run.status);
        }
    }
    try testing.expectEqualStrings("Hello", text.items);
    try testing.expectEqualStrings("run run_step message message_delta message_delta run_step_delta run ", names.items);
    try testing.expectEqualStrings("completed", final_status.?);

    const req = mock.requests.items[0];
    try testing.expectEqualStrings("text/event-stream", req.header("Accept").?);
    try testing.expectEqualStrings("assistants=v2", req.header("OpenAI-Beta").?);
    try testing.expectEqualStrings("{\"assistant_id\":\"asst_1\",\"stream\":true}", req.body.?);
}

test "assistant stream surfaces error events" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "event: thread.created\ndata: {\"id\":\"thread_1\",\"object\":\"thread\"}\n\nevent: error\ndata: {\"message\":\"boom\",\"code\":\"server_error\"}\n\n" });
    try mock.reply(.{ .body = "event: thread.run.queued\ndata: {\"id\":\"run_1\",\"status\":\"queued\"}\n\n" });
    var client = try testClient(&mock);
    defer client.deinit();
    const threads: Threads = .{ .client = &client };

    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    var stream = try threads.createAndRunStream(.{ .assistant_id = "asst_1" }, .{ .error_info = &info });
    defer stream.deinit();
    const first = (try stream.next()).?;
    defer first.deinit();
    try testing.expectEqualStrings("thread_1", first.value.data.thread.id);
    try testing.expectError(error.StreamError, stream.next());
    try testing.expectEqualStrings("boom", info.message.?);
    try testing.expectEqualStrings("{\"assistant_id\":\"asst_1\",\"stream\":true}", mock.requests.items[0].body.?);

    // submitToolOutputsStream sends stream:true too, and ends without `done`.
    var s2 = try threads.runs().submitToolOutputsStream("thread_1", "run_1", &.{.{ .tool_call_id = "c", .output = "x" }}, .{});
    defer s2.deinit();
    const ev = (try s2.next()).?;
    ev.deinit();
    try testing.expect((try s2.next()) == null);
    try testing.expectEqualStrings("{\"tool_outputs\":[{\"tool_call_id\":\"c\",\"output\":\"x\"}],\"stream\":true}", mock.requests.items[1].body.?);
}

fn streamAndPollAllocFailures(gpa: Allocator) !void {
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .body = "event: thread.message.delta\ndata: {\"id\":\"m\",\"delta\":{\"content\":[{\"index\":0,\"type\":\"text\",\"text\":{\"value\":\"hi\"}}]}}\n\nevent: error\ndata: {\"message\":\"boom\"}\n\n" });
    try mock.reply(.{ .body = "{\"id\":\"run_1\",\"status\":\"queued\"}" });
    try mock.reply(.{ .body = "{\"id\":\"run_1\",\"status\":\"completed\",\"tools\":[{\"type\":\"code_interpreter\"}]}" });
    var client = try Client.init(gpa, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const runs = (Threads{ .client = &client }).runs();

    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    var stream = try runs.createStream("t", .{ .assistant_id = "a", .include = &.{"x"} }, .{ .error_info = &info });
    defer stream.deinit();
    const ev = (try stream.next()).?;
    ev.deinit();
    if (stream.next()) |_| return error.TestUnexpectedResult else |err| switch (err) {
        error.StreamError => {},
        else => |e| return e,
    }

    const run = try runs.poll("t", "run_1", .{ .interval_ms = 0 }, .{});
    run.deinit();
}

test "assistant stream and poll do not leak on allocation failure" {
    try testing.checkAllAllocationFailures(testing.allocator, streamAndPollAllocFailures, .{});
}

test "assistant stream treats a payload error field as a stream error" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "event: thread.run.failed\ndata: {\"id\":\"run_1\",\"error\":null,\"status\":\"failed\"}\n\ndata: {\"error\":{\"message\":\"bad\",\"code\":\"x\"}}\n\n" });
    var client = try testClient(&mock);
    defer client.deinit();
    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    var stream = try (Threads{ .client = &client }).runs().createStream("t", .{ .assistant_id = "a" }, .{ .error_info = &info });
    defer stream.deinit();
    const first = (try stream.next()).?;
    defer first.deinit();
    try testing.expectEqualStrings("failed", first.value.data.run.status);
    try testing.expectError(error.StreamError, stream.next());
    try testing.expectEqualStrings("bad", info.message.?);
}
