//! "Sign in with ChatGPT" using OpenAI's open-source token sharing flow.
//!
//! Lets a user run requests on their own ChatGPT plan. The flow is OAuth 2
//! authorization code with PKCE over a loopback redirect:
//!
//! 1. `CallbackServer.listen` on 127.0.0.1 (port 1455 for a first sign-in).
//! 2. `SignIn.init` builds the authorize URL. The first time, `client_id` is
//!    `dynamic_agent_client` and OpenAI issues the app its own `oaiapp_` id.
//! 3. Open `sign_in.url` in a browser, then `server.wait` for the redirect.
//! 4. `sign_in.exchange` trades the code for tokens and checks the
//!    `chatgpt.tokens.use.direct` scope.
//! 5. Save the credentials (the issued client id included) and wrap them in
//!    a `Session`, which plugs into `Client` as an `api_key_provider` and
//!    refreshes the access token when it is about to expire.
//!
//! Docs: https://developers.openai.com/siwc/token-sharing-open-source/sign-in
//!
//! This module never uses another app's client id. Each app registers its
//! own through `dynamic_agent_client`.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const transport_mod = @import("../transport.zig");
const Client = @import("../Client.zig");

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
    /// The token or ID token response was malformed or failed validation.
    InvalidTokenResponse,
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
/// Persist it with `toJson` and `fromJson`. Store one file per issued client
/// id and account, write it atomically, use 0600 permissions on Unix, and
/// never log or commit it.
pub const Credentials = struct {
    /// The issued `oaiapp_` client id. Reuse it for every later sign-in.
    client_id: []const u8,
    access_token: []const u8,
    refresh_token: ?[]const u8 = null,
    id_token: ?[]const u8 = null,
    /// Space separated scopes granted.
    scope: []const u8,
    /// Unix seconds when `access_token` expires.
    expires_at: i64,
    /// Validated `sub` of the ID token: the account identity.
    subject: ?[]const u8 = null,
    email: ?[]const u8 = null,

    pub fn deinit(self: *Credentials, gpa: Allocator) void {
        gpa.free(self.client_id);
        gpa.free(self.access_token);
        if (self.refresh_token) |s| gpa.free(s);
        if (self.id_token) |s| gpa.free(s);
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
        defer {
            std.crypto.secureZero(u8, json);
            gpa.free(json);
        }
        var af = try dir.createFileAtomic(io, sub_path, .{ .permissions = private_file, .replace = true });
        defer af.deinit(io);
        try af.file.writeStreamingAll(io, json);
        try af.replace(io);
    }

    /// Reads credentials written by `save`.
    pub fn load(gpa: Allocator, io: Io, dir: Io.Dir, sub_path: []const u8) !Credentials {
        const json = try dir.readFileAlloc(io, sub_path, gpa, .limited(1024 * 1024));
        defer {
            std.crypto.secureZero(u8, json);
            gpa.free(json);
        }
        return fromJson(gpa, json);
    }

    pub fn dupe(gpa: Allocator, c: Credentials) Allocator.Error!Credentials {
        var out: Credentials = .{ .client_id = "", .access_token = "", .scope = "", .expires_at = c.expires_at };
        // Fill one field at a time so errdefer frees only what was copied.
        out.client_id = try gpa.dupe(u8, c.client_id);
        errdefer gpa.free(out.client_id);
        out.access_token = try gpa.dupe(u8, c.access_token);
        errdefer gpa.free(out.access_token);
        out.scope = try gpa.dupe(u8, c.scope);
        errdefer gpa.free(out.scope);
        out.refresh_token = try dupeOpt(gpa, c.refresh_token);
        errdefer if (out.refresh_token) |s| gpa.free(s);
        out.id_token = try dupeOpt(gpa, c.id_token);
        errdefer if (out.id_token) |s| gpa.free(s);
        out.subject = try dupeOpt(gpa, c.subject);
        errdefer if (out.subject) |s| gpa.free(s);
        out.email = try dupeOpt(gpa, c.email);
        return out;
    }
};

const private_file: Io.File.Permissions = if (@hasDecl(Io.File.Permissions, "fromMode"))
    .fromMode(0o600)
else
    .default_file;

fn dupeOpt(gpa: Allocator, s: ?[]const u8) Allocator.Error!?[]const u8 {
    return if (s) |v| try gpa.dupe(u8, v) else null;
}

fn replace(gpa: Allocator, field: anytype, value: []const u8) Allocator.Error!void {
    const copy = try gpa.dupe(u8, value);
    switch (@TypeOf(field)) {
        *[]const u8 => gpa.free(field.*),
        *?[]const u8 => if (field.*) |old| gpa.free(old),
        else => @compileError("unsupported field"),
    }
    field.* = copy;
}

// Sign-in

pub const SignInOptions = struct {
    /// The saved issued client id. Null for the first sign-in, which
    /// registers the app through `dynamic_agent_client`.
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
        gpa.free(self.code);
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
        if (state == null or !std.mem.eql(u8, state.?, &self.state)) return error.StateMismatch;

        if (try queryParam(gpa, query, "error")) |err| {
            defer gpa.free(err);
            return if (std.mem.eql(u8, err, "access_denied")) error.AccessDenied else error.AuthorizationFailed;
        }

        const code = (try queryParam(gpa, query, "code")) orelse return error.InvalidCallback;
        errdefer gpa.free(code);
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

    /// Exchanges the code for tokens. Returns `error.PlanUsageNotGranted`
    /// when the grant lacks `chatgpt.tokens.use.direct`; pass
    /// `.require_plan_scope = false` to keep such an identity-only sign-in.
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
        defer gpa.free(body);

        var parsed = try tokenRequest(gpa, t, options.token_url, body);
        defer parsed.deinit();
        const tok = parsed.value;
        const id_token = tok.id_token orelse return error.InvalidTokenResponse;

        const now = Io.Timestamp.now(io, .real).toSeconds();
        var claims = try validateIdToken(gpa, id_token, callback.client_id, &self.nonce, now);
        defer claims.deinit();

        const scope = tok.scope orelse callback.scope orelse "";
        if (options.require_plan_scope and !hasScope(scope, plan_scope)) return error.PlanUsageNotGranted;

        return Credentials.dupe(gpa, .{
            .client_id = callback.client_id,
            .access_token = tok.access_token,
            .refresh_token = tok.refresh_token,
            .id_token = id_token,
            .scope = scope,
            .expires_at = now + (tok.expires_in orelse 3600),
            .subject = claims.value.sub,
            .email = claims.value.email,
        });
    }
};

pub const ExchangeOptions = struct {
    token_url: []const u8 = token_endpoint,
    require_plan_scope: bool = true,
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
    defer gpa.free(bytes);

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

// ID token

pub const IdClaims = struct {
    iss: []const u8,
    aud: std.json.Value,
    sub: []const u8,
    exp: i64,
    nonce: ?[]const u8 = null,
    email: ?[]const u8 = null,
};

/// Decodes the ID token and checks `iss`, `aud`, `exp` and `nonce`.
///
/// The signature is not checked. The token comes straight from the token
/// endpoint over TLS, which OpenID Connect Core 3.1.3.7 allows in place of
/// a signature check. Verify against OpenAI's JWKS yourself if the token
/// is ever passed through a less trusted channel.
pub fn validateIdToken(gpa: Allocator, id_token: []const u8, client_id: []const u8, nonce: ?[]const u8, now: i64) Error!std.json.Parsed(IdClaims) {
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

    const parsed = std.json.parseFromSlice(IdClaims, gpa, payload, .{
        .ignore_unknown_fields = true,
        .allocate = .alloc_always,
    }) catch |err| switch (err) {
        error.OutOfMemory => return error.OutOfMemory,
        else => return error.InvalidTokenResponse,
    };
    errdefer parsed.deinit();
    const c = parsed.value;

    if (!std.mem.eql(u8, c.iss, issuer)) return error.InvalidTokenResponse;
    if (c.exp <= now) return error.InvalidTokenResponse;
    if (nonce) |n| {
        if (c.nonce == null or !std.mem.eql(u8, c.nonce.?, n)) return error.InvalidTokenResponse;
    }
    const aud_ok = switch (c.aud) {
        .string => |s| std.mem.eql(u8, s, client_id),
        .array => |a| for (a.items) |item| {
            if (item == .string and std.mem.eql(u8, item.string, client_id)) break true;
        } else false,
        else => false,
    };
    if (!aud_ok) return error.InvalidTokenResponse;
    return parsed;
}

// Refresh

pub const RefreshOptions = struct {
    token_url: []const u8 = token_endpoint,
};

/// Refreshes `creds` in place. Replaces the access token, expiry, scope and
/// the rotated refresh token together. On `error.ReauthRequired` the tokens
/// are dead: sign in again with `creds.client_id`. Other errors (network,
/// 5xx) leave `creds` untouched and usable for a later retry.
pub fn refresh(gpa: Allocator, io: Io, t: transport_mod.Transport, creds: *Credentials, options: RefreshOptions) Error!void {
    const refresh_token = creds.refresh_token orelse return error.ReauthRequired;
    // Scope is left out so the existing grant is kept.
    const body = try encodeParams(gpa, &.{
        .{ "grant_type", "refresh_token" },
        .{ "client_id", creds.client_id },
        .{ "refresh_token", refresh_token },
        .{ "resource", resource },
    });
    defer gpa.free(body);

    var parsed = try tokenRequest(gpa, t, options.token_url, body);
    defer parsed.deinit();
    const tok = parsed.value;
    const now = Io.Timestamp.now(io, .real).toSeconds();

    // Copy everything first so a failed allocation leaves `creds` intact.
    const next = try Credentials.dupe(gpa, .{
        .client_id = creds.client_id,
        .access_token = tok.access_token,
        .refresh_token = tok.refresh_token orelse creds.refresh_token,
        .id_token = tok.id_token orelse creds.id_token,
        .scope = tok.scope orelse creds.scope,
        .expires_at = now + (tok.expires_in orelse 3600),
        .subject = creds.subject,
        .email = creds.email,
    });
    creds.deinit(gpa);
    creds.* = next;
}

// Session

/// Keeps credentials fresh and hands out access tokens. Use
/// `apiKeyProvider` to plug it into `Client`. Thread safe.
pub const Session = struct {
    gpa: Allocator,
    io: Io,
    transport: transport_mod.Transport,
    std_transport: ?*transport_mod.StdTransport,
    mutex: Io.Mutex = .init,
    creds: Credentials,
    token_url: []const u8,
    /// Refresh this many seconds before the access token expires.
    refresh_margin_s: i64,
    on_update: ?Listener,
    /// Why the last `accessToken` call failed, since the provider callback
    /// can only report `error.ApiKeyUnavailable`.
    last_error: ?Error = null,

    /// Called with the new credentials after every refresh so the app can
    /// save the rotated refresh token.
    pub const Listener = struct {
        ctx: ?*anyopaque = null,
        func: *const fn (ctx: ?*anyopaque, creds: *const Credentials) void,
    };

    pub const Options = struct {
        transport: ?transport_mod.Transport = null,
        token_url: []const u8 = token_endpoint,
        refresh_margin_s: i64 = 60,
        on_update: ?Listener = null,
    };

    /// Takes ownership of `creds`.
    pub fn init(gpa: Allocator, io: Io, creds: Credentials, options: Options) Allocator.Error!Session {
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
            .creds = creds,
            .token_url = options.token_url,
            .refresh_margin_s = options.refresh_margin_s,
            .on_update = options.on_update,
        };
    }

    pub fn deinit(self: *Session) void {
        self.creds.deinit(self.gpa);
        if (self.std_transport) |st| {
            st.deinit();
            self.gpa.destroy(st);
        }
        self.* = undefined;
    }

    /// Returns a valid access token, refreshing first when needed. Refuses
    /// when plan usage was not granted. Caller owns the result.
    pub fn accessToken(self: *Session, gpa: Allocator) Error![]u8 {
        try self.mutex.lock(self.io);
        defer self.mutex.unlock(self.io);
        self.last_error = null;
        return self.accessTokenLocked(gpa) catch |err| {
            self.last_error = err;
            return err;
        };
    }

    fn accessTokenLocked(self: *Session, gpa: Allocator) Error![]u8 {
        if (!self.creds.planUsageEnabled()) return error.PlanUsageNotGranted;
        const now = Io.Timestamp.now(self.io, .real).toSeconds();
        if (now + self.refresh_margin_s >= self.creds.expires_at) {
            try refresh(self.gpa, self.io, self.transport, &self.creds, .{ .token_url = self.token_url });
            if (self.on_update) |l| l.func(l.ctx, &self.creds);
            if (!self.creds.planUsageEnabled()) return error.PlanUsageNotGranted;
        }
        return gpa.dupe(u8, self.creds.access_token);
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

    /// Serves requests until one hits `/auth/callback`, then validates it
    /// with `sign_in`. Other paths get a 404 and are ignored.
    pub fn wait(self: *CallbackServer, io: Io, sign_in: *const SignIn) !Callback {
        while (true) {
            const stream = try self.server.accept(io);
            defer stream.close(io);
            var rbuf: [8192]u8 = undefined;
            var reader = stream.reader(io, &rbuf);
            var wbuf: [512]u8 = undefined;
            var writer = stream.writer(io, &wbuf);
            const w = &writer.interface;

            const line = reader.interface.takeDelimiterInclusive('\n') catch continue;
            // Drain headers so the browser sees a clean response.
            while (true) {
                const h = reader.interface.takeDelimiterInclusive('\n') catch break;
                if (std.mem.trim(u8, h, "\r\n").len == 0) break;
            }

            var parts = std.mem.tokenizeScalar(u8, std.mem.trim(u8, line, "\r\n"), ' ');
            const method = parts.next() orelse "";
            const target = parts.next() orelse "";
            const path, const query = std.mem.cutScalar(u8, target, '?') orelse .{ target, "" };
            if (!std.mem.eql(u8, method, "GET") or !std.mem.eql(u8, path, callback_path)) {
                respond(w, "404 Not Found", "Not found.") catch {};
                continue;
            }

            const result = sign_in.handleCallback(query);
            if (result) |_| {
                respond(w, "200 OK", "Signed in. You can close this window.") catch {};
            } else |_| {
                respond(w, "400 Bad Request", "Sign in failed. You can close this window.") catch {};
            }
            return result;
        }
    }

    fn respond(w: *Io.Writer, status: []const u8, text: []const u8) !void {
        try w.print("HTTP/1.1 {s}\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Length: {d}\r\nConnection: close\r\n\r\n{s}", .{ status, text.len, text });
        try w.flush();
    }
};

// Tests

const testing = std.testing;
const MockTransport = transport_mod.MockTransport;

const fixed_state: RandomToken = @splat('s');
const fixed_nonce: RandomToken = @splat('n');
const fixed_verifier: RandomToken = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk".*;

fn testSignIn(options: SignInOptions) !SignIn {
    return SignIn.initWithRandom(testing.allocator, options, fixed_state, fixed_nonce, fixed_verifier);
}

/// Builds an unsigned JWT with the given JSON payload.
fn fakeJwt(gpa: Allocator, payload: []const u8) ![]u8 {
    const enc = std.base64.url_safe_no_pad.Encoder;
    const buf = try gpa.alloc(u8, enc.calcSize(payload.len));
    defer gpa.free(buf);
    return std.fmt.allocPrint(gpa, "eyJhbGciOiJSUzI1NiJ9.{s}.sig", .{enc.encode(buf, payload)});
}

fn idTokenFor(gpa: Allocator, aud: []const u8, nonce: []const u8) ![]u8 {
    const payload = try std.fmt.allocPrint(gpa,
        \\{{"iss":"https://auth.openai.com","aud":"{s}","sub":"user-123","email":"a@example.com","exp":9999999999,"nonce":"{s}"}}
    , .{ aud, nonce });
    defer gpa.free(payload);
    return fakeJwt(gpa, payload);
}

fn tokenBody(gpa: Allocator, id_token: ?[]const u8, scope: []const u8) ![]u8 {
    if (id_token) |t| return std.fmt.allocPrint(gpa,
        \\{{"access_token":"at-1","refresh_token":"rt-1","id_token":"{s}","token_type":"Bearer","expires_in":3600,"scope":"{s}","earliest_refresh_at":123}}
    , .{ t, scope });
    return std.fmt.allocPrint(gpa,
        \\{{"access_token":"at-2","refresh_token":"rt-2","expires_in":3600,"scope":"{s}"}}
    , .{scope});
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

test "exchange posts the form and returns credentials" {
    const gpa = testing.allocator;
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    const idt = try idTokenFor(gpa, "oaiapp_new", &fixed_nonce);
    defer gpa.free(idt);
    const body = try tokenBody(gpa, idt, default_scope);
    defer gpa.free(body);
    try mock.reply(.{ .body = body });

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
}

test "exchange enforces the plan scope and ID token checks" {
    const gpa = testing.allocator;
    var s = try testSignIn(.{ .client_id = "oaiapp_x", .host_id = "h" });
    defer s.deinit();
    var cb = try s.handleCallback("code=c&state=" ++ fixed_state);
    defer cb.deinit(gpa);
    const good_id = try idTokenFor(gpa, "oaiapp_x", &fixed_nonce);
    defer gpa.free(good_id);

    {
        var mock: MockTransport = .init(gpa);
        defer mock.deinit();
        const body = try tokenBody(gpa, good_id, "openid profile email");
        defer gpa.free(body);
        try mock.reply(.{ .body = body });
        try mock.reply(.{ .body = body });
        try testing.expectError(error.PlanUsageNotGranted, s.exchange(testing.io, mock.transport(), &cb, .{}));
        // Identity-only sign-in can still be kept on request.
        var creds = try s.exchange(testing.io, mock.transport(), &cb, .{ .require_plan_scope = false });
        defer creds.deinit(gpa);
        try testing.expect(!creds.planUsageEnabled());
    }
    const bad_tokens = [_][]const u8{
        try idTokenFor(gpa, "oaiapp_other", &fixed_nonce),
        try idTokenFor(gpa, "oaiapp_x", "wrong-nonce"),
        try fakeJwt(gpa, "{\"iss\":\"https://evil\",\"aud\":\"oaiapp_x\",\"sub\":\"u\",\"exp\":9999999999,\"nonce\":\"" ++ fixed_nonce ++ "\"}"),
        try fakeJwt(gpa, "{\"iss\":\"https://auth.openai.com\",\"aud\":\"oaiapp_x\",\"sub\":\"u\",\"exp\":1,\"nonce\":\"" ++ fixed_nonce ++ "\"}"),
        try gpa.dupe(u8, "not-a-jwt"),
    };
    defer for (bad_tokens) |t| gpa.free(t);
    for (bad_tokens) |t| {
        var mock: MockTransport = .init(gpa);
        defer mock.deinit();
        const body = try tokenBody(gpa, t, default_scope);
        defer gpa.free(body);
        try mock.reply(.{ .body = body });
        try testing.expectError(error.InvalidTokenResponse, s.exchange(testing.io, mock.transport(), &cb, .{}));
    }
    // aud may be an array.
    const arr = try fakeJwt(gpa, "{\"iss\":\"https://auth.openai.com\",\"aud\":[\"x\",\"oaiapp_x\"],\"sub\":\"u\",\"exp\":9999999999,\"nonce\":\"" ++ fixed_nonce ++ "\"}");
    defer gpa.free(arr);
    var claims = try validateIdToken(gpa, arr, "oaiapp_x", &fixed_nonce, 0);
    claims.deinit();
}

fn signInAllocFailures(gpa: Allocator) !void {
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    const idt = try idTokenFor(gpa, "oaiapp_new", &fixed_nonce);
    defer gpa.free(idt);
    const body = try tokenBody(gpa, idt, default_scope);
    defer gpa.free(body);
    try mock.reply(.{ .body = body });
    try mock.reply(.{ .body = body });

    var s = try SignIn.initWithRandom(gpa, .{ .host_id = "h", .app_name = "a" }, fixed_state, fixed_nonce, fixed_verifier);
    defer s.deinit();
    var cb = try s.handleCallback("code=c&scope=x&client_id=oaiapp_new&state=" ++ fixed_state);
    defer cb.deinit(gpa);
    var creds = try s.exchange(testing.io, mock.transport(), &cb, .{});
    defer creds.deinit(gpa);
    try refresh(gpa, testing.io, mock.transport(), &creds, .{});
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
    const body = try tokenBody(gpa, null, default_scope);
    defer gpa.free(body);
    try mock.reply(.{ .body = body });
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
    if (@hasDecl(Io.File.Permissions, "fromMode") and @import("builtin").os.tag != .windows) {
        const st = try tmp.dir.statFile(testing.io, "auth.json", .{});
        try testing.expectEqual(@as(std.posix.mode_t, 0o600), st.permissions.toMode() & 0o777);
    }
}

const UpdateCounter = struct {
    n: u32 = 0,
    fn onUpdate(ctx: ?*anyopaque, _: *const Credentials) void {
        const self: *UpdateCounter = @ptrCast(@alignCast(ctx.?));
        self.n += 1;
    }
};

test "Session feeds Client and refreshes near expiry" {
    const gpa = testing.allocator;
    var auth_mock: MockTransport = .init(gpa);
    defer auth_mock.deinit();
    const body = try tokenBody(gpa, null, default_scope);
    defer gpa.free(body);
    try auth_mock.reply(.{ .body = body });

    var updates: UpdateCounter = .{};
    // Expires in 30s, inside the 60s margin, so the first use refreshes.
    const now = Io.Timestamp.now(testing.io, .real).toSeconds();
    var session = try Session.init(gpa, testing.io, try testCreds(now + 30, default_scope), .{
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
    try testing.expectEqual(@as(?Error, error.PlanUsageNotGranted), session.last_error);
    try testing.expectEqual(@as(usize, 0), mock.requests.items.len);
}

fn sendCallback(port: u16, target: []const u8, out: *[512]u8, out_len: *usize) void {
    const io = testing.io;
    const addr: Io.net.IpAddress = Io.net.IpAddress.parse("127.0.0.1", port) catch return;
    const stream = addr.connect(io, .{ .mode = .stream }) catch return;
    defer stream.close(io);
    var wbuf: [512]u8 = undefined;
    var writer = stream.writer(io, &wbuf);
    writer.interface.print("GET {s} HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n", .{target}) catch return;
    writer.interface.flush() catch return;
    var rbuf: [512]u8 = undefined;
    var reader = stream.reader(io, &rbuf);
    out_len.* = reader.interface.readSliceShort(out) catch 0;
}

test "CallbackServer ignores other paths and returns the validated callback" {
    const io = testing.io;
    var server = try CallbackServer.listen(io, 0);
    defer server.deinit(io);
    var s = try testSignIn(.{ .client_id = "oaiapp_x", .host_id = "h", .port = server.port() });
    defer s.deinit();

    var r1: [512]u8 = undefined;
    var r1_len: usize = 0;
    var r2: [512]u8 = undefined;
    var r2_len: usize = 0;
    const t = try std.Thread.spawn(.{}, struct {
        fn run(p: u16, a: *[512]u8, al: *usize, b: *[512]u8, bl: *usize) void {
            sendCallback(p, "/favicon.ico", a, al);
            sendCallback(p, callback_path ++ "?code=abc&state=" ++ fixed_state, b, bl);
        }
    }.run, .{ server.port(), &r1, &r1_len, &r2, &r2_len });

    var cb = try server.wait(io, &s);
    defer cb.deinit(testing.allocator);
    t.join();
    try testing.expectEqualStrings("abc", cb.code);
    try testing.expectEqualStrings("oaiapp_x", cb.client_id);
    try testing.expect(std.mem.startsWith(u8, r1[0..r1_len], "HTTP/1.1 404"));
    try testing.expect(std.mem.startsWith(u8, r2[0..r2_len], "HTTP/1.1 200"));
}
