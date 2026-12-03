//! Error types, mirroring openai-node's `APIError` hierarchy.
//!
//! Zig errors cannot carry a payload, so details about a failed request are
//! written to an optional `ErrorInfo` the caller passes in `RequestOptions`.

const std = @import("std");

/// Every error a request can fail with, besides allocation and I/O errors.
pub const Error = error{
    /// 400
    BadRequest,
    /// 401
    Authentication,
    /// 403
    PermissionDenied,
    /// 404
    NotFound,
    /// 409
    Conflict,
    /// 422
    UnprocessableEntity,
    /// 429
    RateLimit,
    /// 5xx
    InternalServer,
    /// Any other non-2xx status.
    UnexpectedStatus,
    /// The request never got a response (DNS, TCP, TLS, reset...).
    ApiConnection,
    /// No response head arrived within the request timeout. Retried like
    /// `ApiConnection` (openai-node's `APIConnectionTimeoutError`).
    Timeout,
    /// The server sent an `error` event in the middle of a stream.
    StreamError,
    /// The response body was not the JSON shape we expected.
    InvalidResponse,
    /// No API key was given and `OPENAI_API_KEY` was not set.
    MissingApiKey,
    /// The `api_key_provider` callback could not supply a key.
    ApiKeyUnavailable,
    /// The base URL could not be used (bad syntax, scheme or host).
    InvalidUrl,
    /// The system CA certificates could not be loaded for HTTPS.
    CertificateBundleLoadFailure,
    /// An id passed as a path segment was empty, "." or "..".
    InvalidPathSegment,
};

/// Maps an HTTP status code to the matching error, like `APIError.generate`.
pub fn fromStatus(status: u16) Error {
    return switch (status) {
        400 => error.BadRequest,
        401 => error.Authentication,
        403 => error.PermissionDenied,
        404 => error.NotFound,
        409 => error.Conflict,
        422 => error.UnprocessableEntity,
        429 => error.RateLimit,
        500...599 => error.InternalServer,
        else => error.UnexpectedStatus,
    };
}

/// Details of the last failed request. Owns its strings; call `deinit`.
pub const ErrorInfo = struct {
    arena: ?std.heap.ArenaAllocator = null,
    /// HTTP status, or null for connection errors.
    status: ?u16 = null,
    /// `error.message` from the body, or the raw body if it was not JSON.
    message: ?[]const u8 = null,
    /// `error.type`, e.g. "invalid_request_error".
    type: ?[]const u8 = null,
    /// `error.code`, e.g. "invalid_api_key".
    code: ?[]const u8 = null,
    /// `error.param`, the request field at fault.
    param: ?[]const u8 = null,
    /// Value of the `x-request-id` response header.
    request_id: ?[]const u8 = null,

    pub fn deinit(self: *ErrorInfo) void {
        if (self.arena) |*a| a.deinit();
        self.* = .{};
    }

    /// Fills `self` from a status, the response body and the request id.
    /// Replaces any previous content.
    pub fn set(
        self: *ErrorInfo,
        gpa: std.mem.Allocator,
        status: ?u16,
        body: []const u8,
        request_id: ?[]const u8,
    ) error{OutOfMemory}!void {
        self.deinit();
        self.arena = .init(gpa);
        const a = self.arena.?.allocator();
        self.status = status;
        self.request_id = if (request_id) |r| try a.dupe(u8, r) else null;

        const Body = struct {
            @"error": ?struct {
                message: ?[]const u8 = null,
                type: ?[]const u8 = null,
                code: ?std.json.Value = null,
                param: ?[]const u8 = null,
            } = null,
        };
        const parsed = std.json.parseFromSliceLeaky(Body, a, body, .{
            .ignore_unknown_fields = true,
            .allocate = .alloc_always,
        }) catch {
            self.message = if (body.len > 0) try a.dupe(u8, body) else null;
            return;
        };
        const e = parsed.@"error" orelse {
            self.message = if (body.len > 0) try a.dupe(u8, body) else null;
            return;
        };
        self.message = e.message;
        self.type = e.type;
        self.param = e.param;
        if (e.code) |c| switch (c) {
            .string => |s| self.code = s,
            .integer => |i| self.code = try std.fmt.allocPrint(a, "{d}", .{i}),
            else => {},
        };
    }
};

test fromStatus {
    try std.testing.expectEqual(error.BadRequest, fromStatus(400));
    try std.testing.expectEqual(error.Authentication, fromStatus(401));
    try std.testing.expectEqual(error.PermissionDenied, fromStatus(403));
    try std.testing.expectEqual(error.NotFound, fromStatus(404));
    try std.testing.expectEqual(error.Conflict, fromStatus(409));
    try std.testing.expectEqual(error.UnprocessableEntity, fromStatus(422));
    try std.testing.expectEqual(error.RateLimit, fromStatus(429));
    try std.testing.expectEqual(error.InternalServer, fromStatus(503));
    try std.testing.expectEqual(error.UnexpectedStatus, fromStatus(418));
}

test "ErrorInfo parses OpenAI error body" {
    var info: ErrorInfo = .{};
    defer info.deinit();
    try info.set(std.testing.allocator, 401,
        \\{"error":{"message":"Incorrect API key","type":"invalid_request_error","code":"invalid_api_key","param":null}}
    , "req_123");
    try std.testing.expectEqual(@as(?u16, 401), info.status);
    try std.testing.expectEqualStrings("Incorrect API key", info.message.?);
    try std.testing.expectEqualStrings("invalid_request_error", info.type.?);
    try std.testing.expectEqualStrings("invalid_api_key", info.code.?);
    try std.testing.expect(info.param == null);
    try std.testing.expectEqualStrings("req_123", info.request_id.?);
}

test "ErrorInfo keeps non-JSON body as message" {
    var info: ErrorInfo = .{};
    defer info.deinit();
    try info.set(std.testing.allocator, 502, "Bad Gateway", null);
    try std.testing.expectEqualStrings("Bad Gateway", info.message.?);
}
