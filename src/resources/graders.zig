//! Grader types shared by fine-tuning (reinforcement method and
//! `client.fineTuning().alpha().graders()`) and evals (testing criteria).
//! Mirrors openai-node's `graders/grader-models.ts`.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Value = std.json.Value;
const ParseOptions = std.json.ParseOptions;
const tagged = @import("tagged.zig");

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
        return switch (try source.peekNextTokenType()) {
            .string => .{ .text = try std.json.innerParse([]const u8, a, source, options) },
            else => .{ .raw = try Value.jsonParse(a, source, options) },
        };
    }

    /// Copies out of `v`, so the result does not borrow from it.
    pub fn jsonParseFromValue(a: Allocator, v: Value, _: ParseOptions) !Content {
        return switch (v) {
            .string => |s| .{ .text = try a.dupe(u8, s) },
            else => .{ .raw = try tagged.cloneValue(a, v) },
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
    /// The sub-grader.
    graders: *const Grader,
};

/// Any grader. JSON uses a `type` field for the variant.
///
/// A response grader whose `type` this SDK does not know yet parses as
/// `.raw`, so always `switch` on a parsed grader rather than reading one
/// variant directly. A known `type` with a bad payload is an error.
pub const Grader = union(enum) {
    string_check: StringCheckGrader,
    text_similarity: TextSimilarityGrader,
    python: PythonGrader,
    score_model: ScoreModelGrader,
    label_model: LabelModelGrader,
    multi: MultiGrader,
    raw: Value,

    pub fn jsonStringify(self: Grader, jw: anytype) !void {
        return tagged.write(self, jw, .flat);
    }

    pub fn jsonParse(a: Allocator, source: anytype, options: ParseOptions) !Grader {
        return tagged.parse(Grader, a, try Value.jsonParse(a, source, options), options, .flat, .own);
    }

    pub fn jsonParseFromValue(a: Allocator, v: Value, options: ParseOptions) !Grader {
        return tagged.parse(Grader, a, v, options, .flat, .copy);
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
    metadata: ?RunMetadata = null,
    sub_rewards: ?Value = null,
    model_grader_token_usage_per_model: ?Value = null,
};

pub const RunMetadata = struct {
    name: []const u8 = "",
    type: []const u8 = "",
    execution_time: f64 = 0,
    sampled_model_name: ?[]const u8 = null,
    token_usage: ?u64 = null,
    scores: ?Value = null,
    errors: ?RunErrors = null,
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

test "grader with a known type and bad payload is an error" {
    try testing.expectError(error.MissingField, std.json.parseFromSlice(Grader, testing.allocator,
        \\{"type":"string_check","name":"a"}
    , .{}));
}

test "grader parseFromValue does not borrow from the source" {
    var src = try std.json.parseFromSlice(Value, testing.allocator,
        \\[{"type":"python","name":"p","source":"x"},{"type":"new_kind","foo":"bar"}]
    , .{});
    const parsed = try std.json.parseFromValue([]const Grader, testing.allocator, src.value, .{});
    defer parsed.deinit();
    src.deinit();
    try testing.expectEqualStrings("x", parsed.value[0].python.source);
    try testing.expectEqualStrings("bar", parsed.value[1].raw.object.get("foo").?.string);
}

test "multi grader round trip" {
    const sub: Grader = .{ .string_check = .{ .name = "a", .input = "i", .reference = "r", .operation = "eq" } };
    const g: Grader = .{ .multi = .{ .name = "m", .calculate_output = "a", .graders = &sub } };
    const s = try std.json.Stringify.valueAlloc(testing.allocator, g, .{ .emit_null_optional_fields = false });
    defer testing.allocator.free(s);
    try testing.expectEqualStrings(
        \\{"type":"multi","name":"m","calculate_output":"a","graders":{"type":"string_check","name":"a","input":"i","reference":"r","operation":"eq"}}
    , s);
    const back = try std.json.parseFromSlice(Grader, testing.allocator, s, .{});
    defer back.deinit();
    try testing.expectEqualStrings("eq", back.value.multi.graders.string_check.operation);
}

test "raw grader round trip" {
    const json =
        \\{"type":"new_kind","foo":[1,"x"]}
    ;
    const parsed = try std.json.parseFromSlice(Grader, testing.allocator, json, .{});
    defer parsed.deinit();
    try testing.expect(parsed.value == .raw);
    const s = try std.json.Stringify.valueAlloc(testing.allocator, parsed.value, .{});
    defer testing.allocator.free(s);
    try testing.expectEqualStrings(json, s);
}
