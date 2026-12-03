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
pub const files = @import("resources/files.zig");
pub const uploads = @import("resources/uploads.zig");
pub const images = @import("resources/images.zig");
pub const audio = @import("resources/audio.zig");
pub const videos = @import("resources/videos.zig");

test {
    @import("std").testing.refAllDecls(@This());
}
