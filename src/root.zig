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
pub const websocket = @import("websocket.zig");
pub const event_socket = @import("event_socket.zig");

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

/// Sign in with ChatGPT (OAuth with the user's ChatGPT plan).
pub const chatgpt_auth = @import("auth/chatgpt.zig");
pub const ApiKeyProvider = Client.ApiKeyProvider;
pub const realtime = @import("resources/realtime.zig");
pub const live = @import("resources/live.zig");
pub const moderations = @import("resources/moderations.zig");
pub const completions = @import("resources/completions.zig");
pub const batches = @import("resources/batches.zig");
pub const fine_tuning = @import("resources/fine_tuning.zig");
pub const evals = @import("resources/evals.zig");
pub const graders = @import("resources/graders.zig");
pub const paging = @import("resources/paging.zig");
pub const tagged = @import("resources/tagged.zig");
pub const files = @import("resources/files.zig");
pub const uploads = @import("resources/uploads.zig");
pub const images = @import("resources/images.zig");
pub const audio = @import("resources/audio.zig");
pub const videos = @import("resources/videos.zig");
pub const vector_stores = @import("resources/vector_stores.zig");
pub const containers = @import("resources/containers.zig");
pub const conversations = @import("resources/conversations.zig");
pub const beta = @import("resources/beta.zig");

test {
    _ = @import("resources/tests/compile_all.zig");
    _ = @import("resources/tests/endpoints.zig");
    @import("std").testing.refAllDecls(@This());
    _ = @import("auth/jwt.zig");
}
