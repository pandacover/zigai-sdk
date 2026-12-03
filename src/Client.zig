//! The OpenAI API client, ported from openai-node's `OpenAI` class.
//!
//! Handles auth headers, base URL, retries with backoff, error mapping,
//! JSON encoding and decoding, and streaming. Resource methods live in
//! `chat`, `responses`, `embeddings` and `models`.

const Client = @This();

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const errors = @import("errors.zig");
const retry = @import("retry.zig");
const transport_mod = @import("transport.zig");
const sse = @import("sse.zig");
const pagination = @import("pagination.zig");
const query = @import("query.zig");
const multipart = @import("multipart.zig");
const log = @import("log.zig");
const webhooks = @import("webhooks.zig");

pub const version = "0.1.0";
pub const default_base_url = "https://api.openai.com/v1";
/// Largest single JSON string value (e.g. base64 image data) we accept in
/// a non-streaming response. The body itself is parsed as it arrives.
pub const max_body_len = 64 * 1024 * 1024;
/// Same default as openai-node: 10 minutes.
pub const default_timeout_ms: u64 = 10 * 60 * 1000;

/// Supplies an API key (or OAuth access token) for each request, like
/// passing a function as `apiKey` in openai-node. It is called before every
/// attempt, including retries, so it can return a freshly refreshed token.
pub const ApiKeyProvider = struct {
    ctx: ?*anyopaque = null,
    /// Returns a non-empty key owned by the caller (allocated with `gpa`).
    /// Return `error.ApiKeyUnavailable` when no key can be produced.
    getFn: *const fn (ctx: ?*anyopaque, gpa: Allocator) GetError![]u8,

    pub const GetError = error{ApiKeyUnavailable} || Allocator.Error || Io.Cancelable;

    pub fn get(self: ApiKeyProvider, gpa: Allocator) GetError![]u8 {
        const key = try self.getFn(self.ctx, gpa);
        if (key.len == 0) {
            gpa.free(key);
            return error.ApiKeyUnavailable;
        }
        return key;
    }
};

pub const Options = struct {
    /// Defaults to `OPENAI_API_KEY` when using `initFromEnv`.
    api_key: ?[]const u8 = null,
    /// Called for a key before every request. Takes precedence over `api_key`.
    api_key_provider: ?ApiKeyProvider = null,
    /// Used by the admin endpoints (`client.admin()`). Env: `OPENAI_ADMIN_KEY`.
    /// A client may be created with only this key.
    admin_api_key: ?[]const u8 = null,
    /// Sent as `OpenAI-Organization`. Env: `OPENAI_ORG_ID`.
    organization: ?[]const u8 = null,
    /// Sent as `OpenAI-Project`. Env: `OPENAI_PROJECT_ID`.
    project: ?[]const u8 = null,
    /// Env: `OPENAI_BASE_URL`.
    base_url: ?[]const u8 = null,
    /// How many times to retry a failed request. Same default as openai-node.
    max_retries: u32 = 2,
    /// Added to every request.
    default_headers: []const std.http.Header = &.{},
    /// Custom HTTP layer. Defaults to `std.http.Client`.
    transport: ?transport_mod.Transport = null,
    /// How long to wait for response headers on each attempt, in ms. A
    /// timeout fails the attempt with `error.Timeout`, which is retried.
    /// 0 waits forever. Reading the body (streaming or not) is not limited
    /// once the headers arrive, same as openai-node.
    timeout_ms: u64 = default_timeout_ms,
    /// Env: `OPENAI_LOG`. Same `warn` default as openai-node.
    log_level: ?log.Level = null,
    /// Where log messages go. Defaults to `std.log` with scope `.zigai`.
    logger: log.Logger = .default,
    /// Used by `webhooks.verifySignature`/`unwrap` when no secret is given.
    /// Env: `OPENAI_WEBHOOK_SECRET`.
    webhook_secret: ?[]const u8 = null,
};

/// Per-request overrides, like openai-node's `RequestOptions`.
pub const RequestOptions = struct {
    max_retries: ?u32 = null,
    extra_headers: []const std.http.Header = &.{},
    /// Filled with details when the request fails with an API error.
    error_info: ?*errors.ErrorInfo = null,
    /// Overrides `Options.timeout_ms` for this request.
    timeout_ms: ?u64 = null,
    /// Filled with the raw status and headers of the successful response,
    /// like openai-node's `.withResponse()`.
    response_info: ?*ResponseInfo = null,
    /// Which key goes in the `Authorization` header.
    auth: Auth = .api_key,
};

/// Status and headers of a successful response. Owns its strings; call
/// `deinit`. Get the raw body itself with `Client.send`.
pub const ResponseInfo = struct {
    arena: ?std.heap.ArenaAllocator = null,
    status: u16 = 0,
    headers: []const std.http.Header = &.{},
    /// Value of the `x-request-id` header.
    request_id: ?[]const u8 = null,

    pub fn deinit(self: *ResponseInfo) void {
        if (self.arena) |*a| a.deinit();
        self.* = .{};
    }

    /// Case-insensitive header lookup.
    pub fn header(self: *const ResponseInfo, name: []const u8) ?[]const u8 {
        for (self.headers) |h| {
            if (std.ascii.eqlIgnoreCase(h.name, name)) return h.value;
        }
        return null;
    }

    fn set(self: *ResponseInfo, gpa: Allocator, res: *const transport_mod.Response) Allocator.Error!void {
        self.deinit();
        self.arena = .init(gpa);
        const a = self.arena.?.allocator();
        const headers = try a.alloc(std.http.Header, res.headers.len);
        for (res.headers, headers) |src, *dst| {
            dst.* = .{ .name = try a.dupe(u8, src.name), .value = try a.dupe(u8, src.value) };
        }
        self.status = res.status;
        self.headers = headers;
        self.request_id = self.header("x-request-id");
    }
};

/// Authentication schemes, like openai-node's `bearerAuth` and
/// `adminAPIKeyAuth`.
pub const Auth = enum { api_key, admin_api_key };

pub const Error = errors.Error || Allocator.Error || Io.Cancelable;

gpa: Allocator,
io: Io,
/// Static key, if any. Unused while `api_key_provider` is set.
api_key: ?[]const u8,
api_key_provider: ?ApiKeyProvider,
admin_api_key: ?[]const u8,
organization: ?[]const u8,
project: ?[]const u8,
base_url: []const u8,
max_retries: u32,
default_headers: []const std.http.Header,
timeout_ms: u64,
log_level: log.Level,
logger: log.Logger,
webhook_secret: ?[]const u8,
transport: transport_mod.Transport,
std_transport: ?*transport_mod.StdTransport,

/// Creates a client. One of `options.api_key`, `options.api_key_provider`
/// or `options.admin_api_key` is required.
pub fn init(gpa: Allocator, io: Io, options: Options) Error!Client {
    if (options.api_key == null and options.api_key_provider == null and options.admin_api_key == null)
        return error.MissingApiKey;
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
        .api_key = options.api_key,
        .api_key_provider = options.api_key_provider,
        .admin_api_key = options.admin_api_key,
        .organization = options.organization,
        .project = options.project,
        .base_url = std.mem.trimEnd(u8, options.base_url orelse default_base_url, "/"),
        .max_retries = options.max_retries,
        .default_headers = options.default_headers,
        .timeout_ms = options.timeout_ms,
        .log_level = options.log_level orelse .warn,
        .logger = options.logger,
        .webhook_secret = options.webhook_secret,
        .transport = t,
        .std_transport = std_transport,
    };
}

/// Like `init`, but fills unset options from `OPENAI_API_KEY`,
/// `OPENAI_ADMIN_KEY`, `OPENAI_BASE_URL`, `OPENAI_ORG_ID`, `OPENAI_PROJECT_ID`,
/// `OPENAI_LOG` and `OPENAI_WEBHOOK_SECRET`.
/// The returned client borrows strings from `env`.
pub fn initFromEnv(gpa: Allocator, io: Io, env: *const std.process.Environ.Map, options: Options) Error!Client {
    var o = options;
    if (o.api_key == null) o.api_key = env.get("OPENAI_API_KEY");
    if (o.admin_api_key == null) o.admin_api_key = env.get("OPENAI_ADMIN_KEY");
    if (o.base_url == null) o.base_url = env.get("OPENAI_BASE_URL");
    if (o.organization == null) o.organization = env.get("OPENAI_ORG_ID");
    if (o.project == null) o.project = env.get("OPENAI_PROJECT_ID");
    if (o.webhook_secret == null) o.webhook_secret = env.get("OPENAI_WEBHOOK_SECRET");
    var bad_log_env: ?[]const u8 = null;
    if (o.log_level == null) if (env.get("OPENAI_LOG")) |v| {
        o.log_level = log.Level.parse(v);
        if (o.log_level == null) bad_log_env = v;
    };
    var client = try init(gpa, io, o);
    if (bad_log_env) |v| client.logf(.warn, "OPENAI_LOG has unknown value \"{s}\"; expected off, error, warn, info or debug", .{v});
    return client;
}

pub fn deinit(self: *Client) void {
    if (self.std_transport) |st| {
        st.deinit();
        self.gpa.destroy(st);
    }
    self.* = undefined;
}

// Resource accessors, mirroring `client.chat.completions`, `client.models`...

pub fn chat(self: *Client) @import("resources/chat.zig").Chat {
    return .{ .client = self };
}
pub fn responses(self: *Client) @import("resources/responses.zig").Responses {
    return .{ .client = self };
}
pub fn embeddings(self: *Client) @import("resources/embeddings.zig").Embeddings {
    return .{ .client = self };
}
pub fn models(self: *Client) @import("resources/models.zig").Models {
    return .{ .client = self };
}
pub fn admin(self: *Client) @import("resources/admin/admin.zig").Admin {
    return .{ .client = self };
}
pub fn skills(self: *Client) @import("resources/skills/skills.zig").Skills {
    return .{ .client = self };
}
pub fn safety(self: *Client) @import("resources/safety/safety.zig").Safety {
    return .{ .client = self };
}
pub fn decisions(self: *Client) @import("resources/decisions.zig").Decisions {
    return .{ .client = self };
}
pub fn contentProvenanceChecks(self: *Client) @import("resources/content_provenance_checks.zig").ContentProvenanceChecks {
    return .{ .client = self };
}
pub fn moderations(self: *Client) @import("resources/moderations.zig").Moderations {
    return .{ .client = self };
}
pub fn completions(self: *Client) @import("resources/completions.zig").Completions {
    return .{ .client = self };
}
pub fn batches(self: *Client) @import("resources/batches.zig").Batches {
    return .{ .client = self };
}
pub fn fineTuning(self: *Client) @import("resources/fine_tuning.zig").FineTuning {
    return .{ .client = self };
}
pub fn evals(self: *Client) @import("resources/evals.zig").Evals {
    return .{ .client = self };
}
pub fn files(self: *Client) @import("resources/files.zig").Files {
    return .{ .client = self };
}
pub fn uploads(self: *Client) @import("resources/uploads.zig").Uploads {
    return .{ .client = self };
}
pub fn images(self: *Client) @import("resources/images.zig").Images {
    return .{ .client = self };
}
pub fn audio(self: *Client) @import("resources/audio.zig").Audio {
    return .{ .client = self };
}
pub fn videos(self: *Client) @import("resources/videos.zig").Videos {
    return .{ .client = self };
}
pub fn vectorStores(self: *Client) @import("resources/vector_stores.zig").VectorStores {
    return .{ .client = self };
}
pub fn containers(self: *Client) @import("resources/containers.zig").Containers {
    return .{ .client = self };
}
pub fn conversations(self: *Client) @import("resources/conversations.zig").Conversations {
    return .{ .client = self };
}
pub fn beta(self: *Client) @import("resources/beta.zig").Beta {
    return .{ .client = self };
}
pub fn realtime(self: *Client) @import("resources/realtime.zig").Realtime {
    return .{ .client = self };
}
pub fn live(self: *Client) @import("resources/live.zig").Live {
    return .{ .client = self };
}

// Core request plumbing.

/// Sends a request with retries and returns the successful response.
/// `body` is sent as JSON. Non-2xx responses become errors. Caller must
/// `close` the response.
pub fn send(
    self: *Client,
    method: std.http.Method,
    path: []const u8,
    body: ?[]const u8,
    opts: RequestOptions,
) Error!*transport_mod.Response {
    return self.sendBody(method, path, if (body) |b| .{ .json = b } else .none, opts);
}

/// A request body for `sendBody`.
pub const Body = union(enum) {
    none,
    /// Sent with `Content-Type: application/json` unless overridden.
    json: []const u8,
    /// Sent as these slices joined, without copying them, with this exact
    /// content type (used for multipart uploads).
    parts: struct { content_type: []const u8, parts: []const []const u8 },
};

/// Like `send`, for any `Body`.
pub fn sendBody(
    self: *Client,
    method: std.http.Method,
    path: []const u8,
    body: Body,
    opts: RequestOptions,
) Error!*transport_mod.Response {
    const url = try std.fmt.allocPrint(self.gpa, "{s}{s}", .{ self.base_url, path });
    defer self.gpa.free(url);

    var auth = try self.authHeader(self.gpa, opts);
    defer if (auth) |a| self.gpa.free(a);

    const max_retries = opts.max_retries orelse self.max_retries;
    const timeout_ms = opts.timeout_ms orelse self.timeout_ms;
    var retries_remaining = max_retries;

    var headers: std.ArrayList(std.http.Header) = .empty;
    defer headers.deinit(self.gpa);
    var retry_count_buf: [16]u8 = undefined;
    var timeout_buf: [24]u8 = undefined;
    const timeout_header = std.fmt.bufPrint(&timeout_buf, "{d}", .{timeout_ms / 1000}) catch unreachable;

    // Not an API request id, just for correlating local log lines.
    var log_id_bytes: [3]u8 = undefined;
    self.io.random(&log_id_bytes);
    const log_id = std.fmt.bytesToHex(log_id_bytes, .lower);
    const m = @tagName(method);

    while (true) {
        headers.clearRetainingCapacity();
        const attempt = max_retries - retries_remaining;
        // A provider is asked again on every attempt so retries pick up a
        // refreshed token, matching openai-node.
        if (attempt > 0 and opts.auth == .api_key and self.api_key_provider != null) {
            if (auth) |a| self.gpa.free(a);
            auth = null;
            auth = try self.authHeader(self.gpa, opts);
        }
        const retry_count = std.fmt.bufPrint(&retry_count_buf, "{d}", .{attempt}) catch unreachable;
        if (auth) |a| try headers.append(self.gpa, .{ .name = "Authorization", .value = a });
        try headers.appendSlice(self.gpa, &.{
            .{ .name = "Accept", .value = "application/json" },
            .{ .name = "User-Agent", .value = "zigai-sdk/" ++ version },
            .{ .name = "X-Stainless-Retry-Count", .value = retry_count },
        });
        if (timeout_ms > 0) try headers.append(self.gpa, .{ .name = "X-Stainless-Timeout", .value = timeout_header });
        if (body == .json) try headers.append(self.gpa, .{ .name = "Content-Type", .value = "application/json" });
        if (self.organization) |org| try headers.append(self.gpa, .{ .name = "OpenAI-Organization", .value = org });
        if (self.project) |p| try headers.append(self.gpa, .{ .name = "OpenAI-Project", .value = p });
        try appendOverriding(self.gpa, &headers, self.default_headers);
        try appendOverriding(self.gpa, &headers, opts.extra_headers);
        // The multipart boundary must win over any caller Content-Type.
        if (body == .parts) try appendOverriding(self.gpa, &headers, &.{.{ .name = "Content-Type", .value = body.parts.content_type }});

        self.logf(.debug, "[log_{s}] sending request {s} {s} (attempt {d})", .{ &log_id, m, url, attempt + 1 });
        const start = Io.Timestamp.now(self.io, .awake);

        const res = self.sendTimed(.{
            .method = method,
            .url = url,
            .headers = headers.items,
            .body = if (body == .json) body.json else null,
            .body_parts = if (body == .parts) body.parts.parts else &.{},
        }, timeout_ms) catch |err| switch (err) {
            error.ApiConnection, error.Timeout => {
                const what = if (err == error.Timeout) "timed out" else "failed";
                if (retries_remaining > 0) {
                    self.logf(.info, "[log_{s}] connection {s} - retrying, {d} attempts remaining", .{ &log_id, what, retries_remaining });
                    try self.sleepMs(self.retryDelayMs(&.{}, retries_remaining, max_retries));
                    retries_remaining -= 1;
                    continue;
                }
                self.logf(.info, "[log_{s}] connection {s} - error; no more retries left", .{ &log_id, what });
                if (opts.error_info) |info| try info.set(self.gpa, null, "", null);
                return err;
            },
            else => |e| return e,
        };
        const elapsed_ms = start.untilNow(self.io, .awake).toMilliseconds();

        if (res.status >= 200 and res.status < 300) {
            self.logf(.info, "[log_{s}] {s} {s} succeeded with status {d} in {d}ms", .{ &log_id, m, url, res.status, elapsed_ms });
            if (opts.response_info) |info| info.set(self.gpa, res) catch |err| {
                res.close();
                return err;
            };
            return res;
        }

        const should_retry = retry.shouldRetry(res.status, res.headers);
        if (retries_remaining > 0 and should_retry) {
            self.logf(.info, "[log_{s}] {s} {s} failed with status {d} in {d}ms - retrying, {d} attempts remaining", .{ &log_id, m, url, res.status, elapsed_ms, retries_remaining });
            const delay = self.retryDelayMs(res.headers, retries_remaining, max_retries);
            // Drain the (small) error body so the connection can be reused.
            _ = res.body.discardRemaining() catch {};
            res.close();
            try self.sleepMs(delay);
            retries_remaining -= 1;
            continue;
        }
        self.logf(.info, "[log_{s}] {s} {s} failed with status {d} in {d}ms - {s}", .{
            &log_id, m, url, res.status, elapsed_ms, if (should_retry) "error; no more retries left" else "error; not retryable",
        });

        defer res.close();
        // Always read the body: it fills ErrorInfo and lets the connection
        // be reused. A read failure just leaves the message empty.
        const err_body: ?[]u8 = res.readAll(self.gpa, 1024 * 1024) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            error.ReadFailed, error.StreamTooLong => null,
        };
        defer if (err_body) |b| self.gpa.free(b);
        if (opts.error_info) |info| {
            try info.set(self.gpa, res.status, err_body orelse "", res.header("x-request-id"));
        }
        return errors.fromStatus(res.status);
    }
}

const TimedSendError = transport_mod.SendError || error{Timeout};

/// Sends one attempt, failing with `error.Timeout` if the response head
/// does not arrive within `timeout_ms` (0 = no limit). The transport call
/// runs as a concurrent task that is canceled on timeout. When the `Io`
/// cannot run tasks concurrently, the request is sent without a timeout.
fn sendTimed(self: *Client, req: transport_mod.Request, timeout_ms: u64) TimedSendError!*transport_mod.Response {
    if (timeout_ms == 0) return self.transport.send(req);
    const io = self.io;
    const Result = union(enum) {
        sent: transport_mod.SendError!*transport_mod.Response,
        timer: Io.Cancelable!void,
    };
    var buf: [2]Result = undefined;
    var sel: Io.Select(Result) = .init(io, &buf);
    sel.concurrent(.sent, transport_mod.Transport.send, .{ self.transport, req }) catch {
        self.logf(.warn, "cannot run requests concurrently on this Io; sending without the {d}ms timeout", .{timeout_ms});
        return self.transport.send(req);
    };
    // If the timer cannot start, we still wait for the send itself.
    sel.concurrent(.timer, Io.sleep, .{ io, .fromMilliseconds(@intCast(@min(timeout_ms, std.math.maxInt(i63)))), .awake }) catch
        self.logf(.warn, "cannot start the timeout timer on this Io; waiting without the {d}ms timeout", .{timeout_ms});

    const first = sel.await() catch |err| {
        drainSelect(&sel);
        return err;
    };
    drainSelect(&sel);
    return switch (first) {
        .sent => |r| r,
        .timer => |r| {
            try r;
            return error.Timeout;
        },
    };
}

/// Cancels the select's other task and closes any response it produced.
fn drainSelect(sel: anytype) void {
    while (sel.cancel()) |other| switch (other) {
        .sent => |r| if (r) |res| res.close() else |_| {},
        .timer => {},
    };
}

/// Returns the `Authorization` value ("Bearer <key>") for `opts.auth`, owned
/// by the caller. For `.api_key`, `api_key_provider` (if set) is asked for a
/// fresh key first. Returns null when the caller set its own `Authorization`
/// or `api-key` header in `default_headers` or `opts.extra_headers`, like
/// openai-node's `validateHeaders`. Fails with `MissingApiKey` otherwise
/// when the chosen key is not set.
pub fn authHeader(self: *const Client, gpa: Allocator, opts: RequestOptions) Error!?[]u8 {
    if (opts.auth == .api_key) if (self.api_key_provider) |provider| {
        const key = try provider.get(gpa);
        defer gpa.free(key);
        return try std.fmt.allocPrint(gpa, "Bearer {s}", .{key});
    };
    const key = switch (opts.auth) {
        .api_key => self.api_key,
        .admin_api_key => self.admin_api_key,
    } orelse {
        for ([_][]const std.http.Header{ self.default_headers, opts.extra_headers }) |hdrs| {
            for (hdrs) |h| {
                if (std.ascii.eqlIgnoreCase(h.name, "authorization") or std.ascii.eqlIgnoreCase(h.name, "api-key")) return null;
            }
        }
        return error.MissingApiKey;
    };
    return try std.fmt.allocPrint(gpa, "Bearer {s}", .{key});
}

/// Sends a request and parses the JSON response body into `T`.
pub fn request(
    self: *Client,
    comptime T: type,
    method: std.http.Method,
    path: []const u8,
    body: ?[]const u8,
    opts: RequestOptions,
) Error!std.json.Parsed(T) {
    return self.requestBody(T, method, path, if (body) |b| .{ .json = b } else .none, opts);
}

fn requestBody(self: *Client, comptime T: type, method: std.http.Method, path: []const u8, body: Body, opts: RequestOptions) Error!std.json.Parsed(T) {
    const res = try self.sendBody(method, path, body, opts);
    defer res.close();
    return parseBody(T, self.gpa, res.body);
}

/// Parses JSON straight from `reader` as it arrives, without buffering the
/// whole body first, like openai-node's streamed `response.json()`.
/// Bodies over `max_body_len` fail with `error.InvalidResponse`.
pub fn parseBody(comptime T: type, gpa: Allocator, reader: *Io.Reader) Error!std.json.Parsed(T) {
    return parseBodyLimit(T, gpa, reader, max_body_len);
}

fn parseBodyLimit(comptime T: type, gpa: Allocator, reader: *Io.Reader, limit: usize) Error!std.json.Parsed(T) {
    var buf: [4096]u8 = undefined;
    var limited = reader.limited(.limited(limit), &buf);
    var json_reader: std.json.Reader = .init(gpa, &limited.interface);
    defer json_reader.deinit();
    return std.json.parseFromTokenSource(T, gpa, &json_reader, .{
        .ignore_unknown_fields = true,
        .allocate = .alloc_always,
        .max_value_len = max_body_len,
    }) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        error.ReadFailed => error.ApiConnection,
        else => error.InvalidResponse,
    };
}

/// Serializes `params` to JSON (skipping null fields), POSTs it and parses
/// the response into `T`.
pub fn post(self: *Client, comptime T: type, path: []const u8, params: anytype, opts: RequestOptions) Error!std.json.Parsed(T) {
    const body = try encodeJson(self.gpa, params);
    defer self.gpa.free(body);
    return self.request(T, .POST, path, body, opts);
}

/// POSTs `params` and returns a stream of `T` events.
pub fn postStream(self: *Client, comptime T: type, path: []const u8, params: anytype, opts: RequestOptions) Error!sse.Stream(T) {
    const body = try encodeJson(self.gpa, params);
    defer self.gpa.free(body);
    var extra: std.ArrayList(std.http.Header) = .empty;
    defer extra.deinit(self.gpa);
    try extra.append(self.gpa, .{ .name = "Accept", .value = "text/event-stream" });
    try extra.appendSlice(self.gpa, opts.extra_headers);
    var o = opts;
    o.extra_headers = extra.items;
    const res = try self.send(.POST, path, body, o);
    return .init(self.gpa, res, opts.error_info);
}

/// GETs one page of a cursor-paginated list. `params` is a struct encoded
/// as the query string (see `query.withQuery`), e.g. `pagination.CursorParams`.
pub fn getList(
    self: *Client,
    comptime T: type,
    path: []const u8,
    params: anytype,
    opts: RequestOptions,
) Error!std.json.Parsed(pagination.CursorPage(T)) {
    const full = try query.withQuery(self.gpa, path, params);
    defer self.gpa.free(full);
    return self.request(pagination.CursorPage(T), .GET, full, null, opts);
}

/// Returns an iterator over every item of a cursor-paginated list,
/// fetching pages lazily. `params` must have an `after` field. The
/// iterator borrows `path`, `params` and `opts`; call `deinit` on it.
pub fn list(
    self: *Client,
    comptime T: type,
    path: []const u8,
    params: anytype,
    opts: RequestOptions,
) pagination.Iterator(T, @TypeOf(params)) {
    return .{ .client = self, .path = path, .params = params, .opts = opts };
}

/// Encodes `params` as `multipart/form-data` (see `multipart.zig`), POSTs
/// it and parses the response into `T`. Use `multipart.File` fields for
/// file parts.
pub fn postMultipart(self: *Client, comptime T: type, path: []const u8, params: anytype, opts: RequestOptions) Error!std.json.Parsed(T) {
    const form = try multipart.encode(self.gpa, self.io, params);
    defer form.deinit(self.gpa);
    return self.requestBody(T, .POST, path, .{ .parts = .{ .content_type = form.content_type, .parts = form.parts } }, opts);
}

/// `webhooks.verifySignature` using `secret`, or the client's
/// `webhook_secret` when null.
pub fn verifyWebhook(self: *const Client, payload: []const u8, headers: []const std.http.Header, secret: ?[]const u8, options: webhooks.Options) webhooks.Error!void {
    const s = secret orelse self.webhook_secret orelse return error.MissingWebhookSecret;
    return webhooks.verifySignature(self.io, payload, headers, s, options);
}

/// `webhooks.unwrap` using `secret`, or the client's `webhook_secret` when
/// null. `T` is usually `webhooks.Event`.
pub fn unwrapWebhook(
    self: *const Client,
    comptime T: type,
    payload: []const u8,
    headers: []const std.http.Header,
    secret: ?[]const u8,
    options: webhooks.Options,
) (webhooks.Error || Allocator.Error || error{InvalidResponse})!std.json.Parsed(T) {
    const s = secret orelse self.webhook_secret orelse return error.MissingWebhookSecret;
    return webhooks.unwrap(T, self.gpa, self.io, payload, headers, s, options);
}

pub fn encodeJson(gpa: Allocator, value: anytype) Allocator.Error![]u8 {
    return std.json.Stringify.valueAlloc(gpa, value, .{ .emit_null_optional_fields = false });
}

/// Percent-encodes a path segment such as a model or response id.
/// Rejects "", "." and "..", which would change the endpoint.
pub fn pathSegment(gpa: Allocator, segment: []const u8) error{ OutOfMemory, InvalidPathSegment }![]u8 {
    if (segment.len == 0 or std.mem.eql(u8, segment, ".") or std.mem.eql(u8, segment, ".."))
        return error.InvalidPathSegment;
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    for (segment) |c| {
        if (std.ascii.isAlphanumeric(c) or std.mem.findScalar(u8, "-._~:@", c) != null) {
            try out.append(gpa, c);
        } else {
            try out.print(gpa, "%{X:0>2}", .{c});
        }
    }
    return out.toOwnedSlice(gpa);
}

/// Formats and logs a message if `level` passes `self.log_level`. Long
/// messages are truncated.
pub fn logf(self: *const Client, level: log.Level, comptime fmt: []const u8, args: anytype) void {
    if (!self.log_level.enabled(level)) return;
    var buf: [2048]u8 = undefined;
    const msg = std.fmt.bufPrint(&buf, fmt, args) catch blk: {
        @memcpy(buf[buf.len - 3 ..], "...");
        break :blk buf[0..];
    };
    self.logger.log(level, msg);
}

fn retryDelayMs(self: *Client, headers: []const std.http.Header, retries_remaining: u32, max_retries: u32) u64 {
    var rnd: [8]u8 = undefined;
    self.io.random(&rnd);
    const jitter = @as(f64, @floatFromInt(std.mem.readInt(u64, &rnd, .little) >> 11)) / @as(f64, 1 << 53);
    const now_ms = std.Io.Timestamp.now(self.io, .real).toMilliseconds();
    return retry.delayMs(headers, retries_remaining, max_retries, jitter, now_ms);
}

fn sleepMs(self: *Client, ms: u64) Io.Cancelable!void {
    if (ms == 0) return;
    try self.io.sleep(.fromMilliseconds(@intCast(ms)), .awake);
}

/// Appends `extra`, replacing headers with the same name (case-insensitive).
fn appendOverriding(gpa: Allocator, out: *std.ArrayList(std.http.Header), extra: []const std.http.Header) Allocator.Error!void {
    outer: for (extra) |h| {
        for (out.items) |*existing| {
            if (std.ascii.eqlIgnoreCase(existing.name, h.name)) {
                existing.* = h;
                continue :outer;
            }
        }
        try out.append(gpa, h);
    }
}

// Tests

const testing = std.testing;
const MockTransport = transport_mod.MockTransport;

fn testClient(mock: *MockTransport, options: Options) !Client {
    var o = options;
    if (o.api_key == null) o.api_key = "sk-test";
    o.transport = mock.transport();
    return init(testing.allocator, testing.io, o);
}

test "init requires an API key" {
    try testing.expectError(error.MissingApiKey, init(testing.allocator, testing.io, .{}));
}

test "initFromEnv reads OPENAI_* variables" {
    var env: std.process.Environ.Map = .init(testing.allocator);
    defer env.deinit();
    try env.put("OPENAI_API_KEY", "sk-env");
    try env.put("OPENAI_BASE_URL", "http://localhost:8080/v1/");
    try env.put("OPENAI_ORG_ID", "org-1");
    try env.put("OPENAI_PROJECT_ID", "proj-1");

    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var client = try initFromEnv(testing.allocator, testing.io, &env, .{ .transport = mock.transport() });
    defer client.deinit();
    try testing.expectEqualStrings("sk-env", client.api_key.?);
    try testing.expectEqualStrings("http://localhost:8080/v1", client.base_url);
    try testing.expectEqualStrings("org-1", client.organization.?);
    try testing.expectEqualStrings("proj-1", client.project.?);

    // Explicit options win over the environment.
    var client2 = try initFromEnv(testing.allocator, testing.io, &env, .{ .api_key = "sk-explicit", .transport = mock.transport() });
    defer client2.deinit();
    try testing.expectEqualStrings("sk-explicit", client2.api_key.?);
}

test "send sets auth and default headers" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{}" });
    var client = try testClient(&mock, .{
        .organization = "org-1",
        .project = "proj-1",
        .default_headers = &.{.{ .name = "X-Custom", .value = "a" }},
    });
    defer client.deinit();

    const res = try client.send(.POST, "/things", "{}", .{ .extra_headers = &.{.{ .name = "x-custom", .value = "b" }} });
    res.close();

    const req = mock.requests.items[0];
    try testing.expectEqual(std.http.Method.POST, req.method);
    try testing.expectEqualStrings("https://api.openai.com/v1/things", req.url);
    try testing.expectEqualStrings("Bearer sk-test", req.header("authorization").?);
    try testing.expectEqualStrings("org-1", req.header("OpenAI-Organization").?);
    try testing.expectEqualStrings("proj-1", req.header("OpenAI-Project").?);
    try testing.expectEqualStrings("application/json", req.header("Content-Type").?);
    try testing.expectEqualStrings("0", req.header("X-Stainless-Retry-Count").?);
    try testing.expectEqualStrings("600", req.header("X-Stainless-Timeout").?);
    // Per-request header overrides the client default.
    try testing.expectEqualStrings("b", req.header("X-Custom").?);
}

const CountingProvider = struct {
    calls: u32 = 0,
    fail: bool = false,

    fn get(ctx: ?*anyopaque, gpa: Allocator) ApiKeyProvider.GetError![]u8 {
        const self: *CountingProvider = @ptrCast(@alignCast(ctx.?));
        if (self.fail) return error.ApiKeyUnavailable;
        self.calls += 1;
        return std.fmt.allocPrint(gpa, "sk-dyn-{d}", .{self.calls});
    }

    fn provider(self: *CountingProvider) ApiKeyProvider {
        return .{ .ctx = self, .getFn = get };
    }
};

test "api_key_provider is called before every attempt" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .status = 500, .headers = &.{.{ .name = "retry-after-ms", .value = "1" }} });
    try mock.reply(.{ .body = "{}" });
    try mock.reply(.{ .body = "{}" });
    var p: CountingProvider = .{};
    // No static key needed when a provider is set; it also wins over one.
    var client = try init(testing.allocator, testing.io, .{
        .api_key = "sk-static",
        .api_key_provider = p.provider(),
        .transport = mock.transport(),
    });
    defer client.deinit();

    (try client.send(.GET, "/models", null, .{})).close();
    (try client.send(.GET, "/models", null, .{})).close();
    try testing.expectEqual(@as(u32, 3), p.calls);
    try testing.expectEqualStrings("Bearer sk-dyn-1", mock.requests.items[0].header("Authorization").?);
    try testing.expectEqualStrings("Bearer sk-dyn-2", mock.requests.items[1].header("Authorization").?);
    try testing.expectEqualStrings("Bearer sk-dyn-3", mock.requests.items[2].header("Authorization").?);
}

test "api_key_provider errors stop the request" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var p: CountingProvider = .{ .fail = true };
    var client = try init(testing.allocator, testing.io, .{ .api_key_provider = p.provider(), .transport = mock.transport() });
    defer client.deinit();
    try testing.expectError(error.ApiKeyUnavailable, client.send(.GET, "/models", null, .{}));
    try testing.expectEqual(@as(usize, 0), mock.requests.items.len);
}

test "api_key_provider returning an empty key is rejected" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const Empty = struct {
        fn get(_: ?*anyopaque, gpa: Allocator) ApiKeyProvider.GetError![]u8 {
            return gpa.alloc(u8, 0);
        }
    };
    var client = try init(testing.allocator, testing.io, .{ .api_key_provider = .{ .getFn = Empty.get }, .transport = mock.transport() });
    defer client.deinit();
    try testing.expectError(error.ApiKeyUnavailable, client.send(.GET, "/models", null, .{}));
}

test "send retries 429 and 5xx then succeeds" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const fast: []const std.http.Header = &.{.{ .name = "retry-after-ms", .value = "1" }};
    try mock.reply(.{ .status = 429, .headers = fast });
    try mock.reply(.{ .status = 503, .headers = fast });
    try mock.reply(.{ .body = "{}" });
    var client = try testClient(&mock, .{});
    defer client.deinit();

    const res = try client.send(.GET, "/models", null, .{});
    res.close();
    try testing.expectEqual(@as(usize, 3), mock.requests.items.len);
    try testing.expectEqualStrings("2", mock.requests.items[2].header("X-Stainless-Retry-Count").?);
}

test "send retries connection errors" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .fail = error.ApiConnection });
    try mock.reply(.{ .body = "{}" });
    var client = try testClient(&mock, .{});
    defer client.deinit();
    // No retry-after header here, so this sleeps ~0.5s once.
    const res = try client.send(.GET, "/models", null, .{});
    res.close();
    try testing.expectEqual(@as(usize, 2), mock.requests.items.len);
}

test "send gives up after max_retries and reports error info" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const h: []const std.http.Header = &.{
        .{ .name = "retry-after-ms", .value = "1" },
        .{ .name = "x-request-id", .value = "req_abc" },
    };
    const body =
        \\{"error":{"message":"Rate limit reached","type":"requests","code":"rate_limit_exceeded"}}
    ;
    try mock.reply(.{ .status = 429, .headers = h, .body = body });
    try mock.reply(.{ .status = 429, .headers = h, .body = body });
    var client = try testClient(&mock, .{ .max_retries = 1 });
    defer client.deinit();

    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    try testing.expectError(error.RateLimit, client.send(.GET, "/models", null, .{ .error_info = &info }));
    try testing.expectEqual(@as(usize, 2), mock.requests.items.len);
    try testing.expectEqual(@as(?u16, 429), info.status);
    try testing.expectEqualStrings("Rate limit reached", info.message.?);
    try testing.expectEqualStrings("rate_limit_exceeded", info.code.?);
    try testing.expectEqualStrings("req_abc", info.request_id.?);
}

test "send does not retry 400 or x-should-retry false" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .status = 400, .body = "{\"error\":{\"message\":\"bad\"}}" });
    try mock.reply(.{ .status = 500, .headers = &.{.{ .name = "x-should-retry", .value = "false" }} });
    var client = try testClient(&mock, .{});
    defer client.deinit();
    try testing.expectError(error.BadRequest, client.send(.GET, "/a", null, .{}));
    try testing.expectError(error.InternalServer, client.send(.GET, "/b", null, .{}));
    try testing.expectEqual(@as(usize, 2), mock.requests.items.len);
}

test pathSegment {
    const s = try pathSegment(testing.allocator, "ft:gpt-4o:my org/x");
    defer testing.allocator.free(s);
    try testing.expectEqualStrings("ft:gpt-4o:my%20org%2Fx", s);
    try testing.expectError(error.InvalidPathSegment, pathSegment(testing.allocator, ".."));
    try testing.expectError(error.InvalidPathSegment, pathSegment(testing.allocator, "."));
    try testing.expectError(error.InvalidPathSegment, pathSegment(testing.allocator, ""));
}

test "send does not retry setup errors" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .fail = error.InvalidUrl });
    var client = try testClient(&mock, .{});
    defer client.deinit();
    try testing.expectError(error.InvalidUrl, client.send(.GET, "/models", null, .{}));
    try testing.expectEqual(@as(usize, 1), mock.requests.items.len);
}

fn chatAllocFailures(gpa: Allocator) !void {
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .status = 500, .headers = &.{.{ .name = "retry-after-ms", .value = "1" }}, .body = "oops" });
    try mock.reply(.{ .body =
        \\{"id":"c","model":"m","choices":[{"index":0,"message":{"role":"assistant","content":"hi"},"logprobs":{"content":[]}}],"usage":{"total_tokens":1,"prompt_tokens_details":{"cached_tokens":0}}}
    });
    try mock.reply(.{ .status = 400, .headers = &.{.{ .name = "x-request-id", .value = "r" }}, .body = "{\"error\":{\"message\":\"bad\"}}" });
    var client = try init(gpa, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const chat_mod = @import("resources/chat.zig");
    const params: chat_mod.CreateParams = .{ .model = "m", .messages = &.{.user("hi")} };
    const res = try client.chat().completions().create(params, .{});
    res.deinit();
    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    if (client.chat().completions().create(params, .{ .error_info = &info })) |r| {
        r.deinit();
        return error.TestUnexpectedResult;
    } else |err| switch (err) {
        error.BadRequest => {},
        else => |e| return e,
    }
}

test "request does not leak on allocation failure" {
    try testing.checkAllAllocationFailures(testing.allocator, chatAllocFailures, .{});
}

test "postMultipart sends a form with a file" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"id\":\"file-1\"}" });
    var client = try testClient(&mock, .{});
    defer client.deinit();
    const Out = struct { id: []const u8 };
    const res = try client.postMultipart(Out, "/files", .{
        .file = multipart.File{ .filename = "data.jsonl", .data = "{}\n" },
        .purpose = "batch",
    }, .{ .extra_headers = &.{.{ .name = "content-type", .value = "text/plain" }} });
    defer res.deinit();
    try testing.expectEqualStrings("file-1", res.value.id);
    const req = mock.requests.items[0];
    const ct = req.header("Content-Type").?;
    try testing.expect(std.mem.startsWith(u8, ct, "multipart/form-data; boundary=----zigai"));
    const boundary = ct["multipart/form-data; boundary=".len..];
    try testing.expect(std.mem.find(u8, req.body.?, "filename=\"data.jsonl\"") != null);
    const tail = try std.fmt.allocPrint(testing.allocator, "--{s}--\r\n", .{boundary});
    defer testing.allocator.free(tail);
    try testing.expect(std.mem.endsWith(u8, req.body.?, tail));
}

test "send times out a slow attempt, retries, then succeeds" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    mock.io = testing.io;
    try mock.reply(.{ .delay_ms = 5_000, .body = "{}" });
    try mock.reply(.{ .body = "{}" });
    var client = try testClient(&mock, .{ .timeout_ms = 20 });
    defer client.deinit();
    const start = Io.Timestamp.now(testing.io, .awake);
    const res = try client.send(.GET, "/models", null, .{});
    res.close();
    try testing.expectEqual(@as(usize, 2), mock.requests.items.len);
    // The slow reply was canceled, not waited out.
    try testing.expect(start.untilNow(testing.io, .awake).toMilliseconds() < 4_000);
}

test "send returns Timeout when retries run out; per-request timeout wins" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    mock.io = testing.io;
    try mock.reply(.{ .delay_ms = 5_000 });
    try mock.reply(.{ .delay_ms = 50, .body = "{}" });
    var client = try testClient(&mock, .{ .timeout_ms = 0 });
    defer client.deinit();
    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    try testing.expectError(error.Timeout, client.send(.GET, "/a", null, .{ .timeout_ms = 10, .max_retries = 0, .error_info = &info }));
    try testing.expectEqual(@as(?u16, null), info.status);
    // timeout_ms = 0 on the client means no limit.
    const res = try client.send(.GET, "/b", null, .{});
    res.close();
}

test "response_info captures status and headers" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .status = 201, .headers = &.{
        .{ .name = "x-request-id", .value = "req_9" },
        .{ .name = "openai-processing-ms", .value = "12" },
    }, .body = "{\"id\":\"m\"}" });
    var client = try testClient(&mock, .{});
    defer client.deinit();
    var ri: ResponseInfo = .{};
    defer ri.deinit();
    const Out = struct { id: []const u8 };
    const parsed = try client.request(Out, .GET, "/models/m", null, .{ .response_info = &ri });
    parsed.deinit();
    try testing.expectEqual(@as(u16, 201), ri.status);
    try testing.expectEqualStrings("req_9", ri.request_id.?);
    try testing.expectEqualStrings("12", ri.header("OpenAI-Processing-Ms").?);
}

const TestLog = struct {
    lines: std.ArrayList(u8) = .empty,
    fn sink(ctx: ?*anyopaque, level: log.Level, msg: []const u8) void {
        const self: *TestLog = @ptrCast(@alignCast(ctx.?));
        self.lines.print(testing.allocator, "{s}: {s}\n", .{ @tagName(level), msg }) catch {};
    }
};

test "logging follows log_level and never prints the API key" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .status = 500, .headers = &.{.{ .name = "retry-after-ms", .value = "1" }} });
    try mock.reply(.{ .body = "{}" });
    var tl: TestLog = .{};
    defer tl.lines.deinit(testing.allocator);
    var client = try testClient(&mock, .{ .api_key = "sk-secret", .log_level = .debug, .logger = .{ .context = &tl, .log_fn = TestLog.sink } });
    defer client.deinit();
    const res = try client.send(.GET, "/models", null, .{});
    res.close();
    const out = tl.lines.items;
    try testing.expect(std.mem.find(u8, out, "sk-secret") == null);
    try testing.expect(std.mem.find(u8, out, "debug: [log_") != null);
    try testing.expect(std.mem.find(u8, out, "failed with status 500") != null);
    try testing.expect(std.mem.find(u8, out, "retrying, 2 attempts remaining") != null);
    try testing.expect(std.mem.find(u8, out, "succeeded with status 200") != null);

    // Default level is warn: request lines are not logged.
    tl.lines.clearRetainingCapacity();
    try mock.reply(.{ .body = "{}" });
    var quiet = try testClient(&mock, .{ .logger = .{ .context = &tl, .log_fn = TestLog.sink } });
    defer quiet.deinit();
    const res2 = try quiet.send(.GET, "/models", null, .{});
    res2.close();
    try testing.expectEqual(@as(usize, 0), tl.lines.items.len);
}

test "initFromEnv reads OPENAI_LOG and OPENAI_WEBHOOK_SECRET" {
    var env: std.process.Environ.Map = .init(testing.allocator);
    defer env.deinit();
    try env.put("OPENAI_API_KEY", "sk");
    try env.put("OPENAI_LOG", "info");
    try env.put("OPENAI_WEBHOOK_SECRET", "whsec_x");
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var client = try initFromEnv(testing.allocator, testing.io, &env, .{ .transport = mock.transport() });
    defer client.deinit();
    try testing.expectEqual(log.Level.info, client.log_level);
    try testing.expectEqualStrings("whsec_x", client.webhook_secret.?);
    try testing.expectEqual(default_timeout_ms, client.timeout_ms);
}

test "request parses a large body from the stream" {
    // One string value bigger than std.json's 4 MiB default limit.
    const big_len = 5 * 1024 * 1024;
    const body = try testing.allocator.alloc(u8, big_len + 20);
    defer testing.allocator.free(body);
    @memcpy(body[0..9], "{\"data\":\"");
    @memset(body[9 .. 9 + big_len], 'a');
    @memcpy(body[9 + big_len ..][0..2], "\"}");
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = body[0 .. big_len + 11] });
    try mock.reply(.{ .body = "{\"data\":\"cut" });
    var client = try testClient(&mock, .{});
    defer client.deinit();
    const Out = struct { data: []const u8 };
    const parsed = try client.request(Out, .GET, "/x", null, .{});
    defer parsed.deinit();
    try testing.expectEqual(@as(usize, big_len), parsed.value.data.len);
    try testing.expectError(error.InvalidResponse, client.request(Out, .GET, "/x", null, .{}));
}

test "parseBody rejects bodies over the size limit" {
    const Out = struct { data: []const u32 };
    const body = "{\"data\":[1,2,3,4,5,6,7,8,9,10]}";
    var r: Io.Reader = .fixed(body);
    try testing.expectError(error.InvalidResponse, parseBodyLimit(Out, testing.allocator, &r, 16));
    var r2: Io.Reader = .fixed(body);
    const ok = try parseBodyLimit(Out, testing.allocator, &r2, body.len);
    defer ok.deinit();
    try testing.expectEqual(@as(usize, 10), ok.value.data.len);
}

test "unwrapWebhook uses the client secret" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var client = try testClient(&mock, .{ .webhook_secret = "plain" });
    defer client.deinit();
    const payload = "{\"id\":\"evt_1\",\"type\":\"batch.completed\",\"data\":{\"id\":\"batch_1\"}}";
    var mac: [32]u8 = undefined;
    std.crypto.auth.hmac.sha2.HmacSha256.create(&mac, "wh_1.100." ++ payload, "plain");
    var sig: [44]u8 = undefined;
    const enc = std.base64.standard.Encoder.encode(&sig, &mac);
    const sig_header = try std.fmt.allocPrint(testing.allocator, "v1,{s}", .{enc});
    defer testing.allocator.free(sig_header);
    const headers: []const std.http.Header = &.{
        .{ .name = "webhook-id", .value = "wh_1" },
        .{ .name = "webhook-timestamp", .value = "100" },
        .{ .name = "webhook-signature", .value = sig_header },
    };
    const ev = try client.unwrapWebhook(webhooks.Event, payload, headers, null, .{ .now_s = 100 });
    defer ev.deinit();
    try testing.expectEqualStrings("batch.completed", ev.value.type);
    try testing.expectError(error.InvalidWebhookSignature, client.verifyWebhook(payload, headers, "other", .{ .now_s = 100 }));

    var no_secret = try testClient(&mock, .{});
    defer no_secret.deinit();
    try testing.expectError(error.MissingWebhookSecret, no_secret.verifyWebhook(payload, headers, null, .{ .now_s = 100 }));
}

test "resource accessors share the client" {
    var mock: transport_mod.MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var client = try init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    try testing.expect(client.files().client == &client);
    try testing.expect(client.beta().client == &client);
    try testing.expect(client.vectorStores().client == &client);
    try testing.expect(client.realtime().client == &client);
    try testing.expect(client.fineTuning().client == &client);
}
