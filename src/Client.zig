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

pub const version = "0.1.0";
pub const default_base_url = "https://api.openai.com/v1";
/// Largest non-streaming response body we will buffer.
pub const max_body_len = 64 * 1024 * 1024;

pub const Options = struct {
    /// Defaults to `OPENAI_API_KEY` when using `initFromEnv`.
    api_key: ?[]const u8 = null,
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
};

/// Per-request overrides, like openai-node's `RequestOptions`.
pub const RequestOptions = struct {
    max_retries: ?u32 = null,
    extra_headers: []const std.http.Header = &.{},
    /// Filled with details when the request fails with an API error.
    error_info: ?*errors.ErrorInfo = null,
};

pub const Error = errors.Error || Allocator.Error || Io.Cancelable;

gpa: Allocator,
io: Io,
api_key: []const u8,
organization: ?[]const u8,
project: ?[]const u8,
base_url: []const u8,
max_retries: u32,
default_headers: []const std.http.Header,
transport: transport_mod.Transport,
std_transport: ?*transport_mod.StdTransport,

/// Creates a client. `options.api_key` is required.
pub fn init(gpa: Allocator, io: Io, options: Options) Error!Client {
    const api_key = options.api_key orelse return error.MissingApiKey;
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
        .api_key = api_key,
        .organization = options.organization,
        .project = options.project,
        .base_url = std.mem.trimEnd(u8, options.base_url orelse default_base_url, "/"),
        .max_retries = options.max_retries,
        .default_headers = options.default_headers,
        .transport = t,
        .std_transport = std_transport,
    };
}

/// Like `init`, but fills unset options from `OPENAI_API_KEY`,
/// `OPENAI_BASE_URL`, `OPENAI_ORG_ID` and `OPENAI_PROJECT_ID`.
/// The returned client borrows strings from `env`.
pub fn initFromEnv(gpa: Allocator, io: Io, env: *const std.process.Environ.Map, options: Options) Error!Client {
    var o = options;
    if (o.api_key == null) o.api_key = env.get("OPENAI_API_KEY");
    if (o.base_url == null) o.base_url = env.get("OPENAI_BASE_URL");
    if (o.organization == null) o.organization = env.get("OPENAI_ORG_ID");
    if (o.project == null) o.project = env.get("OPENAI_PROJECT_ID");
    return init(gpa, io, o);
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

// Core request plumbing.

/// Sends a request with retries and returns the successful response.
/// Non-2xx responses become errors. Caller must `close` the response.
pub fn send(
    self: *Client,
    method: std.http.Method,
    path: []const u8,
    body: ?[]const u8,
    opts: RequestOptions,
) Error!*transport_mod.Response {
    const url = try std.fmt.allocPrint(self.gpa, "{s}{s}", .{ self.base_url, path });
    defer self.gpa.free(url);

    const auth = try std.fmt.allocPrint(self.gpa, "Bearer {s}", .{self.api_key});
    defer self.gpa.free(auth);

    const max_retries = opts.max_retries orelse self.max_retries;
    var retries_remaining = max_retries;

    var headers: std.ArrayList(std.http.Header) = .empty;
    defer headers.deinit(self.gpa);
    var retry_count_buf: [16]u8 = undefined;

    while (true) {
        headers.clearRetainingCapacity();
        const retry_count = std.fmt.bufPrint(&retry_count_buf, "{d}", .{max_retries - retries_remaining}) catch unreachable;
        try headers.appendSlice(self.gpa, &.{
            .{ .name = "Authorization", .value = auth },
            .{ .name = "Accept", .value = "application/json" },
            .{ .name = "User-Agent", .value = "zigai-sdk/" ++ version },
            .{ .name = "X-Stainless-Retry-Count", .value = retry_count },
        });
        if (body != null) try headers.append(self.gpa, .{ .name = "Content-Type", .value = "application/json" });
        if (self.organization) |org| try headers.append(self.gpa, .{ .name = "OpenAI-Organization", .value = org });
        if (self.project) |p| try headers.append(self.gpa, .{ .name = "OpenAI-Project", .value = p });
        try appendOverriding(self.gpa, &headers, self.default_headers);
        try appendOverriding(self.gpa, &headers, opts.extra_headers);

        const res = self.transport.send(.{
            .method = method,
            .url = url,
            .headers = headers.items,
            .body = body,
        }) catch |err| switch (err) {
            error.ApiConnection => {
                if (retries_remaining > 0) {
                    try self.sleepMs(self.retryDelayMs(&.{}, retries_remaining, max_retries));
                    retries_remaining -= 1;
                    continue;
                }
                if (opts.error_info) |info| try info.set(self.gpa, null, "", null);
                return error.ApiConnection;
            },
            else => |e| return e,
        };

        if (res.status >= 200 and res.status < 300) return res;

        if (retries_remaining > 0 and retry.shouldRetry(res.status, res.headers)) {
            const delay = self.retryDelayMs(res.headers, retries_remaining, max_retries);
            // Drain the (small) error body so the connection can be reused.
            _ = res.body.discardRemaining() catch {};
            res.close();
            try self.sleepMs(delay);
            retries_remaining -= 1;
            continue;
        }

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

/// Sends a request and parses the JSON response body into `T`.
pub fn request(
    self: *Client,
    comptime T: type,
    method: std.http.Method,
    path: []const u8,
    body: ?[]const u8,
    opts: RequestOptions,
) Error!std.json.Parsed(T) {
    const res = try self.send(method, path, body, opts);
    defer res.close();
    const bytes = res.readAll(self.gpa, max_body_len) catch |err| switch (err) {
        error.OutOfMemory => return error.OutOfMemory,
        error.StreamTooLong => return error.InvalidResponse,
        error.ReadFailed => return error.ApiConnection,
    };
    defer self.gpa.free(bytes);
    return std.json.parseFromSlice(T, self.gpa, bytes, .{
        .ignore_unknown_fields = true,
        .allocate = .alloc_always,
    }) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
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
    var extra: std.ArrayList(std.http.Header) = .empty;
    defer extra.deinit(self.gpa);
    try extra.append(self.gpa, .{ .name = "Content-Type", .value = form.content_type });
    try extra.appendSlice(self.gpa, opts.extra_headers);
    var o = opts;
    o.extra_headers = extra.items;
    return self.request(T, .POST, path, form.body, o);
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
    try testing.expectEqualStrings("sk-env", client.api_key);
    try testing.expectEqualStrings("http://localhost:8080/v1", client.base_url);
    try testing.expectEqualStrings("org-1", client.organization.?);
    try testing.expectEqualStrings("proj-1", client.project.?);

    // Explicit options win over the environment.
    var client2 = try initFromEnv(testing.allocator, testing.io, &env, .{ .api_key = "sk-explicit", .transport = mock.transport() });
    defer client2.deinit();
    try testing.expectEqualStrings("sk-explicit", client2.api_key);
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
    // Per-request header overrides the client default.
    try testing.expectEqualStrings("b", req.header("X-Custom").?);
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
    }, .{});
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
