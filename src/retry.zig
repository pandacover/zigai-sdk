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
/// Uses `retry-after-ms`, then `retry-after` (seconds or an HTTP date,
/// compared to `now_ms`) when the value is above 0 and under 60s. Otherwise
/// falls back to exponential backoff (0.5s doubling up to 8s) with up to 25%
/// jitter. `jitter` must be in [0, 1).
pub fn delayMs(
    headers: []const std.http.Header,
    retries_remaining: u32,
    max_retries: u32,
    jitter: f64,
    now_ms: i64,
) u64 {
    var server_ms: ?f64 = null;
    if (findHeader(headers, "retry-after-ms")) |v| {
        server_ms = std.fmt.parseFloat(f64, std.mem.trim(u8, v, " ")) catch null;
    }
    if (server_ms == null) {
        if (findHeader(headers, "retry-after")) |v| {
            const t = std.mem.trim(u8, v, " ");
            if (std.fmt.parseFloat(f64, t)) |secs| {
                server_ms = secs * 1000;
            } else |_| if (parseHttpDate(t)) |date_ms| {
                server_ms = @floatFromInt(date_ms - now_ms);
            }
        }
    }
    if (server_ms) |ms| {
        if (std.math.isFinite(ms) and ms > 0 and ms < max_server_delay_ms) {
            return @intFromFloat(ms);
        }
    }

    const num_retries: f64 = @floatFromInt(max_retries -| retries_remaining);
    const sleep_ms = @min(initial_retry_delay_ms * std.math.pow(f64, 2, num_retries), max_retry_delay_ms);
    return @intFromFloat(sleep_ms * (1 - jitter * 0.25));
}

/// Parses an IMF-fixdate such as "Sun, 06 Nov 1994 08:49:37 GMT" into
/// milliseconds since the Unix epoch.
pub fn parseHttpDate(s: []const u8) ?i64 {
    // "Www, DD Mmm YYYY HH:MM:SS GMT"
    if (s.len != 29 or s[3] != ',' or !std.mem.endsWith(u8, s, " GMT")) return null;
    const day = std.fmt.parseInt(u8, s[5..7], 10) catch return null;
    const months = [_][]const u8{ "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" };
    var month: ?u8 = null;
    for (months, 1..) |m, i| {
        if (std.mem.eql(u8, s[8..11], m)) month = @intCast(i);
    }
    const year = std.fmt.parseInt(i64, s[12..16], 10) catch return null;
    const hour = std.fmt.parseInt(i64, s[17..19], 10) catch return null;
    const minute = std.fmt.parseInt(i64, s[20..22], 10) catch return null;
    const second = std.fmt.parseInt(i64, s[23..25], 10) catch return null;
    if (s[19] != ':' or s[22] != ':' or day == 0 or day > 31 or hour > 23 or minute > 59 or second > 60) return null;
    const days = daysFromCivil(year, month orelse return null, day);
    return ((days * 24 + hour) * 60 + minute) * 60_000 + second * 1000;
}

/// Days since 1970-01-01 for a proleptic Gregorian date (Howard Hinnant).
fn daysFromCivil(year: i64, month: u8, day: u8) i64 {
    const y = if (month <= 2) year - 1 else year;
    const era = @divFloor(y, 400);
    const yoe = y - era * 400;
    const m: i64 = month;
    const doy = @divFloor(153 * (if (m > 2) m - 3 else m + 9) + 2, 5) + day - 1;
    const doe = yoe * 365 + @divFloor(yoe, 4) - @divFloor(yoe, 100) + doy;
    return era * 146097 + doe - 719468;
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
    try testing.expectEqual(@as(u64, 250), delayMs(&.{.{ .name = "retry-after-ms", .value = "250" }}, 2, 2, 0, 0));
    try testing.expectEqual(@as(u64, 3000), delayMs(&.{.{ .name = "Retry-After", .value = "3" }}, 2, 2, 0, 0));
    // retry-after-ms wins over retry-after.
    try testing.expectEqual(@as(u64, 10), delayMs(&.{
        .{ .name = "retry-after", .value = "3" },
        .{ .name = "retry-after-ms", .value = "10" },
    }, 2, 2, 0, 0));
}

test "delayMs falls back to exponential backoff" {
    try testing.expectEqual(@as(u64, 500), delayMs(&.{}, 2, 2, 0, 0));
    try testing.expectEqual(@as(u64, 1000), delayMs(&.{}, 1, 2, 0, 0));
    try testing.expectEqual(@as(u64, 8000), delayMs(&.{}, 0, 10, 0, 0));
    // Jitter takes off at most 25%.
    try testing.expectEqual(@as(u64, 375), delayMs(&.{}, 2, 2, 0.999999999, 0));
    // Too-long or invalid server values are ignored.
    try testing.expectEqual(@as(u64, 500), delayMs(&.{.{ .name = "retry-after", .value = "120" }}, 2, 2, 0, 0));
    try testing.expectEqual(@as(u64, 500), delayMs(&.{.{ .name = "retry-after", .value = "soon" }}, 2, 2, 0, 0));
    // Zero is treated as invalid, like openai-node.
    try testing.expectEqual(@as(u64, 500), delayMs(&.{.{ .name = "retry-after-ms", .value = "0" }}, 2, 2, 0, 0));
    try testing.expectEqual(@as(u64, 500), delayMs(&.{.{ .name = "retry-after", .value = "60" }}, 2, 2, 0, 0));
}

test "delayMs accepts an HTTP date in retry-after" {
    const date = "Wed, 21 Oct 2015 07:28:00 GMT";
    const at = parseHttpDate(date).?;
    try testing.expectEqual(@as(i64, 1445412480000), at);
    try testing.expectEqual(@as(u64, 5000), delayMs(&.{.{ .name = "retry-after", .value = date }}, 2, 2, 0, at - 5000));
    // A date in the past falls back to backoff.
    try testing.expectEqual(@as(u64, 500), delayMs(&.{.{ .name = "retry-after", .value = date }}, 2, 2, 0, at + 1));
    try testing.expect(parseHttpDate("Wed, 21 Foo 2015 07:28:00 GMT") == null);
    try testing.expectEqual(@as(i64, 0), parseHttpDate("Thu, 01 Jan 1970 00:00:00 GMT").?);
}
