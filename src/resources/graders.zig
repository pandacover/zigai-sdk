//! Grader types shared by fine-tuning (reinforcement method and
//! `client.fineTuning().alpha().graders()`) and evals (testing criteria).
//! Mirrors openai-node's `graders/grader-models.ts`.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Value = std.json.Value;
const ParseOptions = std.json.ParseOptions;

/// Message content for a model grader: plain text, or any other content
/// shape (input_text, input_image, output_text, audio, or a list) as raw
/// JSON.
pub const Content = union(enum) {
    text: []const u8,
    raw: Value,

    pub fn jsonStringify(self: Content, jw: anytype) !void {
        switch (self) {
            inline else => |v| try jw.write(v),
        }
    }

    pub fn jsonParse(a: Allocator, source: anytype, options: ParseOptions) !Content {
        return jsonParseFromValue(a, try Value.jsonParse(a, source, options), options);
    }

    pub fn jsonParseFromValue(_: Allocator, v: Value, _: ParseOptions) !Content {
        return switch (v) {
            .string => |s| .{ .text = s },
            else => .{ .raw = v },
        };
    }
};

/// One input message for `score_model` and `label_model` graders. Text may
/// use `{{item.field}}` and `{{sample.output_text}}` templates.
pub const InputMessage = struct {
    /// "user", "assistant", "system" or "developer".
    role: []const u8,
    content: Content,
    type: ?[]const u8 = null,

    pub fn init(role: []const u8, text: []const u8) InputMessage {
        return .{ .role = role, .content = .{ .text = text } };
    }
};

pub const StringCheckGrader = struct {
    name: []const u8,
    input: []const u8,
    reference: []const u8,
    /// "eq", "ne", "like" or "ilike".
    operation: []const u8,
};

pub const TextSimilarityGrader = struct {
    name: []const u8,
    input: []const u8,
    reference: []const u8,
    /// "cosine", "fuzzy_match", "bleu", "gleu", "meteor", "rouge_1".."rouge_5"
    /// or "rouge_l".
    evaluation_metric: []const u8,
    /// Required when used as eval testing criteria.
    pass_threshold: ?f64 = null,
};

pub const PythonGrader = struct {
    name: []const u8,
    source: []const u8,
    image_tag: ?[]const u8 = null,
    /// Only used as eval testing criteria.
    pass_threshold: ?f64 = null,
};

pub const SamplingParams = struct {
    max_completions_tokens: ?u32 = null,
    reasoning_effort: ?[]const u8 = null,
    seed: ?i64 = null,
    temperature: ?f64 = null,
    top_p: ?f64 = null,
};

pub const ScoreModelGrader = struct {
    name: []const u8,
    model: []const u8,
    input: []const InputMessage,
    range: ?[]const f64 = null,
    sampling_params: ?SamplingParams = null,
    /// Only used as eval testing criteria.
    pass_threshold: ?f64 = null,
};

pub const LabelModelGrader = struct {
    name: []const u8,
    model: []const u8,
    input: []const InputMessage,
    labels: []const []const u8,
    passing_labels: []const []const u8,
};

pub const MultiGrader = struct {
    name: []const u8,
    /// Formula combining sub-grader results, e.g. "0.5 * a + 0.5 * b".
    calculate_output: []const u8,
    /// The sub-grader(s), as raw JSON.
    graders: Value,
};

/// Any grader. JSON uses a `type` field for the variant. `raw` keeps
/// graders this SDK does not model yet.
pub const Grader = union(enum) {
    string_check: StringCheckGrader,
    text_similarity: TextSimilarityGrader,
    python: PythonGrader,
    score_model: ScoreModelGrader,
    label_model: LabelModelGrader,
    multi: MultiGrader,
    raw: Value,

    pub fn jsonStringify(self: Grader, jw: anytype) !void {
        switch (self) {
            .raw => |v| try jw.write(v),
            inline else => |g, tag| {
                try jw.beginObject();
                try jw.objectField("type");
                try jw.write(@tagName(tag));
                inline for (comptime std.meta.fieldNames(@TypeOf(g)), comptime std.meta.fieldTypes(@TypeOf(g))) |f_name, f_type| {
                    const v = @field(g, f_name);
                    if (@typeInfo(f_type) != .optional or v != null) {
                        try jw.objectField(f_name);
                        try jw.write(v);
                    }
                }
                try jw.endObject();
            },
        }
    }

    pub fn jsonParse(a: Allocator, source: anytype, options: ParseOptions) !Grader {
        return jsonParseFromValue(a, try Value.jsonParse(a, source, options), options);
    }

    pub fn jsonParseFromValue(a: Allocator, v: Value, options: ParseOptions) !Grader {
        const ty = switch (v) {
            .object => |o| if (o.get("type")) |t| switch (t) {
                .string => |s| s,
                else => return .{ .raw = v },
            } else return .{ .raw = v },
            else => return error.UnexpectedToken,
        };
        var o = options;
        o.ignore_unknown_fields = true;
        inline for (comptime std.meta.fieldNames(Grader), comptime std.meta.fieldTypes(Grader)) |f_name, f_type| {
            if (comptime std.mem.eql(u8, f_name, "raw")) continue;
            if (std.mem.eql(u8, ty, f_name)) {
                const g = std.json.innerParseFromValue(f_type, a, v, o) catch |err| switch (err) {
                    error.OutOfMemory => return error.OutOfMemory,
                    else => return .{ .raw = v },
                };
                return @unionInit(Grader, f_name, g);
            }
        }
        return .{ .raw = v };
    }
};

pub const RunParams = struct {
    grader: Grader,
    /// The model output to grade.
    model_sample: []const u8,
    /// Dataset item, referenced in templates as `{{item.field}}`.
    item: ?Value = null,
};

pub const ValidateParams = struct {
    grader: Grader,
};

pub const RunErrors = struct {
    formula_parse_error: bool = false,
    invalid_variable_error: bool = false,
    model_grader_parse_error: bool = false,
    model_grader_refusal_error: bool = false,
    model_grader_server_error: bool = false,
    model_grader_server_error_details: ?[]const u8 = null,
    other_error: bool = false,
    python_grader_runtime_error: bool = false,
    python_grader_runtime_error_details: ?[]const u8 = null,
    python_grader_server_error: bool = false,
    python_grader_server_error_type: ?[]const u8 = null,
    sample_parse_error: bool = false,
    truncated_observation_error: bool = false,
    unresponsive_reward_error: bool = false,
};

pub const RunResponse = struct {
    reward: f64,
    metadata: ?struct {
        name: []const u8 = "",
        type: []const u8 = "",
        execution_time: f64 = 0,
        sampled_model_name: ?[]const u8 = null,
        token_usage: ?u64 = null,
        scores: ?Value = null,
        errors: ?RunErrors = null,
    } = null,
    sub_rewards: ?Value = null,
    model_grader_token_usage_per_model: ?Value = null,
};

pub const ValidateResponse = struct {
    grader: ?Grader = null,
};

const testing = std.testing;

test "grader stringify adds type and skips nulls" {
    const g: Grader = .{ .score_model = .{
        .name = "s",
        .model = "o4-mini",
        .input = &.{.init("user", "Rate {{sample.output_text}}")},
        .range = &.{ 0, 1 },
    } };
    const s = try std.json.Stringify.valueAlloc(testing.allocator, g, .{ .emit_null_optional_fields = false });
    defer testing.allocator.free(s);
    try testing.expectEqualStrings(
        \\{"type":"score_model","name":"s","model":"o4-mini","input":[{"role":"user","content":"Rate {{sample.output_text}}"}],"range":[0,1]}
    , s);
}

test "grader parse picks the variant or falls back to raw" {
    const json =
        \\[{"type":"string_check","name":"a","input":"{{sample.output_text}}","reference":"x","operation":"eq"},
        \\ {"type":"label_model","name":"l","model":"m","labels":["y","n"],"passing_labels":["y"],
        \\  "input":[{"role":"user","content":[{"type":"input_text","text":"hi"}]}]},
        \\ {"type":"new_kind","foo":1}]
    ;
    const parsed = try std.json.parseFromSlice([]const Grader, testing.allocator, json, .{});
    defer parsed.deinit();
    try testing.expectEqualStrings("eq", parsed.value[0].string_check.operation);
    const lm = parsed.value[1].label_model;
    try testing.expectEqualStrings("y", lm.passing_labels[0]);
    try testing.expect(lm.input[0].content == .raw);
    try testing.expect(parsed.value[2] == .raw);
}
