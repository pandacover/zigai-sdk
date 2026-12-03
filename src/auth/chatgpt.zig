//! "Sign in with ChatGPT" using OpenAI's open-source token sharing flow.
//!
//! Lets a user run requests on their own ChatGPT plan. The flow is OAuth 2
//! authorization code with PKCE over a loopback redirect:
//!
//! 1. `CallbackServer.listen` on 127.0.0.1 (port 1455 for a first sign-in).
//! 2. `SignIn.init` builds the authorize URL. The first time, `client_id` is
//!    `dynamic_agent_client` and OpenAI issues the app its own `oaiapp_` id.
//! 3. Open `sign_in.url` in a browser, then `server.wait` for the redirect.
//! 4. `sign_in.exchange` trades the code for tokens, verifies the ID token
//!    against OpenAI's JWKS, and checks the `chatgpt.tokens.use.direct` scope.
//! 5. Save the credentials (the issued client id included) and wrap them in
//!    a `Session`, which plugs into `Client` as an `api_key_provider` and
//!    refreshes the access token when it is about to expire.
//!
//! Docs: https://developers.openai.com/siwc/token-sharing-open-source/sign-in
//!
//! This module never uses another app's client id. Each app registers its
//! own through `dynamic_agent_client`.

const std = @import("std");
const builtin = @import("builtin");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const transport_mod = @import("../transport.zig");
const Client = @import("../Client.zig");
pub const jwt = @import("jwt.zig");

pub const auth_base_url = "https://auth.openai.com";
pub const authorize_endpoint = auth_base_url ++ "/api/accounts/authorize";
pub const token_endpoint = auth_base_url ++ "/api/accounts/oauth/token";
pub const issuer = auth_base_url;

/// Client id used only to start registration. Never sent to the token endpoint.
pub const dynamic_client_id = "dynamic_agent_client";
/// The scope that allows inference on the user's ChatGPT plan.
pub const plan_scope = "chatgpt.tokens.use.direct";
pub const default_scope = "openid profile email offline_access resource.invoke " ++ plan_scope;
pub const resource = "https://api.openai.com/v1";
/// Port used for the first registration. Later sign-ins may change only the port.
pub const default_port: u16 = 1455;
pub const callback_path = "/auth/callback";

pub const Error = error{
    /// The callback `state` did not match. Possible CSRF; do not continue.
    StateMismatch,
    /// The user declined, or plan use is not enabled for them.
    AccessDenied,
    /// The authorize server returned another OAuth error.
    AuthorizationFailed,
    /// The callback had no `code`.
    InvalidCallback,
    /// A first registration returned no issued client id.
    RegistrationIncomplete,
    /// The callback named a different client id than the one in use.
    ClientIdMismatch,
    /// The code or refresh token is no longer usable. Sign in again with
    /// the saved client id.
    ReauthRequired,
    /// The client id was rejected. Check the app's registration.
    InvalidClient,
    /// The token endpoint failed in another way.
    TokenRequestFailed,
    /// The token response was malformed, or the ID token failed
    /// verification (signature, issuer, audience, expiry or nonce).
    InvalidTokenResponse,
    /// The ID token belongs to a different account than expected.
    AccountMismatch,
    /// OpenAI's signing keys could not be downloaded.
    KeyFetchFailed,
    /// Refreshed credentials could not be saved. The new token still works,
    /// but the rotated refresh token exists only in memory.
    CredentialsNotSaved,
    /// The grant lacks `chatgpt.tokens.use.direct`, so plan usage is off.
    PlanUsageNotGranted,
    /// No connection to the auth server.
    ApiConnection,
    InvalidUrl,
    CertificateBundleLoadFailure,
} || Allocator.Error || Io.Cancelable;

// Random values and PKCE

/// 32 random bytes as unpadded base64url (43 chars), as RFC 7636 suggests.
pub const RandomToken = [43]u8;

pub fn randomToken(io: Io) RandomToken {
    var raw: [32]u8 = undefined;
    io.random(&raw);
    var out: RandomToken = undefined;
    _ = std.base64.url_safe_no_pad.Encoder.encode(&out, &raw);
    return out;
}

/// `code_challenge` for `code_challenge_method=S256`.
pub fn codeChallenge(verifier: []const u8) RandomToken {
    var digest: [32]u8 = undefined;
    std.crypto.hash.sha2.Sha256.hash(verifier, &digest, .{});
    var out: RandomToken = undefined;
    _ = std.base64.url_safe_no_pad.Encoder.encode(&out, &digest);
    return out;
}

/// A new `ext_agent_host_id` in `urn:uuid:` form. Generate it once per host,
/// store it next to the app's other files, and reuse it.
pub fn newHostId(io: Io) [45]u8 {
    var b: [16]u8 = undefined;
    io.random(&b);
    b[6] = (b[6] & 0x0f) | 0x40; // version 4
    b[8] = (b[8] & 0x3f) | 0x80; // RFC 4122 variant
    var out: [45]u8 = undefined;
    const hex = std.fmt.bytesToHex(b, .lower);
    _ = std.fmt.bufPrint(&out, "urn:uuid:{s}-{s}-{s}-{s}-{s}", .{
        hex[0..8], hex[8..12], hex[12..16], hex[16..20], hex[20..32],
    }) catch unreachable;
    return out;
}

// URL encoding

fn isUnreserved(c: u8) bool {
    return std.ascii.isAlphanumeric(c) or c == '-' or c == '.' or c == '_' or c == '~';
}

fn appendEncoded(gpa: Allocator, out: *std.ArrayList(u8), s: []const u8) Allocator.Error!void {
    for (s) |c| {
        if (isUnreserved(c)) {
            try out.append(gpa, c);
        } else {
            try out.print(gpa, "%{X:0>2}", .{c});
        }
    }
}

const Param = struct { []const u8, ?[]const u8 };

/// Encodes `k=v&...` for a query string or form body, skipping null values.
fn encodeParams(gpa: Allocator, params: []const Param) Allocator.Error![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    for (params) |p| {
        const value = p[1] orelse continue;
        if (out.items.len != 0) try out.append(gpa, '&');
        try appendEncoded(gpa, &out, p[0]);
        try out.append(gpa, '=');
        try appendEncoded(gpa, &out, value);
    }
    return out.toOwnedSlice(gpa);
}

/// Decodes `+` and `%XX` into a new buffer.
fn decodeComponent(gpa: Allocator, s: []const u8) Allocator.Error![]u8 {
    const buf = try gpa.dupe(u8, s);
    for (buf) |*c| {
        if (c.* == '+') c.* = ' ';
    }
    defer gpa.free(buf);
    return gpa.dupe(u8, std.Uri.percentDecodeInPlace(buf));
}

/// Looks up a query parameter and decodes it. Caller owns the result.
pub fn queryParam(gpa: Allocator, query: []const u8, name: []const u8) Allocator.Error!?[]u8 {
    var it = std.mem.splitScalar(u8, query, '&');
    while (it.next()) |pair| {
        const k, const v = std.mem.cutScalar(u8, pair, '=') orelse .{ pair, "" };
        const key = try decodeComponent(gpa, k);
        defer gpa.free(key);
        if (std.mem.eql(u8, key, name)) return try decodeComponent(gpa, v);
    }
    return null;
}

/// True when the space separated `scopes` list contains `scope`.
pub fn hasScope(scopes: []const u8, scope: []const u8) bool {
    var it = std.mem.tokenizeScalar(u8, scopes, ' ');
    while (it.next()) |s| {
        if (std.mem.eql(u8, s, scope)) return true;
    }
    return false;
}

// Credentials

/// A signed-in account. Owns its strings; call `deinit`.
///
/// Persist it with `save` and `load` (or `toJson` and `fromJson`). Store one
/// file per issued client id and account, write it atomically, use 0600
/// permissions on Unix, and never log or commit it.
pub const Credentials = struct {
    /// The issued `oaiapp_` client id. Reuse it for every later sign-in,
    /// even after the tokens are cleared.
    client_id: []const u8,
    access_token: []const u8,
    refresh_token: ?[]const u8 = null,
    id_token: ?[]const u8 = null,
    /// Space separated scopes granted.
    scope: []const u8,
    /// Unix seconds when `access_token` expires.
    expires_at: i64,
    /// Verified `sub` of the ID token: the account identity.
    subject: ?[]const u8 = null,
    email: ?[]const u8 = null,

    /// Frees all strings, zeroing the tokens first.
    pub fn deinit(self: *Credentials, gpa: Allocator) void {
        gpa.free(self.client_id);
        freeSecret(gpa, self.access_token);
        if (self.refresh_token) |s| freeSecret(gpa, s);
        if (self.id_token) |s| freeSecret(gpa, s);
        gpa.free(self.scope);
        if (self.subject) |s| gpa.free(s);
        if (self.email) |s| gpa.free(s);
        self.* = undefined;
    }

    /// True when the grant includes `chatgpt.tokens.use.direct`. Without it
    /// the sign-in is valid but must not be used for inference.
    pub fn planUsageEnabled(self: *const Credentials) bool {
        return hasScope(self.scope, plan_scope);
    }

    pub fn toJson(self: *const Credentials, gpa: Allocator) Allocator.Error![]u8 {
        return std.json.Stringify.valueAlloc(gpa, self.*, .{ .emit_null_optional_fields = false });
    }

    pub fn fromJson(gpa: Allocator, json: []const u8) (Allocator.Error || error{InvalidCredentials})!Credentials {
        const parsed = std.json.parseFromSlice(Credentials, gpa, json, .{ .ignore_unknown_fields = true }) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            else => return error.InvalidCredentials,
        };
        defer parsed.deinit();
        return dupe(gpa, parsed.value);
    }

    /// Writes the credentials to `sub_path` atomically, readable only by
    /// the owner on Unix (0600).
    pub fn save(self: *const Credentials, gpa: Allocator, io: Io, dir: Io.Dir, sub_path: []const u8) !void {
        const json = try self.toJson(gpa);
        defer freeSecret(gpa, json);
        var af = try dir.createFileAtomic(io, sub_path, .{ .permissions = private_file, .replace = true });
        defer af.deinit(io);
        try af.file.writeStreamingAll(io, json);
        try af.replace(io);
    }

    /// Reads credentials written by `save`. Returns `error.FileNotFound`
    /// when there are none, and `error.InvalidCredentials` for a bad file.
    pub fn load(gpa: Allocator, io: Io, dir: Io.Dir, sub_path: []const u8) !Credentials {
        const json = try dir.readFileAlloc(io, sub_path, gpa, .limited(1024 * 1024));
        defer freeSecret(gpa, json);
        return fromJson(gpa, json);
    }

    pub fn dupe(gpa: Allocator, c: Credentials) Allocator.Error!Credentials {
        var out: Credentials = .{ .client_id = "", .access_token = "", .scope = "", .expires_at = c.expires_at };
        // Fill one field at a time so errdefer frees only what was copied.
        out.client_id = try gpa.dupe(u8, c.client_id);
        errdefer gpa.free(out.client_id);
        out.access_token = try gpa.dupe(u8, c.access_token);
        errdefer freeSecret(gpa, out.access_token);
        out.scope = try gpa.dupe(u8, c.scope);
        errdefer gpa.free(out.scope);
        out.refresh_token = try dupeOpt(gpa, c.refresh_token);
        errdefer if (out.refresh_token) |s| freeSecret(gpa, s);
        out.id_token = try dupeOpt(gpa, c.id_token);
        errdefer if (out.id_token) |s| freeSecret(gpa, s);
        out.subject = try dupeOpt(gpa, c.subject);
        errdefer if (out.subject) |s| gpa.free(s);
        out.email = try dupeOpt(gpa, c.email);
        return out;
    }
};

/// 0600 on POSIX. A target without `fromMode` fails to compile rather than
/// silently writing a world-readable file. Windows and WASI have no mode bits.
const private_file: Io.File.Permissions = switch (builtin.os.tag) {
    .windows, .wasi => .default_file,
    else => .fromMode(0o600),
};

fn dupeOpt(gpa: Allocator, s: ?[]const u8) Allocator.Error!?[]const u8 {
    return if (s) |v| try gpa.dupe(u8, v) else null;
}

fn freeSecret(gpa: Allocator, s: []const u8) void {
    std.crypto.secureZero(u8, @constCast(s));
    gpa.free(s);
}

/// Seconds a token response says the access token lives, clamped to
/// 0 to 1 day so a bad value cannot overflow or produce a stale expiry.
fn lifetime(expires_in: ?i64) i64 {
    return std.math.clamp(expires_in orelse 3600, 0, 24 * 60 * 60);
}

// Sign-in

pub const SignInOptions = struct {
    /// The saved issued client id. Null only for the very first sign-in on
    /// this host, which registers the app through `dynamic_agent_client`.
    client_id: ?[]const u8 = null,
    /// Your app's name. Sent only when registering.
    app_name: ?[]const u8 = null,
    /// Stable per-host id from `newHostId`. Required.
    host_id: []const u8,
    /// Loopback port the `CallbackServer` listens on. Use 1455 when registering.
    port: u16 = default_port,
    scope: []const u8 = default_scope,
    /// Account email, for reauthorization.
    login_hint: ?[]const u8 = null,
    /// Previous ID token, for reauthorization.
    id_token_hint: ?[]const u8 = null,
    /// OAuth `prompt`, such as "consent" to re-ask for plan access after a
    /// user declined. Do not force consent on every sign-in.
    prompt: ?[]const u8 = null,
    authorize_url: []const u8 = authorize_endpoint,
};

/// The result of a successful redirect.
pub const Callback = struct {
    code: []const u8,
    /// The client id to use from now on (issued on registration).
    client_id: []const u8,
    scope: ?[]const u8,

    pub fn deinit(self: *Callback, gpa: Allocator) void {
        freeSecret(gpa, self.code);
        gpa.free(self.client_id);
        if (self.scope) |s| gpa.free(s);
        self.* = undefined;
    }
};

/// One sign-in attempt. Holds the fresh state, nonce and PKCE verifier.
pub const SignIn = struct {
    gpa: Allocator,
    /// The client id sent to /authorize (`dynamic_agent_client` when registering).
    client_id: []const u8,
    registering: bool,
    redirect_uri: []const u8,
    state: RandomToken,
    nonce: RandomToken,
    code_verifier: RandomToken,
    /// Open this in the user's browser after the callback server is listening.
    url: []const u8,

    pub fn init(gpa: Allocator, io: Io, options: SignInOptions) Allocator.Error!SignIn {
        return initWithRandom(gpa, options, randomToken(io), randomToken(io), randomToken(io));
    }

    fn initWithRandom(gpa: Allocator, options: SignInOptions, state: RandomToken, nonce: RandomToken, verifier: RandomToken) Allocator.Error!SignIn {
        const registering = options.client_id == null;
        const client_id = try gpa.dupe(u8, options.client_id orelse dynamic_client_id);
        errdefer gpa.free(client_id);
        const redirect_uri = try std.fmt.allocPrint(gpa, "http://127.0.0.1:{d}" ++ callback_path, .{options.port});
        errdefer gpa.free(redirect_uri);
        const challenge = codeChallenge(&verifier);
        const query = try encodeParams(gpa, &.{
            .{ "response_type", "code" },
            .{ "client_id", client_id },
            .{ "redirect_uri", redirect_uri },
            .{ "scope", options.scope },
            .{ "resource", resource },
            .{ "state", &state },
            .{ "nonce", &nonce },
            .{ "code_challenge", &challenge },
            .{ "code_challenge_method", "S256" },
            .{ "ext_agent_host_id", options.host_id },
            .{ "agent_name_hint", if (registering) options.app_name else null },
            .{ "login_hint", options.login_hint },
            .{ "id_token_hint", options.id_token_hint },
            .{ "prompt", options.prompt },
        });
        defer gpa.free(query);
        const url = try std.fmt.allocPrint(gpa, "{s}?{s}", .{ options.authorize_url, query });
        return .{
            .gpa = gpa,
            .client_id = client_id,
            .registering = registering,
            .redirect_uri = redirect_uri,
            .state = state,
            .nonce = nonce,
            .code_verifier = verifier,
            .url = url,
        };
    }

    pub fn deinit(self: *SignIn) void {
        self.gpa.free(self.client_id);
        self.gpa.free(self.redirect_uri);
        self.gpa.free(self.url);
        self.* = undefined;
    }

    /// Validates the redirect's query string (the part after `?`).
    pub fn handleCallback(self: *const SignIn, query: []const u8) Error!Callback {
        const gpa = self.gpa;
        const state = try queryParam(gpa, query, "state");
        defer if (state) |s| gpa.free(s);
        const st = state orelse return error.StateMismatch;
        if (st.len != self.state.len or !std.crypto.timing_safe.eql(RandomToken, st[0..self.state.len].*, self.state))
            return error.StateMismatch;

        if (try queryParam(gpa, query, "error")) |err| {
            defer gpa.free(err);
            return if (std.mem.eql(u8, err, "access_denied")) error.AccessDenied else error.AuthorizationFailed;
        }

        const code = (try queryParam(gpa, query, "code")) orelse return error.InvalidCallback;
        errdefer freeSecret(gpa, code);
        if (code.len == 0) return error.InvalidCallback;
        const scope = try queryParam(gpa, query, "scope");
        errdefer if (scope) |sc| gpa.free(sc);

        const returned = try queryParam(gpa, query, "client_id");
        errdefer if (returned) |r| gpa.free(r);
        // Nothing below may fail after `returned` is handed on, except the
        // dupe in the last branch, where `returned` is null.
        const client_id: []u8 = if (self.registering) blk: {
            // A new registration must come back with the app's own id.
            const id = returned orelse return error.RegistrationIncomplete;
            if (id.len == 0 or std.mem.eql(u8, id, dynamic_client_id)) return error.RegistrationIncomplete;
            break :blk id;
        } else blk: {
            // Reauthorization may omit it, but must not switch apps.
            if (returned) |id| {
                if (!std.mem.eql(u8, id, self.client_id)) return error.ClientIdMismatch;
                break :blk id;
            }
            break :blk try gpa.dupe(u8, self.client_id);
        };
        return .{ .code = code, .client_id = client_id, .scope = scope };
    }

    /// Exchanges the code for tokens and verifies the ID token (signature
    /// against OpenAI's JWKS, `iss`, `aud`, `exp`, `nonce`).
    ///
    /// Returns `error.PlanUsageNotGranted` when the grant lacks
    /// `chatgpt.tokens.use.direct`; pass `.require_plan_scope = false` to
    /// keep such an identity-only sign-in. When reauthorizing, pass the saved
    /// `subject` as `.expected_subject` so a different account is refused.
    pub fn exchange(self: *const SignIn, io: Io, t: transport_mod.Transport, callback: *const Callback, options: ExchangeOptions) Error!Credentials {
        const gpa = self.gpa;
        const body = try encodeParams(gpa, &.{
            .{ "grant_type", "authorization_code" },
            .{ "client_id", callback.client_id },
            .{ "code", callback.code },
            .{ "code_verifier", &self.code_verifier },
            .{ "redirect_uri", self.redirect_uri },
            .{ "resource", resource },
        });
        defer freeSecret(gpa, body);

        var parsed = try tokenRequest(gpa, t, options.token_url, body);
        defer parsed.deinit();
        const tok = parsed.value;
        const id_token = tok.id_token orelse return error.InvalidTokenResponse;

        var own_keys: jwt.KeyCache = .init(gpa, t, options.jwks_url);
        defer own_keys.deinit();
        const keys = options.keys orelse &own_keys;

        const now = Io.Timestamp.now(io, .real).toSeconds();
        var claims = try verifyIdToken(gpa, io, keys, id_token, .{
            .client_id = callback.client_id,
            .nonce = &self.nonce,
            .subject = options.expected_subject,
        }, now);
        defer claims.deinit();

        const scope = tok.scope orelse callback.scope orelse "";
        if (options.require_plan_scope and !hasScope(scope, plan_scope)) return error.PlanUsageNotGranted;

        return Credentials.dupe(gpa, .{
            .client_id = callback.client_id,
            .access_token = tok.access_token,
            .refresh_token = tok.refresh_token,
            .id_token = id_token,
            .scope = scope,
            .expires_at = now + lifetime(tok.expires_in),
            .subject = claims.value.sub,
            .email = claims.value.email,
        });
    }
};

pub const ExchangeOptions = struct {
    token_url: []const u8 = token_endpoint,
    jwks_url: []const u8 = jwt.openai_jwks_url,
    /// A shared key cache. Null fetches the key set for this exchange.
    keys: ?*jwt.KeyCache = null,
    require_plan_scope: bool = true,
    /// When reauthorizing, the saved account's `subject`. A token for any
    /// other account fails with `error.AccountMismatch`.
    expected_subject: ?[]const u8 = null,
};

const TokenResponse = struct {
    access_token: []const u8,
    refresh_token: ?[]const u8 = null,
    id_token: ?[]const u8 = null,
    token_type: ?[]const u8 = null,
    expires_in: ?i64 = null,
    scope: ?[]const u8 = null,
};

const OAuthError = struct {
    @"error": ?[]const u8 = null,
};

fn tokenRequest(gpa: Allocator, t: transport_mod.Transport, url: []const u8, body: []const u8) Error!std.json.Parsed(TokenResponse) {
    const res = try t.send(.{
        .method = .POST,
        .url = url,
        .headers = &.{
            .{ .name = "Content-Type", .value = "application/x-www-form-urlencoded" },
            .{ .name = "Accept", .value = "application/json" },
            .{ .name = "User-Agent", .value = "zigai-sdk/" ++ Client.version },
        },
        .body = body,
    });
    defer res.close();
    const bytes = res.readAll(gpa, 1024 * 1024) catch |err| switch (err) {
        error.OutOfMemory => return error.OutOfMemory,
        error.ReadFailed => return error.ApiConnection,
        error.StreamTooLong => return error.InvalidTokenResponse,
    };
    defer freeSecret(gpa, bytes);

    if (res.status < 200 or res.status >= 300) {
        const p = std.json.parseFromSlice(OAuthError, gpa, bytes, .{ .ignore_unknown_fields = true }) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            else => return error.TokenRequestFailed,
        };
        defer p.deinit();
        return oauthError(p.value.@"error" orelse "");
    }

    return std.json.parseFromSlice(TokenResponse, gpa, bytes, .{
        .ignore_unknown_fields = true,
        .allocate = .alloc_always,
    }) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        else => error.InvalidTokenResponse,
    };
}

/// Codes after which the refresh token (or code) can never work again.
const terminal_codes = [_][]const u8{
    "invalid_grant",         "invalid_refresh_token",     "token_expired",
    "refresh_token_expired", "refresh_token_invalidated", "refresh_token_reused",
};

fn oauthError(code: []const u8) Error {
    if (std.mem.eql(u8, code, "invalid_client")) return error.InvalidClient;
    for (terminal_codes) |c| {
        if (std.mem.eql(u8, code, c)) return error.ReauthRequired;
    }
    return error.TokenRequestFailed;
}

/// Errors after which the credentials can never work again without a new
/// sign-in or a configuration fix. Anything else is worth retrying later.
pub fn isTerminal(err: Error) bool {
    return switch (err) {
        error.ReauthRequired, error.InvalidClient, error.AccountMismatch => true,
        else => false,
    };
}

// ID token

pub const IdClaims = struct {
    iss: []const u8,
    aud: std.json.Value,
    sub: []const u8,
    exp: i64,
    nonce: ?[]const u8 = null,
    email: ?[]const u8 = null,
};

pub const IdTokenExpect = struct {
    /// Must appear in `aud`.
    client_id: []const u8,
    /// Must equal the `nonce` claim. Null for tokens from a refresh.
    nonce: ?[]const u8 = null,
    /// When set, `sub` must equal it, else `error.AccountMismatch`.
    subject: ?[]const u8 = null,
};

/// Fully verifies an ID token: RS256 signature against `keys`, then `iss`,
/// `aud`, `exp`, `nonce` and optionally `sub`. Caller must `deinit` the result.
pub fn verifyIdToken(gpa: Allocator, io: Io, keys: *jwt.KeyCache, id_token: []const u8, expect: IdTokenExpect, now: i64) Error!std.json.Parsed(IdClaims) {
    keys.verify(io, id_token) catch |err| switch (err) {
        error.InvalidToken, error.UnknownKey => return error.InvalidTokenResponse,
        error.KeyFetchFailed => return error.KeyFetchFailed,
        error.ApiConnection => return error.ApiConnection,
        error.InvalidUrl => return error.InvalidUrl,
        error.CertificateBundleLoadFailure => return error.CertificateBundleLoadFailure,
        error.OutOfMemory => return error.OutOfMemory,
        error.Canceled => return error.Canceled,
    };
    const parsed = try decodeClaimsUnverified(gpa, id_token);
    errdefer parsed.deinit();
    const c = parsed.value;

    if (!std.mem.eql(u8, c.iss, issuer)) return error.InvalidTokenResponse;
    if (c.exp <= now) return error.InvalidTokenResponse;
    if (expect.nonce) |n| {
        if (c.nonce == null or !std.mem.eql(u8, c.nonce.?, n)) return error.InvalidTokenResponse;
    }
    const aud_ok = switch (c.aud) {
        .string => |s| std.mem.eql(u8, s, expect.client_id),
        .array => |a| for (a.items) |item| {
            if (item == .string and std.mem.eql(u8, item.string, expect.client_id)) break true;
        } else false,
        else => false,
    };
    if (!aud_ok) return error.InvalidTokenResponse;
    if (expect.subject) |s| {
        if (!std.mem.eql(u8, c.sub, s)) return error.AccountMismatch;
    }
    return parsed;
}

/// Decodes the payload only. Never use the result without the signature
/// check in `verifyIdToken`.
fn decodeClaimsUnverified(gpa: Allocator, id_token: []const u8) Error!std.json.Parsed(IdClaims) {
    var parts = std.mem.splitScalar(u8, id_token, '.');
    _ = parts.next();
    const payload_b64 = parts.next() orelse return error.InvalidTokenResponse;
    if (parts.next() == null) return error.InvalidTokenResponse;

    const dec = std.base64.url_safe_no_pad.Decoder;
    const trimmed = std.mem.trimEnd(u8, payload_b64, "=");
    const len = dec.calcSizeForSlice(trimmed) catch return error.InvalidTokenResponse;
    const payload = try gpa.alloc(u8, len);
    defer gpa.free(payload);
    dec.decode(payload, trimmed) catch return error.InvalidTokenResponse;

    return std.json.parseFromSlice(IdClaims, gpa, payload, .{
        .ignore_unknown_fields = true,
        .allocate = .alloc_always,
    }) catch |err| switch (err) {
        error.OutOfMemory => return error.OutOfMemory,
        else => return error.InvalidTokenResponse,
    };
}

// Refresh

pub const RefreshOptions = struct {
    token_url: []const u8 = token_endpoint,
    jwks_url: []const u8 = jwt.openai_jwks_url,
    /// A shared key cache, used when the refresh returns a new ID token.
    keys: ?*jwt.KeyCache = null,
};

/// Refreshes `creds` in place. Replaces the access token, expiry, scope and
/// the rotated refresh token together. A new ID token is verified and must
/// belong to the same account (`error.AccountMismatch` otherwise).
///
/// On an `isTerminal` error the tokens are dead: sign in again with
/// `creds.client_id`. Other errors (network, 5xx) leave `creds` untouched
/// and usable for a later retry.
pub fn refresh(gpa: Allocator, io: Io, t: transport_mod.Transport, creds: *Credentials, options: RefreshOptions) Error!void {
    const refresh_token = creds.refresh_token orelse return error.ReauthRequired;
    // Scope is left out so the existing grant is kept.
    const body = try encodeParams(gpa, &.{
        .{ "grant_type", "refresh_token" },
        .{ "client_id", creds.client_id },
        .{ "refresh_token", refresh_token },
        .{ "resource", resource },
    });
    defer freeSecret(gpa, body);

    var parsed = try tokenRequest(gpa, t, options.token_url, body);
    defer parsed.deinit();
    const tok = parsed.value;
    const now = Io.Timestamp.now(io, .real).toSeconds();

    if (tok.id_token) |idt| {
        var own_keys: jwt.KeyCache = .init(gpa, t, options.jwks_url);
        defer own_keys.deinit();
        var claims = try verifyIdToken(gpa, io, options.keys orelse &own_keys, idt, .{
            .client_id = creds.client_id,
            .subject = creds.subject,
        }, now);
        claims.deinit();
    }

    // Copy everything first so a failed allocation leaves `creds` intact.
    const next = try Credentials.dupe(gpa, .{
        .client_id = creds.client_id,
        .access_token = tok.access_token,
        .refresh_token = tok.refresh_token orelse creds.refresh_token,
        .id_token = tok.id_token orelse creds.id_token,
        .scope = tok.scope orelse creds.scope,
        .expires_at = now + lifetime(tok.expires_in),
        .subject = creds.subject,
        .email = creds.email,
    });
    creds.deinit(gpa);
    creds.* = next;
}

// Session

/// Keeps credentials fresh and hands out access tokens. Use
/// `apiKeyProvider` to plug it into `Client`.
///
/// Thread safe: one lock serializes refreshes. With `.store`, refreshes are
/// also serialized across processes by a lock file, and the saved file is
/// re-read first so a token another process already rotated is adopted
/// instead of being reused (which OpenAI rejects).
///
/// Failure handling:
/// - Network or server errors during a refresh keep the current token while
///   it is still valid, and back off before trying again.
/// - Terminal errors (`isTerminal`) are latched: no more token requests are
///   made until `replaceCredentials` is called after a new sign-in.
pub const Session = struct {
    gpa: Allocator,
    io: Io,
    transport: transport_mod.Transport,
    std_transport: ?*transport_mod.StdTransport,
    mutex: Io.Mutex = .init,
    creds: Credentials,
    keys: jwt.KeyCache,
    token_url: []const u8,
    refresh_margin_s: i64,
    store: ?Store,
    on_update: ?Listener,
    /// Set by a terminal error; cleared by `replaceCredentials`.
    dead: ?Error = null,
    /// Internal: read it through `lastError`, which takes the lock.
    last_err: ?Error = null,
    /// Unix seconds before which no refresh is attempted after a failure.
    retry_at: i64 = 0,
    backoff_s: i64 = 0,

    /// Where to save credentials. The session writes the file atomically
    /// after each refresh and locks `<sub_path>.lock` while refreshing.
    pub const Store = struct {
        dir: Io.Dir,
        sub_path: []const u8,
    };

    /// Called after every refresh, with the session lock held. It must not
    /// call back into the session. A returned error is reported by
    /// `lastError` as `error.CredentialsNotSaved`; the new token is still used.
    pub const Listener = struct {
        ctx: ?*anyopaque = null,
        func: *const fn (ctx: ?*anyopaque, creds: *const Credentials) anyerror!void,
    };

    pub const Options = struct {
        transport: ?transport_mod.Transport = null,
        token_url: []const u8 = token_endpoint,
        jwks_url: []const u8 = jwt.openai_jwks_url,
        /// Refresh this many seconds before the access token expires.
        refresh_margin_s: i64 = 60,
        store: ?Store = null,
        on_update: ?Listener = null,
    };

    const min_backoff_s = 5;
    const max_backoff_s = 300;

    /// Takes ownership of `creds`, also on error.
    pub fn init(gpa: Allocator, io: Io, creds: Credentials, options: Options) Allocator.Error!Session {
        var c = creds;
        errdefer c.deinit(gpa);
        var std_transport: ?*transport_mod.StdTransport = null;
        const t = options.transport orelse blk: {
            const st = try gpa.create(transport_mod.StdTransport);
            st.* = .init(gpa, io);
            std_transport = st;
            break :blk st.transport();
        };
        return .{
            .gpa = gpa,
            .io = io,
            .transport = t,
            .std_transport = std_transport,
            .creds = c,
            .keys = .init(gpa, t, options.jwks_url),
            .token_url = options.token_url,
            .refresh_margin_s = options.refresh_margin_s,
            .store = options.store,
            .on_update = options.on_update,
        };
    }

    pub fn deinit(self: *Session) void {
        self.creds.deinit(self.gpa);
        self.keys.deinit();
        if (self.std_transport) |st| {
            st.deinit();
            self.gpa.destroy(st);
        }
        self.* = undefined;
    }

    /// Swaps in credentials from a new sign-in and clears a latched error.
    /// Takes ownership of `creds`.
    pub fn replaceCredentials(self: *Session, creds: Credentials) Io.Cancelable!void {
        var c = creds;
        self.mutex.lock(self.io) catch |err| {
            c.deinit(self.gpa);
            return err;
        };
        defer self.mutex.unlock(self.io);
        self.creds.deinit(self.gpa);
        self.creds = c;
        self.dead = null;
        self.last_err = null;
        self.retry_at = 0;
        self.backoff_s = 0;
    }

    /// The most recent failure or warning, such as a refresh that failed
    /// while the old token was still usable. Concurrent callers share it.
    pub fn lastError(self: *Session) ?Error {
        self.mutex.lockUncancelable(self.io);
        defer self.mutex.unlock(self.io);
        return self.last_err;
    }

    /// A copy of the issued client id, kept for the next sign-in.
    pub fn clientId(self: *Session, gpa: Allocator) Allocator.Error![]u8 {
        self.mutex.lockUncancelable(self.io);
        defer self.mutex.unlock(self.io);
        return gpa.dupe(u8, self.creds.client_id);
    }

    /// Returns a valid access token, refreshing first when needed. Refuses
    /// when plan usage was not granted. Caller owns the result.
    pub fn accessToken(self: *Session, gpa: Allocator) Error![]u8 {
        try self.mutex.lock(self.io);
        defer self.mutex.unlock(self.io);
        return self.accessTokenLocked(gpa) catch |err| {
            self.last_err = err;
            return err;
        };
    }

    fn accessTokenLocked(self: *Session, gpa: Allocator) Error![]u8 {
        if (self.dead) |err| return err;
        if (!self.creds.planUsageEnabled()) return error.PlanUsageNotGranted;
        const now = Io.Timestamp.now(self.io, .real).toSeconds();
        const still_valid = now < self.creds.expires_at;
        if (now + self.refresh_margin_s < self.creds.expires_at) return gpa.dupe(u8, self.creds.access_token);

        if (now < self.retry_at) {
            // Backing off after a failed refresh.
            if (still_valid) return gpa.dupe(u8, self.creds.access_token);
            return self.last_err orelse error.TokenRequestFailed;
        }

        self.refreshLocked() catch |err| {
            if (err == error.Canceled or err == error.OutOfMemory) return err;
            if (isTerminal(err)) {
                self.dead = err;
                return err;
            }
            self.backoff_s = std.math.clamp(self.backoff_s * 2, min_backoff_s, max_backoff_s);
            self.retry_at = now + self.backoff_s;
            if (still_valid) {
                self.last_err = err;
                return gpa.dupe(u8, self.creds.access_token);
            }
            return err;
        };
        self.backoff_s = 0;
        self.retry_at = 0;
        if (!self.creds.planUsageEnabled()) return error.PlanUsageNotGranted;
        return gpa.dupe(u8, self.creds.access_token);
    }

    fn refreshLocked(self: *Session) Error!void {
        const store = self.store orelse {
            try refresh(self.gpa, self.io, self.transport, &self.creds, .{ .token_url = self.token_url, .keys = &self.keys });
            self.notify();
            return;
        };

        const lock_path = try std.fmt.allocPrint(self.gpa, "{s}.lock", .{store.sub_path});
        defer self.gpa.free(lock_path);
        const lock_file = store.dir.createFile(self.io, lock_path, .{
            .truncate = false,
            .lock = .exclusive,
            .permissions = private_file,
        }) catch |err| switch (err) {
            error.Canceled => return error.Canceled,
            else => return error.CredentialsNotSaved,
        };
        defer lock_file.close(self.io);

        // Another process may have refreshed while we waited for the lock.
        if (Credentials.load(self.gpa, self.io, store.dir, store.sub_path)) |loaded_const| {
            var loaded = loaded_const;
            if (self.sameAccount(&loaded) and !std.mem.eql(u8, loaded.access_token, self.creds.access_token)) {
                // Adopt the newer set, including its rotated refresh token.
                const now = Io.Timestamp.now(self.io, .real).toSeconds();
                const fresh = now + self.refresh_margin_s < loaded.expires_at;
                self.creds.deinit(self.gpa);
                self.creds = loaded;
                if (fresh) return;
            } else loaded.deinit(self.gpa);
        } else |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            error.Canceled => return error.Canceled,
            else => {}, // Missing or unreadable: our copy is the source of truth.
        }

        try refresh(self.gpa, self.io, self.transport, &self.creds, .{ .token_url = self.token_url, .keys = &self.keys });
        self.creds.save(self.gpa, self.io, store.dir, store.sub_path) catch {
            self.last_err = error.CredentialsNotSaved;
        };
        self.notify();
    }

    fn sameAccount(self: *const Session, other: *const Credentials) bool {
        if (!std.mem.eql(u8, self.creds.client_id, other.client_id)) return false;
        const a = self.creds.subject orelse return other.subject == null;
        const b = other.subject orelse return false;
        return std.mem.eql(u8, a, b);
    }

    fn notify(self: *Session) void {
        const l = self.on_update orelse return;
        l.func(l.ctx, &self.creds) catch {
            self.last_err = error.CredentialsNotSaved;
        };
    }

    pub fn apiKeyProvider(self: *Session) Client.ApiKeyProvider {
        return .{ .ctx = self, .getFn = provide };
    }

    fn provide(ctx: ?*anyopaque, gpa: Allocator) Client.ApiKeyProvider.GetError![]u8 {
        const self: *Session = @ptrCast(@alignCast(ctx.?));
        return self.accessToken(gpa) catch |err| switch (err) {
            error.OutOfMemory => error.OutOfMemory,
            error.Canceled => error.Canceled,
            else => error.ApiKeyUnavailable,
        };
    }
};

// Loopback callback server

/// Receives the OAuth redirect on 127.0.0.1. Start it before opening the
/// browser.
pub const CallbackServer = struct {
    server: Io.net.Server,

    pub const WaitOptions = struct {
        /// Give up after this long with `error.Timeout`.
        timeout: Io.Duration = .fromSeconds(5 * 60),
        /// Drop a connection that does not send its request head in time.
        read_timeout: Io.Duration = .fromSeconds(10),
    };

    pub const WaitError = Error || Io.net.Server.AcceptError || error{Timeout};

    const WaitEvent = union(enum) {
        served: WaitError!Callback,
        timer: Io.Cancelable!void,
    };

    pub fn listen(io: Io, listen_port: u16) !CallbackServer {
        const addr: Io.net.IpAddress = try .parse("127.0.0.1", listen_port);
        return .{ .server = try addr.listen(io, .{ .reuse_address = true }) };
    }

    pub fn deinit(self: *CallbackServer, io: Io) void {
        self.server.deinit(io);
    }

    /// The bound port (useful when listening on port 0).
    pub fn port(self: *const CallbackServer) u16 {
        return self.server.socket.address.getPort();
    }

    /// Serves requests until one reaches `/auth/callback` with the right
    /// `state`, then returns the validated callback (or the OAuth error it
    /// carries). Requests with a wrong or missing state, other paths, and
    /// clients that stall are answered or dropped, and waiting goes on, so
    /// a web page or local process cannot abort the sign-in.
    ///
    /// Needs an `Io` that supports concurrency for `options.timeout`;
    /// without it, waits with no overall deadline.
    pub fn wait(self: *CallbackServer, io: Io, sign_in: *const SignIn, options: WaitOptions) WaitError!Callback {
        var buf: [2]WaitEvent = undefined;
        var select: Io.Select(WaitEvent) = .init(io, &buf);
        select.concurrent(.served, serve, .{ self, io, sign_in, options.read_timeout }) catch
            return serve(self, io, sign_in, options.read_timeout);
        select.concurrent(.timer, sleep, .{ io, options.timeout }) catch {
            select.cancelDiscard();
            return serve(self, io, sign_in, options.read_timeout);
        };

        const first = select.await() catch |err| {
            drain(&select, sign_in.gpa);
            return err;
        };
        drain(&select, sign_in.gpa);
        return switch (first) {
            .served => |r| r,
            .timer => error.Timeout,
        };
    }

    /// Cancels the remaining task and frees a callback it may have produced.
    fn drain(select: *Io.Select(WaitEvent), gpa: Allocator) void {
        while (select.cancel()) |r| switch (r) {
            .served => |res| if (res) |cb| {
                var c = cb;
                c.deinit(gpa);
            } else |_| {},
            .timer => {},
        };
    }

    fn sleep(io: Io, d: Io.Duration) Io.Cancelable!void {
        return io.sleep(d, .awake);
    }

    fn serve(self: *CallbackServer, io: Io, sign_in: *const SignIn, read_timeout: Io.Duration) WaitError!Callback {
        while (true) {
            const stream = try self.server.accept(io);
            defer stream.close(io);

            var head_buf: [8192]u8 = undefined;
            const head = readHead(io, stream, &head_buf, read_timeout) catch |err| switch (err) {
                error.Canceled => return error.Canceled,
                else => continue,
            };
            var wbuf: [512]u8 = undefined;
            var writer = stream.writer(io, &wbuf);
            const w = &writer.interface;

            const line_end = std.mem.findScalar(u8, head, '\n') orelse head.len;
            var parts = std.mem.tokenizeScalar(u8, std.mem.trim(u8, head[0..line_end], "\r\n"), ' ');
            const method = parts.next() orelse "";
            const target = parts.next() orelse "";
            const path, const query = std.mem.cutScalar(u8, target, '?') orelse .{ target, "" };
            if (!std.mem.eql(u8, method, "GET") or !std.mem.eql(u8, path, callback_path)) {
                respond(w, "404 Not Found", "Not found.") catch {};
                continue;
            }

            if (sign_in.handleCallback(query)) |cb| {
                respond(w, "200 OK", "Signed in. You can close this window.") catch {};
                return cb;
            } else |err| switch (err) {
                // Not from our authorize request: ignore it and keep waiting.
                error.StateMismatch => {
                    respond(w, "400 Bad Request", "Invalid sign-in request.") catch {};
                    continue;
                },
                error.OutOfMemory, error.Canceled => return err,
                else => {
                    respond(w, "400 Bad Request", "Sign in failed. You can close this window.") catch {};
                    return err;
                },
            }
        }
    }

    /// Reads until the end of the request head or the deadline.
    fn readHead(io: Io, stream: Io.net.Stream, buf: []u8, timeout: Io.Duration) ![]u8 {
        const deadline: Io.Timeout = (Io.Timeout{ .duration = .{ .raw = timeout, .clock = .awake } }).toDeadline(io);
        var len: usize = 0;
        while (std.mem.find(u8, buf[0..len], "\r\n\r\n") == null) {
            if (len == buf.len) return error.HeadTooLarge;
            var data = [_][]u8{buf[len..]};
            const result = try io.operateTimeout(.{ .net_read = .{
                .socket_handle = stream.socket.handle,
                .data = &data,
            } }, deadline);
            const n = (try result.net_read).data_len;
            if (n == 0) return error.EndOfStream;
            len += n;
        }
        return buf[0..len];
    }

    fn respond(w: *Io.Writer, status: []const u8, text: []const u8) !void {
        try w.print("HTTP/1.1 {s}\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Length: {d}\r\nConnection: close\r\n\r\n{s}", .{ status, text.len, text });
        try w.flush();
    }
};

// Tests

const testing = std.testing;
const MockTransport = transport_mod.MockTransport;
const fx = @import("test_fixtures.zig");

const fixed_state: RandomToken = @splat('s');
const fixed_nonce: RandomToken = @splat('n');
const fixed_verifier: RandomToken = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk".*;

fn testSignIn(options: SignInOptions) !SignIn {
    return SignIn.initWithRandom(testing.allocator, options, fixed_state, fixed_nonce, fixed_verifier);
}

fn tokenBody(comptime id_token: ?[]const u8, comptime scope: []const u8) []const u8 {
    if (id_token) |t| return std.fmt.comptimePrint(
        \\{{"access_token":"at-1","refresh_token":"rt-1","id_token":"{s}","token_type":"Bearer","expires_in":3600,"scope":"{s}","earliest_refresh_at":123}}
    , .{ t, scope });
    return std.fmt.comptimePrint(
        \\{{"access_token":"at-2","refresh_token":"rt-2","expires_in":3600,"scope":"{s}"}}
    , .{scope});
}

/// Queues a token response followed by the JWKS fetch it triggers.
fn replyTokenAndKeys(mock: *MockTransport, comptime id_token: ?[]const u8, comptime scope: []const u8) !void {
    try mock.reply(.{ .body = tokenBody(id_token, scope) });
    if (id_token != null) try mock.reply(.{ .body = fx.jwks });
}

test "PKCE challenge matches RFC 7636 appendix B" {
    const c = codeChallenge(&fixed_verifier);
    try testing.expectEqualStrings("E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM", &c);
}

test "randomToken and newHostId look right" {
    const a = randomToken(testing.io);
    const b = randomToken(testing.io);
    try testing.expect(!std.mem.eql(u8, &a, &b));
    for (a) |c| try testing.expect(isUnreserved(c));
    const id = newHostId(testing.io);
    try testing.expect(std.mem.startsWith(u8, &id, "urn:uuid:"));
    try testing.expectEqual(@as(u8, '4'), id[9 + 14]);
    try testing.expectEqual(@as(u8, '-'), id[9 + 8]);
}

test "registration authorize URL uses dynamic_agent_client and app name" {
    var s = try testSignIn(.{ .app_name = "My App", .host_id = "urn:uuid:h" });
    defer s.deinit();
    try testing.expect(s.registering);
    try testing.expect(std.mem.startsWith(u8, s.url, authorize_endpoint ++ "?response_type=code&client_id=dynamic_agent_client&"));
    const q = std.mem.cutScalar(u8, s.url, '?').?[1];
    const expect = [_][2][]const u8{
        .{ "redirect_uri", "http://127.0.0.1:1455/auth/callback" },
        .{ "scope", default_scope },
        .{ "resource", resource },
        .{ "state", &fixed_state },
        .{ "nonce", &fixed_nonce },
        .{ "code_challenge", "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM" },
        .{ "code_challenge_method", "S256" },
        .{ "ext_agent_host_id", "urn:uuid:h" },
        .{ "agent_name_hint", "My App" },
    };
    for (expect) |e| {
        const v = (try queryParam(testing.allocator, q, e[0])).?;
        defer testing.allocator.free(v);
        try testing.expectEqualStrings(e[1], v);
    }
    // Spaces are percent-encoded, never sent raw.
    try testing.expect(std.mem.find(u8, s.url, " ") == null);
    try testing.expect(std.mem.find(u8, s.url, "scope=openid%20profile") != null);
}

test "reauthorization reuses the issued id and skips the app name" {
    var s = try testSignIn(.{ .client_id = "oaiapp_abc", .app_name = "My App", .host_id = "h", .port = 5000, .login_hint = "a@example.com" });
    defer s.deinit();
    try testing.expect(!s.registering);
    const q = std.mem.cutScalar(u8, s.url, '?').?[1];
    const cid = (try queryParam(testing.allocator, q, "client_id")).?;
    defer testing.allocator.free(cid);
    try testing.expectEqualStrings("oaiapp_abc", cid);
    try testing.expect((try queryParam(testing.allocator, q, "agent_name_hint")) == null);
    try testing.expect(std.mem.find(u8, s.url, "login_hint=a%40example.com") != null);
    try testing.expectEqualStrings("http://127.0.0.1:5000/auth/callback", s.redirect_uri);
}

test "handleCallback validates state, errors and issued client id" {
    var reg = try testSignIn(.{ .host_id = "h" });
    defer reg.deinit();
    const st = "&state=" ++ fixed_state;

    var cb = try reg.handleCallback("code=c%2F1&scope=openid+chatgpt.tokens.use.direct&client_id=oaiapp_new" ++ st);
    defer cb.deinit(testing.allocator);
    try testing.expectEqualStrings("c/1", cb.code);
    try testing.expectEqualStrings("oaiapp_new", cb.client_id);
    try testing.expectEqualStrings("openid chatgpt.tokens.use.direct", cb.scope.?);

    try testing.expectError(error.StateMismatch, reg.handleCallback("code=c&client_id=oaiapp_new&state=wrong"));
    try testing.expectError(error.StateMismatch, reg.handleCallback("code=c&client_id=oaiapp_new&state=" ++ fixed_state ++ "x"));
    try testing.expectError(error.StateMismatch, reg.handleCallback("code=c&client_id=oaiapp_new"));
    try testing.expectError(error.AccessDenied, reg.handleCallback("error=access_denied" ++ st));
    try testing.expectError(error.AuthorizationFailed, reg.handleCallback("error=server_error" ++ st));
    try testing.expectError(error.InvalidCallback, reg.handleCallback("client_id=oaiapp_new" ++ st));
    try testing.expectError(error.RegistrationIncomplete, reg.handleCallback("code=c" ++ st));
    try testing.expectError(error.RegistrationIncomplete, reg.handleCallback("code=c&client_id=dynamic_agent_client" ++ st));

    var again = try testSignIn(.{ .client_id = "oaiapp_new", .host_id = "h" });
    defer again.deinit();
    var cb2 = try again.handleCallback("code=c" ++ st);
    defer cb2.deinit(testing.allocator);
    try testing.expectEqualStrings("oaiapp_new", cb2.client_id);
    try testing.expectError(error.ClientIdMismatch, again.handleCallback("code=c&client_id=oaiapp_other" ++ st));
}

test "exchange posts the form, verifies the ID token and returns credentials" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try replyTokenAndKeys(&mock, fx.new_ok, default_scope);

    var s = try testSignIn(.{ .host_id = "h" });
    defer s.deinit();
    var cb = try s.handleCallback("code=the-code&client_id=oaiapp_new&state=" ++ fixed_state);
    defer cb.deinit(gpa);
    var creds = try s.exchange(testing.io, mock.transport(), &cb, .{});
    defer creds.deinit(gpa);

    try testing.expectEqualStrings("oaiapp_new", creds.client_id);
    try testing.expectEqualStrings("at-1", creds.access_token);
    try testing.expectEqualStrings("rt-1", creds.refresh_token.?);
    try testing.expectEqualStrings("user-123", creds.subject.?);
    try testing.expectEqualStrings("a@example.com", creds.email.?);
    try testing.expect(creds.planUsageEnabled());

    const req = mock.requests.items[0];
    try testing.expectEqualStrings(token_endpoint, req.url);
    try testing.expectEqualStrings("application/x-www-form-urlencoded", req.header("Content-Type").?);
    try testing.expectEqualStrings("grant_type=authorization_code&client_id=oaiapp_new&code=the-code" ++
        "&code_verifier=" ++ fixed_verifier ++
        "&redirect_uri=http%3A%2F%2F127.0.0.1%3A1455%2Fauth%2Fcallback&resource=https%3A%2F%2Fapi.openai.com%2Fv1", req.body.?);
    // The dynamic id is never sent to the token endpoint.
    try testing.expect(std.mem.find(u8, req.body.?, dynamic_client_id) == null);
    try testing.expectEqualStrings(jwt.openai_jwks_url, mock.requests.items[1].url);
}

test "exchange enforces the plan scope, ID token checks and account" {
    const gpa = testing.allocator;
    var s = try testSignIn(.{ .client_id = "oaiapp_x", .host_id = "h" });
    defer s.deinit();
    var cb = try s.handleCallback("code=c&state=" ++ fixed_state);
    defer cb.deinit(gpa);

    {
        var mock: MockTransport = .init(gpa);
        defer mock.deinit();
        try replyTokenAndKeys(&mock, fx.x_ok, "openid profile email");
        try replyTokenAndKeys(&mock, fx.x_ok, "openid profile email");
        try testing.expectError(error.PlanUsageNotGranted, s.exchange(testing.io, mock.transport(), &cb, .{}));
        // Identity-only sign-in can still be kept on request.
        var creds = try s.exchange(testing.io, mock.transport(), &cb, .{ .require_plan_scope = false });
        defer creds.deinit(gpa);
        try testing.expect(!creds.planUsageEnabled());
    }
    const bad = .{
        fx.bad_aud, fx.bad_nonce, fx.bad_iss,      fx.bad_exp,  fx.bad_key,
        fx.bad_alg, fx.bad_none,  fx.bad_tampered, "not-a-jwt",
    };
    inline for (bad) |t| {
        var mock: MockTransport = .init(gpa);
        defer mock.deinit();
        try replyTokenAndKeys(&mock, t, default_scope);
        try testing.expectError(error.InvalidTokenResponse, s.exchange(testing.io, mock.transport(), &cb, .{}));
    }
    // Reauthorizing as a different account is refused.
    {
        var mock: MockTransport = .init(gpa);
        defer mock.deinit();
        try replyTokenAndKeys(&mock, fx.x_other_sub, default_scope);
        try testing.expectError(error.AccountMismatch, s.exchange(testing.io, mock.transport(), &cb, .{ .expected_subject = "user-123" }));
    }
    // aud may be an array.
    {
        var mock: MockTransport = .init(gpa);
        defer mock.deinit();
        try replyTokenAndKeys(&mock, fx.x_array_aud, default_scope);
        var creds = try s.exchange(testing.io, mock.transport(), &cb, .{ .expected_subject = "user-123" });
        creds.deinit(gpa);
    }
}

fn signInAllocFailures(gpa: Allocator) !void {
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    const body = tokenBody(fx.new_ok, default_scope);
    try mock.reply(.{ .body = body });
    try mock.reply(.{ .body = fx.jwks });
    try mock.reply(.{ .body = body });

    var s = try SignIn.initWithRandom(gpa, .{ .host_id = "h", .app_name = "a" }, fixed_state, fixed_nonce, fixed_verifier);
    defer s.deinit();
    var cb = try s.handleCallback("code=c&scope=x&client_id=oaiapp_new&state=" ++ fixed_state);
    defer cb.deinit(gpa);
    var keys: jwt.KeyCache = .init(gpa, mock.transport(), jwt.openai_jwks_url);
    defer keys.deinit();
    var creds = try s.exchange(testing.io, mock.transport(), &cb, .{ .keys = &keys });
    defer creds.deinit(gpa);
    // The refresh returns an ID token for oaiapp_new and user-123: accepted.
    try refresh(gpa, testing.io, mock.transport(), &creds, .{ .keys = &keys });
}

test "sign-in does not leak on allocation failure" {
    try testing.checkAllAllocationFailures(testing.allocator, signInAllocFailures, .{});
}

test "token endpoint errors map to typed errors" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .status = 400, .body = "{\"error\":\"invalid_grant\"}" });
    try mock.reply(.{ .status = 401, .body = "{\"error\":\"invalid_client\"}" });
    try mock.reply(.{ .status = 503, .body = "busy" });
    var s = try testSignIn(.{ .client_id = "oaiapp_x", .host_id = "h" });
    defer s.deinit();
    var cb = try s.handleCallback("code=c&state=" ++ fixed_state);
    defer cb.deinit(gpa);
    try testing.expectError(error.ReauthRequired, s.exchange(testing.io, mock.transport(), &cb, .{}));
    try testing.expectError(error.InvalidClient, s.exchange(testing.io, mock.transport(), &cb, .{}));
    try testing.expectError(error.TokenRequestFailed, s.exchange(testing.io, mock.transport(), &cb, .{}));
}

fn testCreds(expires_at: i64, scope: []const u8) !Credentials {
    return Credentials.dupe(testing.allocator, .{
        .client_id = "oaiapp_x",
        .access_token = "at-old",
        .refresh_token = "rt-old",
        .scope = scope,
        .expires_at = expires_at,
        .subject = "user-123",
    });
}

test "refresh rotates tokens and keeps the grant" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try replyTokenAndKeys(&mock, null, default_scope);
    var creds = try testCreds(0, default_scope);
    defer creds.deinit(gpa);

    try refresh(gpa, testing.io, mock.transport(), &creds, .{});
    try testing.expectEqualStrings("at-2", creds.access_token);
    try testing.expectEqualStrings("rt-2", creds.refresh_token.?);
    try testing.expectEqualStrings("oaiapp_x", creds.client_id);
    try testing.expectEqualStrings("user-123", creds.subject.?);
    try testing.expect(creds.expires_at > Io.Timestamp.now(testing.io, .real).toSeconds());
    try testing.expectEqualStrings("grant_type=refresh_token&client_id=oaiapp_x&refresh_token=rt-old" ++
        "&resource=https%3A%2F%2Fapi.openai.com%2Fv1", mock.requests.items[0].body.?);
}

test "refresh verifies a rotated ID token and its account" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try replyTokenAndKeys(&mock, fx.x_refresh, default_scope);
    try replyTokenAndKeys(&mock, fx.x_refresh_other_sub, default_scope);
    try replyTokenAndKeys(&mock, fx.bad_key, default_scope);
    var creds = try testCreds(0, default_scope);
    defer creds.deinit(gpa);

    try refresh(gpa, testing.io, mock.transport(), &creds, .{});
    try testing.expectEqualStrings(fx.x_refresh, creds.id_token.?);
    try testing.expectError(error.AccountMismatch, refresh(gpa, testing.io, mock.transport(), &creds, .{}));
    try testing.expectError(error.InvalidTokenResponse, refresh(gpa, testing.io, mock.transport(), &creds, .{}));
    // Failed refreshes leave the last good set in place.
    try testing.expectEqualStrings(fx.x_refresh, creds.id_token.?);
}

test "refresh failures keep or drop credentials correctly" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .fail = error.ApiConnection });
    try mock.reply(.{ .status = 400, .body = "{\"error\":\"refresh_token_reused\"}" });
    var creds = try testCreds(0, default_scope);
    defer creds.deinit(gpa);
    try testing.expectError(error.ApiConnection, refresh(gpa, testing.io, mock.transport(), &creds, .{}));
    try testing.expectEqualStrings("rt-old", creds.refresh_token.?);
    try testing.expectError(error.ReauthRequired, refresh(gpa, testing.io, mock.transport(), &creds, .{}));
}

test "token lifetime is clamped" {
    try testing.expectEqual(@as(i64, 3600), lifetime(null));
    try testing.expectEqual(@as(i64, 0), lifetime(-5));
    try testing.expectEqual(@as(i64, 86400), lifetime(std.math.maxInt(i64)));
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"access_token\":\"a\",\"expires_in\":9223372036854775807}" });
    var creds = try testCreds(0, default_scope);
    defer creds.deinit(gpa);
    try refresh(gpa, testing.io, mock.transport(), &creds, .{});
    try testing.expect(creds.expires_at <= Io.Timestamp.now(testing.io, .real).toSeconds() + 86400);
}

test "Credentials JSON round trip" {
    const gpa = testing.allocator;
    var creds = try testCreds(42, default_scope);
    defer creds.deinit(gpa);
    const json = try creds.toJson(gpa);
    defer gpa.free(json);
    var back = try Credentials.fromJson(gpa, json);
    defer back.deinit(gpa);
    try testing.expectEqualStrings("oaiapp_x", back.client_id);
    try testing.expectEqualStrings("rt-old", back.refresh_token.?);
    try testing.expectEqual(@as(i64, 42), back.expires_at);
    try testing.expect(back.id_token == null);
    try testing.expectError(error.InvalidCredentials, Credentials.fromJson(gpa, "{"));
}

test "Credentials save and load" {
    const gpa = testing.allocator;
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    var creds = try testCreds(7, default_scope);
    defer creds.deinit(gpa);
    try creds.save(gpa, testing.io, tmp.dir, "auth.json");
    creds.expires_at = 8;
    try creds.save(gpa, testing.io, tmp.dir, "auth.json");
    var back = try Credentials.load(gpa, testing.io, tmp.dir, "auth.json");
    defer back.deinit(gpa);
    try testing.expectEqual(@as(i64, 8), back.expires_at);
    try testing.expectEqualStrings("at-old", back.access_token);
    if (builtin.os.tag != .windows and builtin.os.tag != .wasi) {
        const st = try tmp.dir.statFile(testing.io, "auth.json", .{});
        try testing.expectEqual(@as(std.posix.mode_t, 0o600), st.permissions.toMode() & 0o777);
    }
    try testing.expectError(error.FileNotFound, Credentials.load(gpa, testing.io, tmp.dir, "missing.json"));
}

const UpdateCounter = struct {
    n: u32 = 0,
    fail: bool = false,
    fn onUpdate(ctx: ?*anyopaque, _: *const Credentials) anyerror!void {
        const self: *UpdateCounter = @ptrCast(@alignCast(ctx.?));
        self.n += 1;
        if (self.fail) return error.DiskFull;
    }
};

fn nowS() i64 {
    return Io.Timestamp.now(testing.io, .real).toSeconds();
}

test "Session feeds Client and refreshes near expiry" {
    const gpa = testing.allocator;
    var auth_mock: MockTransport = .init(gpa);
    defer auth_mock.deinit();
    try replyTokenAndKeys(&auth_mock, null, default_scope);

    var updates: UpdateCounter = .{};
    // Expires in 30s, inside the 60s margin, so the first use refreshes.
    var session = try Session.init(gpa, testing.io, try testCreds(nowS() + 30, default_scope), .{
        .transport = auth_mock.transport(),
        .on_update = .{ .ctx = &updates, .func = UpdateCounter.onUpdate },
    });
    defer session.deinit();

    var api_mock: MockTransport = .init(gpa);
    defer api_mock.deinit();
    try api_mock.reply(.{ .body = "{}" });
    try api_mock.reply(.{ .body = "{}" });
    var client = try Client.init(gpa, testing.io, .{ .api_key_provider = session.apiKeyProvider(), .transport = api_mock.transport() });
    defer client.deinit();

    (try client.send(.GET, "/models", null, .{})).close();
    (try client.send(.GET, "/models", null, .{})).close();
    try testing.expectEqualStrings("Bearer at-2", api_mock.requests.items[0].header("Authorization").?);
    try testing.expectEqualStrings("Bearer at-2", api_mock.requests.items[1].header("Authorization").?);
    // Only one refresh: the new token is good for an hour.
    try testing.expectEqual(@as(usize, 1), auth_mock.requests.items.len);
    try testing.expectEqual(@as(u32, 1), updates.n);
    try testing.expectEqual(@as(?Error, null), session.lastError());
}

test "Session keeps a valid token through transient refresh failures and backs off" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .status = 503, .body = "{}" });
    var session = try Session.init(gpa, testing.io, try testCreds(nowS() + 30, default_scope), .{ .transport = mock.transport() });
    defer session.deinit();

    const t1 = try session.accessToken(gpa);
    defer gpa.free(t1);
    try testing.expectEqualStrings("at-old", t1);
    try testing.expectEqual(@as(?Error, error.TokenRequestFailed), session.lastError());
    // Inside the backoff window, no new request is made.
    const t2 = try session.accessToken(gpa);
    defer gpa.free(t2);
    try testing.expectEqual(@as(usize, 1), mock.requests.items.len);

    // Once the token has expired, the failure is returned.
    session.creds.expires_at = nowS() - 1;
    try testing.expectError(error.TokenRequestFailed, session.accessToken(gpa));
    try testing.expectEqual(@as(usize, 1), mock.requests.items.len);
}

test "Session latches terminal errors until new credentials arrive" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .status = 400, .body = "{\"error\":\"refresh_token_reused\"}" });
    var session = try Session.init(gpa, testing.io, try testCreds(nowS() - 1, default_scope), .{ .transport = mock.transport() });
    defer session.deinit();

    try testing.expectError(error.ReauthRequired, session.accessToken(gpa));
    try testing.expectError(error.ReauthRequired, session.accessToken(gpa));
    try testing.expectEqual(@as(usize, 1), mock.requests.items.len);

    const id = try session.clientId(gpa);
    defer gpa.free(id);
    try testing.expectEqualStrings("oaiapp_x", id);
    try session.replaceCredentials(try testCreds(nowS() + 3600, default_scope));
    const t = try session.accessToken(gpa);
    defer gpa.free(t);
    try testing.expectEqualStrings("at-old", t);
}

test "Session reports a failed save but keeps the new token" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try replyTokenAndKeys(&mock, null, default_scope);
    var updates: UpdateCounter = .{ .fail = true };
    var session = try Session.init(gpa, testing.io, try testCreds(nowS() - 1, default_scope), .{
        .transport = mock.transport(),
        .on_update = .{ .ctx = &updates, .func = UpdateCounter.onUpdate },
    });
    defer session.deinit();
    const t = try session.accessToken(gpa);
    defer gpa.free(t);
    try testing.expectEqualStrings("at-2", t);
    try testing.expectEqual(@as(?Error, error.CredentialsNotSaved), session.lastError());
}

test "Session with a store saves, and adopts a token another process rotated" {
    const gpa = testing.allocator;
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try replyTokenAndKeys(&mock, null, default_scope);

    const store: Session.Store = .{ .dir = tmp.dir, .sub_path = "auth.json" };
    var session = try Session.init(gpa, testing.io, try testCreds(nowS() - 1, default_scope), .{ .transport = mock.transport(), .store = store });
    defer session.deinit();

    // Our own refresh is written to the file.
    const t1 = try session.accessToken(gpa);
    defer gpa.free(t1);
    var saved = try Credentials.load(gpa, testing.io, tmp.dir, "auth.json");
    defer saved.deinit(gpa);
    try testing.expectEqualStrings("at-2", saved.access_token);

    // Another process rotates and saves a fresh set; we adopt it with no request.
    var other = try Credentials.dupe(gpa, .{
        .client_id = "oaiapp_x",
        .access_token = "at-from-other",
        .refresh_token = "rt-from-other",
        .scope = default_scope,
        .expires_at = nowS() + 3600,
        .subject = "user-123",
    });
    defer other.deinit(gpa);
    try other.save(gpa, testing.io, tmp.dir, "auth.json");
    session.creds.expires_at = nowS() - 1;
    const t2 = try session.accessToken(gpa);
    defer gpa.free(t2);
    try testing.expectEqualStrings("at-from-other", t2);
    try testing.expectEqualStrings("rt-from-other", session.creds.refresh_token.?);
    try testing.expectEqual(@as(usize, 1), mock.requests.items.len);
}

test "Session refuses tokens without the plan scope" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    var session = try Session.init(gpa, testing.io, try testCreds(9999999999, "openid email"), .{ .transport = mock.transport() });
    defer session.deinit();
    var client = try Client.init(gpa, testing.io, .{ .api_key_provider = session.apiKeyProvider(), .transport = mock.transport() });
    defer client.deinit();
    try testing.expectError(error.ApiKeyUnavailable, client.send(.GET, "/models", null, .{}));
    try testing.expectEqual(@as(?Error, error.PlanUsageNotGranted), session.lastError());
    try testing.expectEqual(@as(usize, 0), mock.requests.items.len);
}

fn sendRaw(port: u16, request: []const u8, out: *[512]u8, out_len: *usize) void {
    const io = testing.io;
    const addr: Io.net.IpAddress = Io.net.IpAddress.parse("127.0.0.1", port) catch return;
    const stream = addr.connect(io, .{ .mode = .stream }) catch return;
    defer stream.close(io);
    var wbuf: [512]u8 = undefined;
    var writer = stream.writer(io, &wbuf);
    writer.interface.writeAll(request) catch return;
    writer.interface.flush() catch return;
    var rbuf: [512]u8 = undefined;
    var reader = stream.reader(io, &rbuf);
    out_len.* = reader.interface.readSliceShort(out) catch 0;
}

const Probe = struct {
    buf: [512]u8 = undefined,
    len: usize = 0,
    fn text(self: *const Probe) []const u8 {
        return self.buf[0..self.len];
    }
};

fn stallThenSend(port: u16, probes: *[4]Probe) void {
    const io = testing.io;
    // A client that connects and never sends anything.
    const addr: Io.net.IpAddress = Io.net.IpAddress.parse("127.0.0.1", port) catch return;
    const stalled = addr.connect(io, .{ .mode = .stream }) catch return;
    defer stalled.close(io);
    sendRaw(port, "GET /favicon.ico HTTP/1.1\r\n\r\n", &probes[0].buf, &probes[0].len);
    // A forged callback with the wrong state must not end the sign-in.
    sendRaw(port, "GET " ++ callback_path ++ "?state=x&error=access_denied HTTP/1.1\r\n\r\n", &probes[1].buf, &probes[1].len);
    sendRaw(port, "GET " ++ callback_path ++ "?code=c HTTP/1.1\r\n\r\n", &probes[2].buf, &probes[2].len);
    sendRaw(port, "GET " ++ callback_path ++ "?code=abc&state=" ++ fixed_state ++ " HTTP/1.1\r\nHost: x\r\n\r\n", &probes[3].buf, &probes[3].len);
}

test "CallbackServer survives stalls, other paths and forged callbacks" {
    const io = testing.io;
    var server = try CallbackServer.listen(io, 0);
    defer server.deinit(io);
    var s = try testSignIn(.{ .client_id = "oaiapp_x", .host_id = "h", .port = server.port() });
    defer s.deinit();

    var probes: [4]Probe = @splat(.{});
    const t = try std.Thread.spawn(.{}, stallThenSend, .{ server.port(), &probes });
    var cb = try server.wait(io, &s, .{ .read_timeout = .fromMilliseconds(200) });
    defer cb.deinit(testing.allocator);
    t.join();
    try testing.expectEqualStrings("abc", cb.code);
    try testing.expectEqualStrings("oaiapp_x", cb.client_id);
    try testing.expect(std.mem.startsWith(u8, probes[0].text(), "HTTP/1.1 404"));
    try testing.expect(std.mem.startsWith(u8, probes[1].text(), "HTTP/1.1 400"));
    try testing.expect(std.mem.startsWith(u8, probes[2].text(), "HTTP/1.1 400"));
    try testing.expect(std.mem.startsWith(u8, probes[3].text(), "HTTP/1.1 200"));
}

test "CallbackServer returns an OAuth error that carries the right state" {
    const io = testing.io;
    var server = try CallbackServer.listen(io, 0);
    defer server.deinit(io);
    var s = try testSignIn(.{ .client_id = "oaiapp_x", .host_id = "h", .port = server.port() });
    defer s.deinit();
    var probe: Probe = .{};
    const t = try std.Thread.spawn(.{}, sendRaw, .{ server.port(), "GET " ++ callback_path ++ "?error=access_denied&state=" ++ fixed_state ++ " HTTP/1.1\r\n\r\n", &probe.buf, &probe.len });
    try testing.expectError(error.AccessDenied, server.wait(io, &s, .{}));
    t.join();
    try testing.expect(std.mem.startsWith(u8, probe.text(), "HTTP/1.1 400"));
}

test "CallbackServer gives up after the overall timeout" {
    const io = testing.io;
    var server = try CallbackServer.listen(io, 0);
    defer server.deinit(io);
    var s = try testSignIn(.{ .client_id = "oaiapp_x", .host_id = "h", .port = server.port() });
    defer s.deinit();
    try testing.expectError(error.Timeout, server.wait(io, &s, .{ .timeout = .fromMilliseconds(100) }));
}
