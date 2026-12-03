//! Retry policy, ported from openai-node `shouldRetry` / `retryRequest`.

const std = @import("std");

pub const initial_retry_delay_ms: f64 = 500;
pub const max_retry_delay_ms: f64 = 8000;
/// Server-provided delays above this are ignored, like in openai-node.
pub const max_server_delay_ms: f64 = 60_000;

/// Looks up a header case-insensitively.
pub fn findHeader(headers: []const std.http.Header, name: []const u8) ?[]const u8 {
    for (headers) |h| {
        if (std.ascii.eqlIgnoreCase(h.name, name)) return h.value;
    }
    return null;
}

/// Whether a failed response should be retried.
/// `x-should-retry` wins, then 408, 409, 429 and 5xx are retried.
pub fn shouldRetry(status: u16, headers: []const std.http.Header) bool {
    if (findHeader(headers, "x-should-retry")) |v| {
        if (std.mem.eql(u8, v, "true")) return true;
        if (std.mem.eql(u8, v, "false")) return false;
    }
    return switch (status) {
        408, 409, 429 => true,
        else => status >= 500,
    };
}

/// Delay in milliseconds before the next attempt.
///
/// Uses `retry-after-ms`, then `retry-after` (seconds) when they hold a sane
/// value. Otherwise falls back to exponential backoff (0.5s doubling up to
/// 8s) with up to 25% jitter. `jitter` must be in [0, 1).
pub fn delayMs(
    headers: []const std.http.Header,
    retries_remaining: u32,
    max_retries: u32,
    jitter: f64,
) u64 {
    var server_ms: ?f64 = null;
    if (findHeader(headers, "retry-after-ms")) |v| {
        server_ms = std.fmt.parseFloat(f64, std.mem.trim(u8, v, " ")) catch null;
    }
    if (server_ms == null) {
        if (findHeader(headers, "retry-after")) |v| {
            if (std.fmt.parseFloat(f64, std.mem.trim(u8, v, " "))) |secs| {
                server_ms = secs * 1000;
            } else |_| {}
        }
    }
    if (server_ms) |ms| {
        if (std.math.isFinite(ms) and ms >= 0 and ms <= max_server_delay_ms) {
            return @intFromFloat(ms);
        }
    }

    const num_retries: f64 = @floatFromInt(max_retries -| retries_remaining);
    const sleep_ms = @min(initial_retry_delay_ms * std.math.pow(f64, 2, num_retries), max_retry_delay_ms);
    return @intFromFloat(sleep_ms * (1 - jitter * 0.25));
}

const testing = std.testing;

test shouldRetry {
    try testing.expect(shouldRetry(429, &.{}));
    try testing.expect(shouldRetry(408, &.{}));
    try testing.expect(shouldRetry(409, &.{}));
    try testing.expect(shouldRetry(500, &.{}));
    try testing.expect(shouldRetry(503, &.{}));
    try testing.expect(!shouldRetry(400, &.{}));
    try testing.expect(!shouldRetry(404, &.{}));
    try testing.expect(!shouldRetry(500, &.{.{ .name = "X-Should-Retry", .value = "false" }}));
    try testing.expect(shouldRetry(400, &.{.{ .name = "x-should-retry", .value = "true" }}));
}

test "delayMs honours retry-after-ms and retry-after" {
    try testing.expectEqual(@as(u64, 250), delayMs(&.{.{ .name = "retry-after-ms", .value = "250" }}, 2, 2, 0));
    try testing.expectEqual(@as(u64, 3000), delayMs(&.{.{ .name = "Retry-After", .value = "3" }}, 2, 2, 0));
    // retry-after-ms wins over retry-after.
    try testing.expectEqual(@as(u64, 10), delayMs(&.{
        .{ .name = "retry-after", .value = "3" },
        .{ .name = "retry-after-ms", .value = "10" },
    }, 2, 2, 0));
}

test "delayMs falls back to exponential backoff" {
    try testing.expectEqual(@as(u64, 500), delayMs(&.{}, 2, 2, 0));
    try testing.expectEqual(@as(u64, 1000), delayMs(&.{}, 1, 2, 0));
    try testing.expectEqual(@as(u64, 8000), delayMs(&.{}, 0, 10, 0));
    // Jitter takes off at most 25%.
    try testing.expectEqual(@as(u64, 375), delayMs(&.{}, 2, 2, 0.999999999));
    // Too-long or invalid server values are ignored.
    try testing.expectEqual(@as(u64, 500), delayMs(&.{.{ .name = "retry-after", .value = "120" }}, 2, 2, 0));
    try testing.expectEqual(@as(u64, 500), delayMs(&.{.{ .name = "retry-after", .value = "soon" }}, 2, 2, 0));
}
