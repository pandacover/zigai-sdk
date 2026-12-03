//! Webhook signature verification, ported from openai-node's
//! `client.webhooks.verifySignature` and `unwrap`
//! (`lib/webhook-signature.ts`).
//!
//! OpenAI signs webhooks with the Standard Webhooks scheme: the
//! `webhook-signature` header holds space-separated `v1,<base64>` HMAC-SHA256
//! signatures of `<webhook-id>.<webhook-timestamp>.<body>`, keyed with the
//! base64-decoded part of a `whsec_...` secret.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const HmacSha256 = std.crypto.auth.hmac.sha2.HmacSha256;

/// Same as openai-node: 5 minutes.
pub const default_tolerance_s: i64 = 300;

pub const Error = error{
    /// No secret was passed and the client has no `webhook_secret`.
    MissingWebhookSecret,
    /// `webhook-signature`, `webhook-timestamp` or `webhook-id` is missing.
    MissingWebhookHeader,
    /// The timestamp header is not an integer.
    InvalidWebhookTimestamp,
    /// The timestamp is older than the tolerance (possible replay).
    WebhookTimestampTooOld,
    /// The timestamp is further in the future than the tolerance.
    WebhookTimestampTooNew,
    /// No signature in the header matches the payload.
    InvalidWebhookSignature,
    /// A `whsec_` secret whose remainder is not valid base64.
    InvalidWebhookSecret,
};

pub const Options = struct {
    /// Maximum age of the webhook, in seconds.
    tolerance_s: i64 = default_tolerance_s,
    /// Current Unix time in seconds. Defaults to the `Io` real-time clock;
    /// set it in tests.
    now_s: ?i64 = null,
};

/// The envelope shared by all webhook events, e.g.
/// `{"id":"evt_...","object":"event","created_at":...,"type":"response.completed","data":{"id":"resp_..."}}`.
/// Decode `data` further based on `type`.
pub const Event = struct {
    id: []const u8,
    object: []const u8 = "event",
    created_at: i64 = 0,
    type: []const u8,
    data: std.json.Value = .null,
};

/// Checks that `payload` (the raw request body) was signed by OpenAI.
/// `headers` are the incoming request headers; lookups ignore case.
pub fn verifySignature(
    io: Io,
    payload: []const u8,
    headers: []const std.http.Header,
    secret: []const u8,
    options: Options,
) Error!void {
    if (secret.len == 0) return error.MissingWebhookSecret;
    const signature_header = header(headers, "webhook-signature") orelse return error.MissingWebhookHeader;
    const timestamp = header(headers, "webhook-timestamp") orelse return error.MissingWebhookHeader;
    const webhook_id = header(headers, "webhook-id") orelse return error.MissingWebhookHeader;

    const ts = std.fmt.parseInt(i64, timestamp, 10) catch return error.InvalidWebhookTimestamp;
    const now = options.now_s orelse Io.Timestamp.now(io, .real).toSeconds();
    if (now -| ts > options.tolerance_s) return error.WebhookTimestampTooOld;
    if (ts -| now > options.tolerance_s) return error.WebhookTimestampTooNew;

    // Decode the secret. `whsec_` secrets are base64; others are raw bytes.
    var key_buf: [256]u8 = undefined;
    const key: []const u8 = if (std.mem.startsWith(u8, secret, "whsec_")) blk: {
        break :blk decodeBase64(&key_buf, secret["whsec_".len..]) orelse return error.InvalidWebhookSecret;
    } else secret;

    var expected: [HmacSha256.mac_length]u8 = undefined;
    var mac: HmacSha256 = .init(key);
    mac.update(webhook_id);
    mac.update(".");
    mac.update(timestamp);
    mac.update(".");
    mac.update(payload);
    mac.final(&expected);

    var it = std.mem.splitScalar(u8, signature_header, ' ');
    while (it.next()) |raw| {
        const candidate = if (std.mem.startsWith(u8, raw, "v1,")) raw[3..] else raw;
        var got_buf: [64]u8 = undefined;
        const got = decodeBase64(&got_buf, candidate) orelse continue;
        if (got.len != expected.len) continue;
        if (std.crypto.timing_safe.eql([HmacSha256.mac_length]u8, got[0..expected.len].*, expected)) return;
    }
    return error.InvalidWebhookSignature;
}

/// Verifies the signature, then parses `payload` as `T` (usually `Event`).
pub fn unwrap(
    comptime T: type,
    gpa: Allocator,
    io: Io,
    payload: []const u8,
    headers: []const std.http.Header,
    secret: []const u8,
    options: Options,
) (Error || Allocator.Error || error{InvalidResponse})!std.json.Parsed(T) {
    try verifySignature(io, payload, headers, secret, options);
    return std.json.parseFromSlice(T, gpa, payload, .{
        .ignore_unknown_fields = true,
        .allocate = .alloc_always,
    }) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        else => error.InvalidResponse,
    };
}

/// Decodes base64 into `out`, accepting padded or unpadded input in the
/// standard or URL-safe alphabet, like Node's `Buffer.from(s, "base64")`.
/// Returns null if it is not valid or does not fit.
fn decodeBase64(out: []u8, s: []const u8) ?[]u8 {
    const decoders = [_]std.base64.Base64Decoder{
        std.base64.standard.Decoder,
        std.base64.standard_no_pad.Decoder,
        std.base64.url_safe.Decoder,
        std.base64.url_safe_no_pad.Decoder,
    };
    for (decoders) |d| {
        const n = d.calcSizeForSlice(s) catch continue;
        if (n > out.len) return null;
        d.decode(out[0..n], s) catch continue;
        return out[0..n];
    }
    return null;
}

fn header(headers: []const std.http.Header, name: []const u8) ?[]const u8 {
    for (headers) |h| {
        if (std.ascii.eqlIgnoreCase(h.name, name)) return h.value;
    }
    return null;
}

const testing = std.testing;

/// Signs like the server does, for tests.
fn sign(out: *[44]u8, key: []const u8, id: []const u8, ts: []const u8, payload: []const u8) []const u8 {
    var mac: [HmacSha256.mac_length]u8 = undefined;
    var h: HmacSha256 = .init(key);
    h.update(id);
    h.update(".");
    h.update(ts);
    h.update(".");
    h.update(payload);
    h.final(&mac);
    return std.base64.standard.Encoder.encode(out, &mac);
}

const test_payload =
    \\{"id":"evt_1","object":"event","created_at":1750000000,"type":"response.completed","data":{"id":"resp_1"}}
;
// base64("test-secret-key-bytes")
const test_secret = "whsec_dGVzdC1zZWNyZXQta2V5LWJ5dGVz";

fn testHeaders(buf: *[64]u8, sig: []const u8) [3]std.http.Header {
    const v = std.fmt.bufPrint(buf, "v1,bad v1,{s}", .{sig}) catch unreachable;
    return .{
        .{ .name = "Webhook-Id", .value = "wh_1" },
        .{ .name = "webhook-timestamp", .value = "1750000000" },
        .{ .name = "webhook-signature", .value = v },
    };
}

test "verifySignature accepts a valid signature among several" {
    var sig_buf: [44]u8 = undefined;
    const sig = sign(&sig_buf, "test-secret-key-bytes", "wh_1", "1750000000", test_payload);
    var hbuf: [64]u8 = undefined;
    const headers = testHeaders(&hbuf, sig);
    try verifySignature(testing.io, test_payload, &headers, test_secret, .{ .now_s = 1750000100 });

    const ev = try unwrap(Event, testing.allocator, testing.io, test_payload, &headers, test_secret, .{ .now_s = 1750000100 });
    defer ev.deinit();
    try testing.expectEqualStrings("response.completed", ev.value.type);
    try testing.expectEqualStrings("resp_1", ev.value.data.object.get("id").?.string);
}

test "verifySignature rejects tampering, bad secrets, missing headers and stale timestamps" {
    var sig_buf: [44]u8 = undefined;
    const sig = sign(&sig_buf, "test-secret-key-bytes", "wh_1", "1750000000", test_payload);
    var hbuf: [64]u8 = undefined;
    const headers = testHeaders(&hbuf, sig);
    const now: Options = .{ .now_s = 1750000000 };

    try testing.expectError(error.InvalidWebhookSignature, verifySignature(testing.io, test_payload ++ " ", &headers, test_secret, now));
    try testing.expectError(error.InvalidWebhookSignature, verifySignature(testing.io, test_payload, &headers, "whsec_b3RoZXI=", now));
    try testing.expectError(error.InvalidWebhookSecret, verifySignature(testing.io, test_payload, &headers, "whsec_!!!", now));
    try testing.expectError(error.MissingWebhookSecret, verifySignature(testing.io, test_payload, &headers, "", now));
    try testing.expectError(error.MissingWebhookHeader, verifySignature(testing.io, test_payload, headers[1..], test_secret, now));
    try testing.expectError(error.WebhookTimestampTooOld, verifySignature(testing.io, test_payload, &headers, test_secret, .{ .now_s = 1750000301 }));
    try testing.expectError(error.WebhookTimestampTooNew, verifySignature(testing.io, test_payload, &headers, test_secret, .{ .now_s = 1749999699 }));
    // Exactly at the tolerance is still accepted, like openai-node.
    try verifySignature(testing.io, test_payload, &headers, test_secret, .{ .now_s = 1750000300 });

    const bad_ts = [_]std.http.Header{ headers[0], .{ .name = "webhook-timestamp", .value = "soon" }, headers[2] };
    try testing.expectError(error.InvalidWebhookTimestamp, verifySignature(testing.io, test_payload, &bad_ts, test_secret, now));
}

test "verifySignature accepts unpadded and URL-safe base64" {
    var sig_buf: [44]u8 = undefined;
    // base64("key-1") is "a2V5LTE=": try it without padding.
    const sig = sign(&sig_buf, "key-1", "wh_1", "1750000000", test_payload);
    var hbuf: [64]u8 = undefined;
    const unpadded_sig = std.mem.trimEnd(u8, sig, "=");
    const headers = testHeaders(&hbuf, unpadded_sig);
    try verifySignature(testing.io, test_payload, &headers, "whsec_a2V5LTE", .{ .now_s = 1750000000 });
    var url_sig: [44]u8 = undefined;
    for (sig, url_sig[0..sig.len]) |c, *o| o.* = switch (c) {
        '+' => '-',
        '/' => '_',
        else => c,
    };
    var hbuf2: [64]u8 = undefined;
    const headers2 = testHeaders(&hbuf2, url_sig[0..sig.len]);
    try verifySignature(testing.io, test_payload, &headers2, "whsec_a2V5LTE=", .{ .now_s = 1750000000 });
}

test "verifySignature uses raw bytes for secrets without whsec_" {
    var sig_buf: [44]u8 = undefined;
    const sig = sign(&sig_buf, "plain", "wh_1", "1750000000", test_payload);
    var hbuf: [64]u8 = undefined;
    const headers = testHeaders(&hbuf, sig);
    try verifySignature(testing.io, test_payload, &headers, "plain", .{ .now_s = 1750000000 });
}

test "verifySignature checks against the real clock by default" {
    var sig_buf: [44]u8 = undefined;
    const sig = sign(&sig_buf, "plain", "wh_1", "1750000000", test_payload);
    var hbuf: [64]u8 = undefined;
    const headers = testHeaders(&hbuf, sig);
    // 2025 timestamp is long past by now.
    try testing.expectError(error.WebhookTimestampTooOld, verifySignature(testing.io, test_payload, &headers, "plain", .{}));
}
