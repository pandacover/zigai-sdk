//! Generated from openai-node `src/resources/decisions.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../Client.zig");
const common = @import("resource_util.zig");
const Root = @This();
const M_shared = @import("decisions_shared.zig");

pub const Decisions = struct {
    client: *Client,

    /// Use this endpoint to quickly answer classification or scoring questions about
    /// some input. You can ask multiple questions in one request.
    pub fn create(self: Decisions, params: Root.DecisionCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Decision) {
        const path = "/decisions";
        return self.client.post(Root.Decision, path, params, opts);
    }
};

pub const Decision = struct {
    /// Answers in question order. Any question can return a refusal instead of an
    /// answer; other questions can still receive answers. A refusal has
    /// `type: "refusal"` and the question's `name`, or `null` if it was unnamed.
    answers: []const Root.Decision.Answer,
    /// The model used.
    model: []const u8,
    /// Token usage for the request.
    usage: Root.Decision.Usage,

    pub const Answer = struct {
        name: ?[]const u8 = null,
        probability: ?f64 = null,
        @"type": ?[]const u8 = null,
        /// Choice values are typed: a string and a boolean with the same text are distinct.
        choice: ?std.json.Value = null,
        confidence: ?f64 = null,
        probabilities: ?std.json.Value = null,
        score: ?f64 = null,
    };

    pub const AnswerResourcePredicate = struct {
        name: ?[]const u8 = null,
        probability: f64,
        /// The type of the object. Always `predicate`.
        @"type": []const u8 = "predicate",
    };

    pub const AnswerResourceChoice = struct {
        /// Choice values are typed: a string and a boolean with the same text are distinct.
        choice: std.json.Value,
        confidence: f64,
        name: ?[]const u8 = null,
        probabilities: []const Root.Decision.AnswerResourceChoice.Probability,
        /// The type of the object. Always `choice`.
        @"type": []const u8 = "choice",

        pub const Probability = struct {
            probability: f64,
            /// Choice values are typed: a string and a boolean with the same text are distinct.
            value: std.json.Value,
        };
    };

    pub const AnswerResourceScore = struct {
        confidence: f64,
        name: ?[]const u8 = null,
        probabilities: []const Root.Decision.AnswerResourceScore.Probability,
        score: f64,
        /// The type of the object. Always `score`.
        @"type": []const u8 = "score",

        pub const Probability = struct {
            label: []const u8,
            probability: f64,
            value: f64,
        };
    };

    /// The model declined to answer this question. Other questions in the same request
    /// can still receive answers.
    pub const AnswerResourceRefusal = struct {
        name: ?[]const u8 = null,
        /// The type of the object. Always `refusal`.
        @"type": []const u8 = "refusal",
    };

    /// Token usage for the request.
    pub const Usage = struct {
        input_tokens: i64,
        input_tokens_details: Root.Decision.Usage.InputTokensDetails,
        output_tokens: i64,
        output_tokens_details: Root.Decision.Usage.OutputTokensDetails,
        total_tokens: i64,

        pub const InputTokensDetails = struct {
            cache_write_tokens: i64,
            cached_tokens: i64,
        };

        pub const OutputTokensDetails = struct {
            reasoning_tokens: i64,
        };
    };
};

/// An image provided as a base64 data URL or a publicly accessible HTTP(S) URL.
/// File IDs are not supported.
pub const DecisionInputImage = struct {
    /// A base64-encoded image in a data URL or a publicly accessible HTTP(S) image URL.
    image_url: []const u8,
    @"type": []const u8 = "input_image",
    /// The image detail level, using the selected model's image profile. Defaults to
    /// auto.
    detail: ?[]const u8 = null,
    /// Marks the exact end of a reusable prompt prefix. The breakpoint inherits its TTL
    /// from the request's `prompt_cache_options.ttl`; the boundary is not rounded to a
    /// token block.
    prompt_cache_breakpoint: ?Root.DecisionPromptCacheBreakpoint = null,
};

/// A user message containing input text, images, or JSON.
pub const DecisionInputMessage = struct {
    content: ?std.json.Value = null,
    role: ?[]const u8 = null,
    @"type": ?[]const u8 = null,
    /// The phase of an assistant message.
    phase: ?[]const u8 = null,

    /// A user message containing input text, images, or JSON.
    pub const DecisionInputUserMessage = struct {
        /// A text string or an ordered list of text, image, and JSON parts.
        content: std.json.Value,
        role: []const u8 = "user",
        @"type": ?[]const u8 = null,
    };

    /// A developer message containing input text.
    pub const DecisionInputDeveloperMessage = struct {
        /// A text string or an ordered list of input text parts.
        content: std.json.Value,
        role: []const u8 = "developer",
        @"type": ?[]const u8 = null,
    };

    /// A system message containing input text.
    pub const DecisionInputSystemMessage = struct {
        /// A text string or an ordered list of input text parts.
        content: std.json.Value,
        role: []const u8 = "system",
        @"type": ?[]const u8 = null,
    };

    /// An assistant message containing output text or refusals.
    pub const DecisionInputAssistantMessage = struct {
        /// A text string or an ordered list of output text and refusal parts.
        content: std.json.Value,
        role: []const u8 = "assistant",
        /// The phase of an assistant message.
        phase: ?[]const u8 = null,
        @"type": ?[]const u8 = null,

        pub const DecisionInputOutputText = struct {
            text: []const u8,
            @"type": []const u8 = "output_text",
        };

        pub const DecisionInputRefusal = struct {
            refusal: []const u8,
            @"type": []const u8 = "refusal",
        };
    };
};

/// An image provided as a base64 data URL or a publicly accessible HTTP(S) URL.
/// File IDs are not supported.
pub const DecisionInputPart = struct {
    text: ?[]const u8 = null,
    @"type": ?[]const u8 = null,
    /// Marks the exact end of a reusable prompt prefix. The breakpoint inherits its TTL
    /// from the request's `prompt_cache_options.ttl`; the boundary is not rounded to a
    /// token block.
    prompt_cache_breakpoint: ?Root.DecisionPromptCacheBreakpoint = null,
    /// A base64-encoded image in a data URL or a publicly accessible HTTP(S) image URL.
    image_url: ?[]const u8 = null,
    /// The image detail level, using the selected model's image profile. Defaults to
    /// auto.
    detail: ?[]const u8 = null,
    data: ?std.json.Value = null,
};

pub const DecisionInputText = struct {
    text: []const u8,
    @"type": []const u8 = "input_text",
    /// Marks the exact end of a reusable prompt prefix. The breakpoint inherits its TTL
    /// from the request's `prompt_cache_options.ttl`; the boundary is not rounded to a
    /// token block.
    prompt_cache_breakpoint: ?Root.DecisionPromptCacheBreakpoint = null,
};

/// Marks the exact end of a reusable prompt prefix. The breakpoint inherits its TTL
/// from the request's `prompt_cache_options.ttl`; the boundary is not rounded to a
/// token block.
pub const DecisionPromptCacheBreakpoint = struct {
    /// The breakpoint mode. Always `explicit`.
    mode: []const u8 = "explicit",
};

pub const DecisionInputJson = M_shared.DecisionInputJSON;

pub const DecisionQuestionInputImage = M_shared.DecisionQuestionInputImage;

pub const DecisionQuestionInputPart = M_shared.DecisionQuestionInputPart;

pub const DecisionQuestionInputText = M_shared.DecisionQuestionInputText;

pub const DecisionCreateParams = struct {
    /// The input to evaluate for every question. Provide a text string or an ordered
    /// array of messages, function calls and outputs, or custom tool calls and outputs.
    /// Each tool output must identify a matching call by call ID.
    input: std.json.Value,
    /// The model to use. Only `gpt-6-luna` is supported.
    model: []const u8,
    /// Ask 1-400 questions about the input. Each question can be a predicate, choice,
    /// or score. Answers come back in the same order.
    questions: []const Root.DecisionCreateParams.Question,
    /// Partition prompt cache reuse by caller-provided key.
    prompt_cache_key: ?common.Nullable([]const u8) = null,
    /// Options for prompt caching. Supported for `gpt-5.6` and later models. By
    /// default, OpenAI automatically chooses one implicit cache breakpoint. You can add
    /// explicit breakpoints to content blocks with `prompt_cache_breakpoint`. Each
    /// request can write up to four breakpoints. For cache matching, OpenAI considers
    /// up to the latest 80 breakpoints in the conversation, without a content-block
    /// lookback limit. Set `mode` to `explicit` to disable the implicit breakpoint. The
    /// `ttl` defaults to `30m`, which is currently the only supported value. See the
    /// [prompt caching guide](https://developers.openai.com/api/docs/guides/prompt-caching)
    /// for current details.
    prompt_cache_options: ?common.Nullable(Root.DecisionCreateParams.PromptCacheOptions) = null,
    /// Opaque caller-provided end-user identifier, scoped by the verified org. Match
    /// Responses' limit; this is never the authenticated user identity.
    safety_identifier: ?common.Nullable([]const u8) = null,

    pub const Question = union(enum) {
        predicate: Root.DecisionCreateParams.QuestionParamPredicate,
        choice: Root.DecisionCreateParams.QuestionParamChoice,
        score: Root.DecisionCreateParams.QuestionParamScore,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                inline else => |v| try jw.write(v),
            }
        }
    };

    /// A user message containing input text, images, or JSON.
    pub const DecisionInputUserMessage = struct {
        /// A text string or an ordered list of text, image, and JSON parts.
        content: std.json.Value,
        role: []const u8 = "user",
        @"type": ?[]const u8 = null,
    };

    /// A developer message containing input text.
    pub const DecisionInputDeveloperMessage = struct {
        /// A text string or an ordered list of input text parts.
        content: std.json.Value,
        role: []const u8 = "developer",
        @"type": ?[]const u8 = null,
    };

    /// A system message containing input text.
    pub const DecisionInputSystemMessage = struct {
        /// A text string or an ordered list of input text parts.
        content: std.json.Value,
        role: []const u8 = "system",
        @"type": ?[]const u8 = null,
    };

    /// An assistant message containing output text or refusals.
    pub const DecisionInputAssistantMessage = struct {
        /// A text string or an ordered list of output text and refusal parts.
        content: std.json.Value,
        role: []const u8 = "assistant",
        /// The phase of an assistant message.
        phase: ?common.Nullable([]const u8) = null,
        @"type": ?[]const u8 = null,

        pub const DecisionInputOutputText = struct {
            text: []const u8,
            @"type": []const u8 = "output_text",
        };

        pub const DecisionInputRefusal = struct {
            refusal: []const u8,
            @"type": []const u8 = "refusal",
        };
    };

    pub const DecisionInputFunctionCall = struct {
        arguments: []const u8,
        call_id: []const u8,
        name: []const u8,
        @"type": []const u8 = "function_call",
        id: ?common.Nullable([]const u8) = null,
        namespace: ?common.Nullable([]const u8) = null,
        status: ?common.Nullable([]const u8) = null,
    };

    pub const DecisionInputFunctionCallOutput = struct {
        call_id: []const u8,
        /// Text evidence or an ordered list of text and image parts.
        output: std.json.Value,
        @"type": []const u8 = "function_call_output",
        id: ?common.Nullable([]const u8) = null,
        status: ?common.Nullable([]const u8) = null,
    };

    pub const DecisionInputCustomToolCall = struct {
        call_id: []const u8,
        input: []const u8,
        name: []const u8,
        @"type": []const u8 = "custom_tool_call",
        id: ?common.Nullable([]const u8) = null,
        namespace: ?common.Nullable([]const u8) = null,
        status: ?common.Nullable([]const u8) = null,
    };

    pub const DecisionInputCustomToolCallOutput = struct {
        call_id: []const u8,
        /// Text evidence or an ordered list of text and image parts.
        output: std.json.Value,
        @"type": []const u8 = "custom_tool_call_output",
        id: ?common.Nullable([]const u8) = null,
        status: ?common.Nullable([]const u8) = null,
    };

    /// Estimate how likely it is that a statement about the input is true.
    pub const QuestionParamPredicate = struct {
        instructions: std.json.Value,
        /// The type of the object. Always `predicate`.
        @"type": []const u8 = "predicate",
        name: ?[]const u8 = null,
    };

    /// Choose from the supplied options based on the input.
    pub const QuestionParamChoice = struct {
        /// Provide between 2 and 255 choices. Each choice must be unique.
        choices: []const Root.DecisionCreateParams.QuestionParamChoice.Choice,
        instructions: std.json.Value,
        /// The type of the object. Always `choice`.
        @"type": []const u8 = "choice",
        name: ?[]const u8 = null,

        pub const Choice = struct {
            /// Choice values are typed: a string and a boolean with the same text are distinct.
            value: std.json.Value,
            description: ?[]const u8 = null,
        };
    };

    /// Rate the input against the supplied ordered levels.
    pub const QuestionParamScore = struct {
        instructions: std.json.Value,
        levels: []const Root.DecisionCreateParams.QuestionParamScore.Level,
        /// The type of the object. Always `score`.
        @"type": []const u8 = "score",
        name: ?[]const u8 = null,

        pub const Level = struct {
            label: []const u8,
            description: ?[]const u8 = null,
        };
    };

    /// Options for prompt caching. Supported for `gpt-5.6` and later models. By
    /// default, OpenAI automatically chooses one implicit cache breakpoint. You can add
    /// explicit breakpoints to content blocks with `prompt_cache_breakpoint`. Each
    /// request can write up to four breakpoints. For cache matching, OpenAI considers
    /// up to the latest 80 breakpoints in the conversation, without a content-block
    /// lookback limit. Set `mode` to `explicit` to disable the implicit breakpoint. The
    /// `ttl` defaults to `30m`, which is currently the only supported value. See the
    /// [prompt caching guide](https://developers.openai.com/api/docs/guides/prompt-caching)
    /// for current details.
    pub const PromptCacheOptions = struct {
        /// Controls whether OpenAI automatically creates an implicit cache breakpoint.
        /// Defaults to `implicit`. With `implicit`, OpenAI creates one implicit breakpoint
        /// and writes up to the latest three explicit breakpoints in the request. With
        /// `explicit`, OpenAI does not create an implicit breakpoint and writes up to the
        /// latest four explicit breakpoints. If there are no explicit breakpoints, the
        /// request does not use prompt caching.
        mode: ?common.Nullable([]const u8) = null,
        /// The minimum lifetime applied to every implicit and explicit cache breakpoint
        /// written by the request. Defaults to `30m`, which is currently the only supported
        /// value. The backend may retain cache entries for longer.
        ttl: ?[]const u8 = null,
    };
};
