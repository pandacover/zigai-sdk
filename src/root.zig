//! zigai: an OpenAI API client for Zig, ported from the official
//! openai-node SDK.

pub const Client = @import("Client.zig");
pub const RequestOptions = Client.RequestOptions;
pub const ResponseInfo = Client.ResponseInfo;

pub const errors = @import("errors.zig");
pub const Error = Client.Error;
pub const ErrorInfo = errors.ErrorInfo;

pub const retry = @import("retry.zig");
pub const transport = @import("transport.zig");
pub const sse = @import("sse.zig");
pub const query = @import("query.zig");
pub const pagination = @import("pagination.zig");
pub const CursorPage = pagination.CursorPage;
pub const multipart = @import("multipart.zig");
pub const log = @import("log.zig");
pub const webhooks = @import("webhooks.zig");

pub const chat = @import("resources/chat.zig");
pub const responses = @import("resources/responses.zig");
pub const embeddings = @import("resources/embeddings.zig");
pub const models = @import("resources/models.zig");

/// Sign in with ChatGPT (OAuth with the user's ChatGPT plan).
pub const chatgpt_auth = @import("auth/chatgpt.zig");
pub const ApiKeyProvider = Client.ApiKeyProvider;

test {
    @import("std").testing.refAllDecls(@This());
    _ = @import("auth/jwt.zig");
}
