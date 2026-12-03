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
pub const moderations = @import("resources/moderations.zig");
pub const completions = @import("resources/completions.zig");
pub const batches = @import("resources/batches.zig");
pub const fine_tuning = @import("resources/fine_tuning.zig");
pub const evals = @import("resources/evals.zig");
pub const graders = @import("resources/graders.zig");
pub const paging = @import("resources/paging.zig");
pub const tagged = @import("resources/tagged.zig");

test {
    @import("std").testing.refAllDecls(@This());
}
