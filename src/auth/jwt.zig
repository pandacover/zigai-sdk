//! RS256 JWT signature checks against a JSON Web Key Set (JWKS).
//!
//! Used to verify OpenAI ID tokens. Only RS256 is accepted, which is the
//! only algorithm `https://auth.openai.com/.well-known/openid-configuration`
//! lists in `id_token_signing_alg_values_supported`.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const transport_mod = @import("../transport.zig");
const rsa = std.crypto.Certificate.rsa;
const b64 = std.base64.url_safe_no_pad;

/// OpenAI's published signing keys (the `jwks_uri` of auth.openai.com).
pub const openai_jwks_url = "https://auth.openai.com/.well-known/jwks.json";

pub const Error = error{
    /// Malformed token, wrong algorithm, or a bad signature.
    InvalidToken,
    /// No key in the set matches the token's `kid`, even after a refetch.
    UnknownKey,
    /// The key set could not be downloaded or parsed.
    KeyFetchFailed,
    ApiConnection,
    InvalidUrl,
    CertificateBundleLoadFailure,
} || Allocator.Error || Io.Cancelable;

/// One RSA public key. `n` and `e` are big-endian bytes.
pub const Key = struct {
    kid: []const u8,
    n: []const u8,
    e: []const u8,
};

/// A parsed key set. Keeps only RSA signing keys usable with RS256.
pub const KeySet = struct {
    arena: std.heap.ArenaAllocator,
    keys: []const Key,

    pub fn parse(gpa: Allocator, json: []const u8) (Allocator.Error || error{InvalidKeySet})!KeySet {
        const Jwk = struct {
            kty: []const u8,
            kid: ?[]const u8 = null,
            use: ?[]const u8 = null,
            alg: ?[]const u8 = null,
            n: ?[]const u8 = null,
            e: ?[]const u8 = null,
        };
        var arena: std.heap.ArenaAllocator = .init(gpa);
        errdefer arena.deinit();
        const a = arena.allocator();
        const doc = std.json.parseFromSliceLeaky(struct { keys: []const Jwk }, a, json, .{
            .ignore_unknown_fields = true,
            .allocate = .alloc_always,
        }) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            else => return error.InvalidKeySet,
        };
        var keys: std.ArrayList(Key) = .empty;
        for (doc.keys) |k| {
            if (!std.mem.eql(u8, k.kty, "RSA")) continue;
            if (k.use) |u| if (!std.mem.eql(u8, u, "sig")) continue;
            if (k.alg) |alg| if (!std.mem.eql(u8, alg, "RS256")) continue;
            const kid = k.kid orelse continue;
            const n = decodeAlloc(a, k.n orelse continue) catch |err| switch (err) {
                error.OutOfMemory => return error.OutOfMemory,
                else => continue,
            };
            const e = decodeAlloc(a, k.e orelse continue) catch |err| switch (err) {
                error.OutOfMemory => return error.OutOfMemory,
                else => continue,
            };
            try keys.append(a, .{
                .kid = kid,
                .n = std.mem.trimStart(u8, n, &.{0}),
                .e = std.mem.trimStart(u8, e, &.{0}),
            });
        }
        return .{ .arena = arena, .keys = keys.items };
    }

    pub fn deinit(self: *KeySet) void {
        self.arena.deinit();
        self.* = undefined;
    }

    pub fn find(self: *const KeySet, kid: []const u8) ?Key {
        for (self.keys) |k| {
            if (std.mem.eql(u8, k.kid, kid)) return k;
        }
        return null;
    }
};

fn decodeAlloc(a: Allocator, s: []const u8) (Allocator.Error || error{InvalidEncoding})![]u8 {
    const trimmed = std.mem.trimEnd(u8, s, "=");
    const len = b64.Decoder.calcSizeForSlice(trimmed) catch return error.InvalidEncoding;
    const out = try a.alloc(u8, len);
    b64.Decoder.decode(out, trimmed) catch return error.InvalidEncoding;
    return out;
}

/// Checks `token`'s RS256 signature with the matching key from `keys`.
/// Does not look at the claims.
pub fn verifySignature(token: []const u8, keys: *const KeySet) error{ InvalidToken, UnknownKey }!void {
    const header_b64, const rest = std.mem.cutScalar(u8, token, '.') orelse return error.InvalidToken;
    const payload_end = std.mem.findScalar(u8, rest, '.') orelse return error.InvalidToken;
    const signing_input = token[0 .. header_b64.len + 1 + payload_end];
    const sig_b64 = rest[payload_end + 1 ..];

    var header_buf: [1024]u8 = undefined;
    const header_len = b64.Decoder.calcSizeForSlice(header_b64) catch return error.InvalidToken;
    if (header_len > header_buf.len) return error.InvalidToken;
    b64.Decoder.decode(header_buf[0..header_len], header_b64) catch return error.InvalidToken;
    var fba_buf: [2048]u8 = undefined;
    var fba: std.heap.FixedBufferAllocator = .init(&fba_buf);
    const header = std.json.parseFromSliceLeaky(struct { alg: []const u8, kid: ?[]const u8 = null }, fba.allocator(), header_buf[0..header_len], .{
        .ignore_unknown_fields = true,
    }) catch return error.InvalidToken;
    // Pin the algorithm: never trust "none" or HMAC from the token itself.
    if (!std.mem.eql(u8, header.alg, "RS256")) return error.InvalidToken;
    const key = keys.find(header.kid orelse return error.InvalidToken) orelse return error.UnknownKey;

    var sig_buf: [512]u8 = undefined;
    const sig_len = b64.Decoder.calcSizeForSlice(sig_b64) catch return error.InvalidToken;
    if (sig_len > sig_buf.len) return error.InvalidToken;
    b64.Decoder.decode(sig_buf[0..sig_len], sig_b64) catch return error.InvalidToken;
    if (sig_len != key.n.len) return error.InvalidToken;

    switch (key.n.len) {
        inline 256, 384, 512 => |len| {
            const pk = rsa.PublicKey.fromBytes(key.e, key.n) catch return error.InvalidToken;
            rsa.PKCS1v1_5Signature.verify(len, sig_buf[0..len], signing_input, pk, std.crypto.hash.sha2.Sha256) catch
                return error.InvalidToken;
        },
        // Keys under 2048 bits are not accepted.
        else => return error.InvalidToken,
    }
}

/// Downloads and caches a key set, and refetches it when a token names an
/// unknown `kid` (keys rotate). Not thread safe; guard it with a lock.
pub const KeyCache = struct {
    gpa: Allocator,
    transport: transport_mod.Transport,
    url: []const u8,
    keys: ?KeySet = null,
    /// Monotonic ms of the last fetch, to limit refetches on unknown keys.
    fetched_at_ms: ?i64 = null,
    /// Least time between two fetches triggered by an unknown `kid`.
    min_refetch_ms: i64 = 60 * 1000,

    pub fn init(gpa: Allocator, t: transport_mod.Transport, url: []const u8) KeyCache {
        return .{ .gpa = gpa, .transport = t, .url = url };
    }

    pub fn deinit(self: *KeyCache) void {
        if (self.keys) |*k| k.deinit();
        self.* = undefined;
    }

    /// Verifies the token's signature, fetching keys as needed.
    pub fn verify(self: *KeyCache, io: Io, token: []const u8) Error!void {
        if (self.keys == null) try self.fetch(io);
        verifySignature(token, &self.keys.?) catch |err| switch (err) {
            error.InvalidToken => return error.InvalidToken,
            error.UnknownKey => {
                const now = Io.Timestamp.now(io, .awake).toMilliseconds();
                if (self.fetched_at_ms) |t| if (now - t < self.min_refetch_ms) return error.UnknownKey;
                try self.fetch(io);
                return verifySignature(token, &self.keys.?);
            },
        };
    }

    fn fetch(self: *KeyCache, io: Io) Error!void {
        const res = try self.transport.send(.{
            .method = .GET,
            .url = self.url,
            .headers = &.{.{ .name = "Accept", .value = "application/json" }},
        });
        defer res.close();
        const body = res.readAll(self.gpa, 1024 * 1024) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            error.ReadFailed => return error.ApiConnection,
            error.StreamTooLong => return error.KeyFetchFailed,
        };
        defer self.gpa.free(body);
        if (res.status != 200) return error.KeyFetchFailed;
        const keys = KeySet.parse(self.gpa, body) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            error.InvalidKeySet => return error.KeyFetchFailed,
        };
        if (self.keys) |*old| old.deinit();
        self.keys = keys;
        self.fetched_at_ms = Io.Timestamp.now(io, .awake).toMilliseconds();
    }
};

// Tests

const testing = std.testing;
const fx = @import("test_fixtures.zig");

test "verifySignature accepts a good RS256 token" {
    var ks = try KeySet.parse(testing.allocator, fx.jwks);
    defer ks.deinit();
    // The EC key is skipped.
    try testing.expectEqual(@as(usize, 1), ks.keys.len);
    try verifySignature(fx.x_ok, &ks);
}

test "verifySignature rejects forged and malformed tokens" {
    var ks = try KeySet.parse(testing.allocator, fx.jwks);
    defer ks.deinit();
    try testing.expectError(error.InvalidToken, verifySignature(fx.bad_key, &ks));
    try testing.expectError(error.InvalidToken, verifySignature(fx.bad_tampered, &ks));
    try testing.expectError(error.InvalidToken, verifySignature(fx.bad_alg, &ks));
    try testing.expectError(error.InvalidToken, verifySignature(fx.bad_none, &ks));
    try testing.expectError(error.UnknownKey, verifySignature(fx.unknown_kid, &ks));
    try testing.expectError(error.InvalidToken, verifySignature("abc", &ks));
    try testing.expectError(error.InvalidToken, verifySignature("a.b.c", &ks));
}

test "KeyCache fetches once and refetches on an unknown kid" {
    var mock: transport_mod.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = fx.jwks });
    try mock.reply(.{ .body = fx.jwks_rotated });
    var cache: KeyCache = .init(testing.allocator, mock.transport(), openai_jwks_url);
    cache.min_refetch_ms = 0;
    defer cache.deinit();

    try cache.verify(testing.io, fx.x_ok);
    try cache.verify(testing.io, fx.x_ok);
    try testing.expectEqual(@as(usize, 1), mock.requests.items.len);
    try testing.expectEqualStrings(openai_jwks_url, mock.requests.items[0].url);
    // Rotated key: one refetch, then it verifies.
    try cache.verify(testing.io, fx.unknown_kid);
    try testing.expectEqual(@as(usize, 2), mock.requests.items.len);
}

test "KeyCache limits refetches and reports fetch failures" {
    var mock: transport_mod.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = fx.jwks });
    try mock.reply(.{ .status = 500 });
    var cache: KeyCache = .init(testing.allocator, mock.transport(), openai_jwks_url);
    defer cache.deinit();
    try cache.verify(testing.io, fx.x_ok);
    // Within min_refetch_ms, an unknown kid does not trigger a fetch.
    try testing.expectError(error.UnknownKey, cache.verify(testing.io, fx.unknown_kid));
    try testing.expectEqual(@as(usize, 1), mock.requests.items.len);

    var cache2: KeyCache = .init(testing.allocator, mock.transport(), openai_jwks_url);
    defer cache2.deinit();
    try testing.expectError(error.KeyFetchFailed, cache2.verify(testing.io, fx.x_ok));
}
