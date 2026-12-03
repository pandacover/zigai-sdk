//! Shared helpers for the vector store, container, conversation and beta
//! resources: list pages, query strings, path building, the
//! `OpenAI-Beta: assistants=v2` header and status polling.
//!
//! Pages and query strings come from the shared `pagination.zig` and
//! `query.zig`.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");
const pagination = @import("../pagination.zig");
const query_mod = @import("../query.zig");

pub const Error = Client.Error;
pub const RequestOptions = Client.RequestOptions;

pub const Order = pagination.Order;
pub const CursorPage = pagination.CursorPage;
pub const Page = pagination.Page;

/// Common cursor list parameters.
pub const ListParams = struct {
    after: ?[]const u8 = null,
    before: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
};

/// `{ id, object, deleted }` returned by most delete endpoints.
pub const Deleted = struct {
    id: []const u8,
    object: []const u8 = "",
    deleted: bool = false,
};

/// `{"anchor": "last_active_at", "days"|"minutes": n}`.
pub const ExpiresAfter = struct {
    anchor: []const u8 = "last_active_at",
    days: ?u32 = null,
    minutes: ?u32 = null,
};

pub const beta_header: std.http.Header = .{ .name = "OpenAI-Beta", .value = "assistants=v2" };

/// Builds a path from `fmt`, percent-encoding every argument as a path
/// segment. Arguments must be strings.
pub fn path(gpa: Allocator, comptime fmt: []const u8, args: anytype) Error![]u8 {
    const names = comptime std.meta.fieldNames(@TypeOf(args));
    comptime var parts: [names.len + 1][]const u8 = undefined;
    comptime {
        var rest: []const u8 = fmt;
        for (0..names.len) |i| {
            const at = std.mem.indexOf(u8, rest, "{s}") orelse @compileError("path: too few {s} in format");
            parts[i] = rest[0..at];
            rest = rest[at + 3 ..];
        }
        parts[names.len] = rest;
    }
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    inline for (names, 0..) |name, i| {
        try out.appendSlice(gpa, parts[i]);
        const seg = try Client.pathSegment(gpa, @field(args, name));
        defer gpa.free(seg);
        try out.appendSlice(gpa, seg);
    }
    try out.appendSlice(gpa, parts[names.len]);
    return out.toOwnedSlice(gpa);
}

/// Returns `base` with `params` as a query string (shared `query.withQuery`).
pub const withQuery = query_mod.withQuery;

/// Sends requests for one resource, adding the beta header when needed.
pub const Api = struct {
    client: *Client,
    /// Adds `OpenAI-Beta: assistants=v2`, like openai-node does for
    /// assistants, threads and vector stores.
    beta: bool = false,

    /// Returns `opts` with the beta header in front of the caller's extra
    /// headers (so the caller can still override it). Free with `freeOpts`.
    pub fn options(self: Api, opts: RequestOptions, extra: []const std.http.Header) Allocator.Error!RequestOptions {
        const pre: usize = (if (self.beta) @as(usize, 1) else 0) + extra.len;
        if (pre == 0) return opts;
        const list = try self.client.gpa.alloc(std.http.Header, pre + opts.extra_headers.len);
        var i: usize = 0;
        if (self.beta) {
            list[0] = beta_header;
            i = 1;
        }
        @memcpy(list[i..][0..extra.len], extra);
        @memcpy(list[pre..], opts.extra_headers);
        var o = opts;
        o.extra_headers = list;
        return o;
    }

    pub fn freeOpts(self: Api, original: RequestOptions, o: RequestOptions) void {
        if (o.extra_headers.ptr != original.extra_headers.ptr) self.client.gpa.free(o.extra_headers);
    }

    /// GET `p` with `query` params (or `null`) and parse the body as `T`.
    pub fn get(self: Api, comptime T: type, p: []const u8, query: anytype, opts: RequestOptions) Error!std.json.Parsed(T) {
        const full = try withQuery(self.client.gpa, p, query);
        defer self.client.gpa.free(full);
        return self.call(T, .GET, full, null, opts);
    }

    /// POST `params` as JSON (or no body when `params` is `null`).
    pub fn post(self: Api, comptime T: type, p: []const u8, params: anytype, opts: RequestOptions) Error!std.json.Parsed(T) {
        if (@TypeOf(params) == @TypeOf(null)) return self.call(T, .POST, p, null, opts);
        const body = try Client.encodeJson(self.client.gpa, params);
        defer self.client.gpa.free(body);
        return self.call(T, .POST, p, body, opts);
    }

    pub fn delete(self: Api, comptime T: type, p: []const u8, opts: RequestOptions) Error!std.json.Parsed(T) {
        return self.call(T, .DELETE, p, null, opts);
    }

    pub fn call(self: Api, comptime T: type, method: std.http.Method, p: []const u8, body: ?[]const u8, opts: RequestOptions) Error!std.json.Parsed(T) {
        const o = try self.options(opts, &.{});
        defer self.freeOpts(opts, o);
        return self.client.request(T, method, p, body, o);
    }

    /// Sends a request and returns the raw body. Caller owns the result.
    pub fn bytes(self: Api, method: std.http.Method, p: []const u8, accept: []const u8, opts: RequestOptions) Error![]u8 {
        const o = try self.options(opts, &.{.{ .name = "Accept", .value = accept }});
        defer self.freeOpts(opts, o);
        const res = try self.client.send(method, p, null, o);
        defer res.close();
        return res.readAll(self.client.gpa, Client.max_body_len) catch |err| switch (err) {
            error.OutOfMemory => error.OutOfMemory,
            error.StreamTooLong => error.InvalidResponse,
            error.ReadFailed => error.ApiConnection,
        };
    }

    /// Sends a request and streams the body into `writer` without
    /// buffering it. Returns the number of bytes written.
    pub fn streamTo(self: Api, method: std.http.Method, p: []const u8, accept: []const u8, writer: *std.Io.Writer, opts: RequestOptions) (Error || error{WriteFailed})!u64 {
        const o = try self.options(opts, &.{.{ .name = "Accept", .value = accept }});
        defer self.freeOpts(opts, o);
        const res = try self.client.send(method, p, null, o);
        defer res.close();
        const n = res.body.streamRemaining(writer) catch |err| switch (err) {
            error.ReadFailed => return error.ApiConnection,
            error.WriteFailed => return error.WriteFailed,
        };
        return n;
    }

    /// Sends a request and ignores the body (for endpoints with no content).
    pub fn discard(self: Api, method: std.http.Method, p: []const u8, accept: []const u8, opts: RequestOptions) Error!void {
        const b = try self.bytes(method, p, accept, opts);
        self.client.gpa.free(b);
    }

    /// Retrieves `p` until `status` leaves `intermediate`, like openai-node's
    /// polling helpers. Waits `interval_ms` between tries, or the server's
    /// `openai-poll-after-ms`, or 5 seconds.
    pub fn poll(
        self: Api,
        comptime T: type,
        p: []const u8,
        intermediate: []const []const u8,
        terminal: []const []const u8,
        interval_ms: ?u64,
        opts: RequestOptions,
    ) Error!std.json.Parsed(T) {
        var interval_buf: [24]u8 = undefined;
        const custom: []const u8 = if (interval_ms) |ms| std.fmt.bufPrint(&interval_buf, "{d}", .{ms}) catch unreachable else "";
        const poll_headers = [_]std.http.Header{
            .{ .name = "X-Stainless-Poll-Helper", .value = "true" },
            .{ .name = "X-Stainless-Custom-Poll-Interval", .value = custom },
        };
        const o = try self.options(opts, poll_headers[0..if (interval_ms != null) 2 else 1]);
        defer self.freeOpts(opts, o);
        const gpa = self.client.gpa;

        while (true) {
            const res = try self.client.send(.GET, p, null, o);
            var server_ms: ?u64 = null;
            if (res.header("openai-poll-after-ms")) |h| server_ms = std.fmt.parseInt(u64, std.mem.trim(u8, h, " "), 10) catch null;
            const body = blk: {
                defer res.close();
                break :blk res.readAll(gpa, Client.max_body_len) catch |err| switch (err) {
                    error.OutOfMemory => return error.OutOfMemory,
                    error.StreamTooLong => return error.InvalidResponse,
                    error.ReadFailed => return error.ApiConnection,
                };
            };
            defer gpa.free(body);
            const parsed = std.json.parseFromSlice(T, gpa, body, .{
                .ignore_unknown_fields = true,
                .allocate = .alloc_always,
            }) catch |err| switch (err) {
                error.OutOfMemory => return error.OutOfMemory,
                else => return error.InvalidResponse,
            };
            const status: []const u8 = parsed.value.status;
            if (contains(terminal, status)) return parsed;
            parsed.deinit();
            // A body with no status is not the resource we asked for.
            if (status.len == 0) return error.InvalidResponse;
            // Intermediate and unknown states (e.g. a status added to the
            // API later) both wait before the next check, so this never
            // turns into a tight request loop.
            _ = intermediate;
            try self.client.io.sleep(.fromMilliseconds(pollDelayMs(interval_ms, server_ms)), .awake);
        }
    }
};

/// Longest wait between polls. Caps both `interval_ms` and the server's
/// `openai-poll-after-ms`, which is untrusted input.
pub const max_poll_interval_ms: u64 = 60_000;

fn pollDelayMs(interval_ms: ?u64, server_ms: ?u64) i64 {
    const ms = interval_ms orelse server_ms orelse 5000;
    return @intCast(@min(ms, max_poll_interval_ms));
}

fn contains(list: []const []const u8, s: []const u8) bool {
    for (list) |x| if (std.mem.eql(u8, x, s)) return true;
    return false;
}

const testing = std.testing;

test withQuery {
    const Q = struct {
        after: ?[]const u8 = null,
        limit: ?u32 = null,
        order: ?Order = null,
        include: ?[]const []const u8 = null,
        flag: ?bool = null,
    };
    const s = try withQuery(testing.allocator, "/x", Q{ .after = "a b&c", .limit = 5, .order = .desc, .include = &.{ "k.v", "z" }, .flag = true });
    defer testing.allocator.free(s);
    try testing.expectEqualStrings("/x?after=a%20b%26c&limit=5&order=desc&include[]=k.v&include[]=z&flag=true", s);

    const e = try withQuery(testing.allocator, "/x", Q{});
    defer testing.allocator.free(e);
    try testing.expectEqualStrings("/x", e);

    const n = try withQuery(testing.allocator, "/x", null);
    defer testing.allocator.free(n);
    try testing.expectEqualStrings("/x", n);
}

test "withQuery accepts string literals" {
    const s = try withQuery(testing.allocator, "/x", .{ .after = "x", .include = &[_][]const u8{ "a", "b" } });
    defer testing.allocator.free(s);
    try testing.expectEqualStrings("/x?after=x&include[]=a&include[]=b", s);
}

test pollDelayMs {
    try testing.expectEqual(@as(i64, 5000), pollDelayMs(null, null));
    try testing.expectEqual(@as(i64, 10), pollDelayMs(null, 10));
    try testing.expectEqual(@as(i64, 0), pollDelayMs(0, 10));
    try testing.expectEqual(@as(i64, 60_000), pollDelayMs(null, std.math.maxInt(u64)));
    try testing.expectEqual(@as(i64, 60_000), pollDelayMs(std.math.maxInt(u64), null));
}

test path {
    const p = try path(testing.allocator, "/vector_stores/{s}/files/{s}", .{ "vs_1", "a/b" });
    defer testing.allocator.free(p);
    try testing.expectEqualStrings("/vector_stores/vs_1/files/a%2Fb", p);
    try testing.expectError(error.InvalidPathSegment, path(testing.allocator, "/x/{s}", .{".."}));
}

/// Writes `value` as a JSON object, skipping null fields and the fields in
/// `skip` (used for params that go in the query string, not the body).
pub fn writeObjectExcept(value: anytype, jw: anytype, comptime skip: []const []const u8) !void {
    try jw.beginObject();
    inline for (comptime std.meta.fieldNames(@TypeOf(value))) |name| {
        if (comptime !containsComptime(skip, name)) {
            const v = @field(value, name);
            if (@typeInfo(@TypeOf(v)) == .optional) {
                if (v) |x| {
                    try jw.objectField(name);
                    try jw.write(x);
                }
            } else {
                try jw.objectField(name);
                try jw.write(v);
            }
        }
    }
    try jw.endObject();
}

fn containsComptime(comptime list: []const []const u8, comptime s: []const u8) bool {
    for (list) |x| if (std.mem.eql(u8, x, s)) return true;
    return false;
}
