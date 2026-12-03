//! zigai: an OpenAI API client for Zig, ported from the official
//! openai-node SDK.

pub const Client = @import("Client.zig");
pub const RequestOptions = Client.RequestOptions;

pub const errors = @import("errors.zig");
pub const Error = Client.Error;
pub const ErrorInfo = errors.ErrorInfo;

pub const retry = @import("retry.zig");
pub const transport = @import("transport.zig");
pub const sse = @import("sse.zig");

pub const chat = @import("resources/chat.zig");
pub const responses = @import("resources/responses.zig");
pub const embeddings = @import("resources/embeddings.zig");
pub const models = @import("resources/models.zig");
pub const admin = @import("resources/admin/admin.zig");
pub const skills = @import("resources/skills/skills.zig");
pub const safety = @import("resources/safety/safety.zig");
pub const decisions = @import("resources/decisions.zig");
pub const content_provenance_checks = @import("resources/content_provenance_checks.zig");
pub const resource_util = @import("resources/resource_util.zig");

test {
    _ = @import("resources/tests/compile_all.zig");
    _ = @import("resources/tests/endpoints.zig");
    @import("std").testing.refAllDecls(@This());
}
