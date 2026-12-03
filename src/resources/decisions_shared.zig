//! Generated from openai-node `src/resources/shared.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../Client.zig");
const common = @import("resource_util.zig");
const Root = @This();

/// A JSON object or an array of objects rendered as text. Nested values may be any
/// JSON value. Limited to 32 container levels, 10,000 values, and 256 KiB of
/// compact UTF-8 JSON.
pub const DecisionInputJSON = struct {
    data: std.json.Value,
    @"type": []const u8 = "input_json",
};

/// An image provided as a base64 data URL or a publicly accessible HTTP(S) URL.
/// File IDs are not supported.
pub const DecisionQuestionInputImage = struct {
    /// A base64-encoded image in a data URL or a publicly accessible HTTP(S) image URL.
    image_url: []const u8,
    @"type": []const u8 = "input_image",
    /// The image detail level, using the selected model's image profile. Defaults to
    /// auto.
    detail: ?[]const u8 = null,
};

/// A text, image, or JSON content part in a question instruction.
pub const DecisionQuestionInputPart = struct {
        text: ?[]const u8 = null,
        @"type": ?[]const u8 = null,
        /// A base64-encoded image in a data URL or a publicly accessible HTTP(S) image URL.
        image_url: ?[]const u8 = null,
        /// The image detail level, using the selected model's image profile. Defaults to
        /// auto.
        detail: ?[]const u8 = null,
        data: ?std.json.Value = null,
    };

pub const DecisionQuestionInputText = struct {
    text: []const u8,
    @"type": []const u8 = "input_text",
};
