//! Small helpers shared by the files and media endpoints: multipart form
//! encoding, query strings and cursor pages.
//!
//! This is a local seam. The names match the planned shared helpers
//! (`multipart.File`, `pagination.CursorPage`, `query.withQuery`,
//! `Client.postMultipart`), so these can be swapped for them later with
//! no change to the endpoint APIs.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");
const transport = @import("../transport.zig");
const sse = @import("../sse.zig");

/// A file to upload in a multipart request. `data` is borrowed.
pub const File = struct {
    filename: []const u8,
    data: []const u8,
    /// Defaults to "application/octet-stream".
    content_type: ?[]const u8 = null,
};

pub const Order = enum { asc, desc };

/// Common cursor params for list endpoints.
pub const CursorParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
};

/// A page from a cursor-paginated list endpoint.
pub fn CursorPage(comptime T: type) type {
    return struct {
        object: []const u8 = "list",
        data: []const T,
        has_more: bool = false,
        first_id: ?[]const u8 = null,
        last_id: ?[]const u8 = null,
    };
}

// Query strings

/// Returns `path` with `params` appended as a query string. Null fields are
/// skipped, enums use their tag name and slices repeat as `key[]=v`.
/// Caller owns the result.
pub fn withQuery(gpa: Allocator, path: []const u8, params: anytype) Allocator.Error![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    try out.appendSlice(gpa, path);
    var first = std.mem.findScalar(u8, path, '?') == null;
    inline for (comptime std.meta.fieldNames(@TypeOf(params))) |name| {
        try appendQuery(gpa, &out, &first, name, @field(params, name));
    }
    return out.toOwnedSlice(gpa);
}

fn appendQuery(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, comptime key: []const u8, value: anytype) Allocator.Error!void {
    const V = @TypeOf(value);
    switch (@typeInfo(V)) {
        .optional => if (value) |v| try appendQuery(gpa, out, first, key, v),
        .pointer => |p| if (p.size == .slice and p.child != u8) {
            for (value) |item| try appendQuery(gpa, out, first, key ++ "[]", item);
            return;
        } else {
            try appendPair(gpa, out, first, key, value);
        },
        else => {
            var buf: [scalar_buf_len]u8 = undefined;
            try appendPair(gpa, out, first, key, scalarText(&buf, value));
        },
    }
}

fn appendPair(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, key: []const u8, value: []const u8) Allocator.Error!void {
    try out.append(gpa, if (first.*) '?' else '&');
    first.* = false;
    try percentEncode(gpa, out, key);
    try out.append(gpa, '=');
    try percentEncode(gpa, out, value);
}

fn percentEncode(gpa: Allocator, out: *std.ArrayList(u8), s: []const u8) Allocator.Error!void {
    for (s) |c| {
        if (std.ascii.isAlphanumeric(c) or std.mem.findScalar(u8, "-._~", c) != null) {
            try out.append(gpa, c);
        } else {
            try out.print(gpa, "%{X:0>2}", .{c});
        }
    }
}

/// Fits any f64 printed with `{d}` (up to about 330 chars) and any int.
const scalar_buf_len = 512;

/// Formats a bool, int, float or enum as text. Strings pass through.
fn scalarText(buf: *[scalar_buf_len]u8, value: anytype) []const u8 {
    const V = @TypeOf(value);
    return switch (@typeInfo(V)) {
        .bool => if (value) "true" else "false",
        .int, .comptime_int => std.fmt.bufPrint(buf, "{d}", .{value}) catch unreachable,
        .float, .comptime_float => std.fmt.bufPrint(buf, "{d}", .{value}) catch unreachable,
        .@"enum" => @tagName(value),
        .pointer => value,
        else => @compileError("unsupported form value type " ++ @typeName(V)),
    };
}

// Multipart

/// A multipart/form-data body and its Content-Type header value.
pub const Form = struct {
    body: []u8,
    content_type: []u8,

    pub fn deinit(self: Form, gpa: Allocator) void {
        gpa.free(self.body);
        gpa.free(self.content_type);
    }
};

/// Encodes `params` as multipart/form-data, like openai-node's `createForm`.
/// `File` fields become file parts, scalars become text fields, slices
/// repeat as `key[]`, nested structs become `key[field]`, null fields are
/// skipped and tagged unions encode their active value under the same key.
///
/// The exact size is computed first, so the body is allocated once and
/// each file is copied once.
pub fn encodeForm(gpa: Allocator, boundary: []const u8, params: anytype) Allocator.Error!Form {
    var counter: Sink = .{ .gpa = gpa, .out = null };
    try writeForm(&counter, boundary, params);

    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    try out.ensureTotalCapacityPrecise(gpa, counter.len);
    var sink: Sink = .{ .gpa = gpa, .out = &out };
    try writeForm(&sink, boundary, params);
    std.debug.assert(out.items.len == counter.len);

    const content_type = try std.fmt.allocPrint(gpa, "multipart/form-data; boundary={s}", .{boundary});
    errdefer gpa.free(content_type);
    return .{ .body = try out.toOwnedSlice(gpa), .content_type = content_type };
}

/// Writes to a list, or only counts bytes when `out` is null.
const Sink = struct {
    gpa: Allocator,
    out: ?*std.ArrayList(u8),
    len: usize = 0,

    fn write(self: *Sink, bytes: []const u8) Allocator.Error!void {
        self.len += bytes.len;
        if (self.out) |o| try o.appendSlice(self.gpa, bytes);
    }

    fn print(self: *Sink, comptime fmt: []const u8, args: anytype) Allocator.Error!void {
        if (self.out) |o| {
            const before = o.items.len;
            try o.print(self.gpa, fmt, args);
            self.len += o.items.len - before;
        } else {
            self.len += std.fmt.count(fmt, args);
        }
    }
};

fn writeForm(sink: *Sink, boundary: []const u8, params: anytype) Allocator.Error!void {
    try appendFields(sink, boundary, "", params);
    try sink.print("--{s}--\r\n", .{boundary});
}

fn appendFields(sink: *Sink, boundary: []const u8, comptime prefix: []const u8, params: anytype) Allocator.Error!void {
    inline for (comptime std.meta.fieldNames(@TypeOf(params))) |name| {
        const key = if (prefix.len == 0) name else prefix ++ "[" ++ name ++ "]";
        try appendForm(sink, boundary, key, @field(params, name));
    }
}

fn appendForm(sink: *Sink, boundary: []const u8, comptime key: []const u8, value: anytype) Allocator.Error!void {
    const V = @TypeOf(value);
    if (V == File) {
        try sink.print("--{s}\r\nContent-Disposition: form-data; name=\"{s}\"; filename=\"", .{ boundary, key });
        try appendEscaped(sink, value.filename);
        try sink.write("\"\r\nContent-Type: ");
        try appendEscaped(sink, value.content_type orelse "application/octet-stream");
        try sink.write("\r\n\r\n");
        try sink.write(value.data);
        try sink.write("\r\n");
        return;
    }
    switch (@typeInfo(V)) {
        .optional => if (value) |v| try appendForm(sink, boundary, key, v),
        .@"struct" => try appendFields(sink, boundary, key, value),
        .@"union" => switch (value) {
            // A tag with no payload, like `.auto`, is sent as its name.
            inline else => |v, tag| if (@TypeOf(v) == void)
                try appendText(sink, boundary, key, @tagName(tag))
            else
                try appendForm(sink, boundary, key, v),
        },
        .pointer => |p| if (p.size == .slice and p.child != u8) {
            for (value) |item| try appendForm(sink, boundary, key ++ "[]", item);
        } else {
            try appendText(sink, boundary, key, value);
        },
        else => {
            var buf: [scalar_buf_len]u8 = undefined;
            try appendText(sink, boundary, key, scalarText(&buf, value));
        },
    }
}

fn appendText(sink: *Sink, boundary: []const u8, key: []const u8, text: []const u8) Allocator.Error!void {
    try sink.print("--{s}\r\nContent-Disposition: form-data; name=\"{s}\"\r\n\r\n{s}\r\n", .{ boundary, key, text });
}

/// Escapes '"', CR and LF in a part header value, like browsers do, so a
/// filename or content type cannot break out of its header line.
fn appendEscaped(sink: *Sink, s: []const u8) Allocator.Error!void {
    var start: usize = 0;
    for (s, 0..) |c, i| {
        const rep: []const u8 = switch (c) {
            '"' => "%22",
            '\r' => "%0D",
            '\n' => "%0A",
            else => continue,
        };
        try sink.write(s[start..i]);
        try sink.write(rep);
        start = i + 1;
    }
    try sink.write(s[start..]);
}

/// Makes a random boundary like "zigai-form-0123456789abcdef0123456789abcdef".
pub fn randomBoundary(client: *Client, buf: *[43]u8) []const u8 {
    var rnd: [16]u8 = undefined;
    client.io.random(&rnd);
    const hex = std.fmt.bytesToHex(rnd, .lower);
    @memcpy(buf[0..11], "zigai-form-");
    @memcpy(buf[11..], &hex);
    return buf;
}

/// Sends `params` as multipart/form-data and returns the raw response.
/// Caller must `close` it.
pub fn sendMultipart(client: *Client, path: []const u8, params: anytype, extra_headers: []const std.http.Header, opts: Client.RequestOptions) Client.Error!*transport.Response {
    var bbuf: [43]u8 = undefined;
    const form = try encodeForm(client.gpa, randomBoundary(client, &bbuf), params);
    defer form.deinit(client.gpa);
    var headers: std.ArrayList(std.http.Header) = .empty;
    defer headers.deinit(client.gpa);
    try headers.append(client.gpa, .{ .name = "Content-Type", .value = form.content_type });
    try headers.appendSlice(client.gpa, extra_headers);
    try headers.appendSlice(client.gpa, opts.extra_headers);
    var o = opts;
    o.extra_headers = headers.items;
    return client.send(.POST, path, form.body, o);
}

/// Sends `params` as multipart/form-data and parses the JSON response.
pub fn postMultipart(client: *Client, comptime T: type, path: []const u8, params: anytype, opts: Client.RequestOptions) Client.Error!std.json.Parsed(T) {
    const res = try sendMultipart(client, path, params, &.{}, opts);
    defer res.close();
    return parseBody(client, T, res);
}

/// Sends `params` as multipart/form-data and streams server-sent events.
pub fn postMultipartStream(client: *Client, comptime T: type, path: []const u8, params: anytype, opts: Client.RequestOptions) Client.Error!sse.Stream(T) {
    const res = try sendMultipart(client, path, params, &.{.{ .name = "Accept", .value = "text/event-stream" }}, opts);
    return .init(client.gpa, res, opts.error_info);
}

/// Reads a whole response body and parses it as JSON.
pub fn parseBody(client: *Client, comptime T: type, res: *transport.Response) Client.Error!std.json.Parsed(T) {
    const bytes = try readBody(client, res);
    defer client.gpa.free(bytes);
    return std.json.parseFromSlice(T, client.gpa, bytes, .{
        .ignore_unknown_fields = true,
        .allocate = .alloc_always,
    }) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        else => error.InvalidResponse,
    };
}

/// Reads a whole JSON response body, up to `Client.max_body_len`.
/// Caller owns it.
pub fn readBody(client: *Client, res: *transport.Response) Client.Error![]u8 {
    return res.readAll(client.gpa, Client.max_body_len) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        error.StreamTooLong => error.InvalidResponse,
        error.ReadFailed => error.ApiConnection,
    };
}

/// Errors from helpers that return a whole binary download.
pub const DownloadError = Client.Error || error{
    /// The body is larger than the `max_bytes` limit. Raise the limit, or
    /// use the `*Response` variant and read the body as it arrives.
    ResponseTooLarge,
};

/// Default `max_bytes` for binary downloads: 1 GiB, above the 512 MB file
/// size limit.
pub const default_max_download = 1024 * 1024 * 1024;

/// Reads a whole binary body, up to `max_bytes`. Caller owns it.
pub fn readDownload(client: *Client, res: *transport.Response, max_bytes: usize) DownloadError![]u8 {
    return res.readAll(client.gpa, max_bytes) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        error.StreamTooLong => error.ResponseTooLarge,
        error.ReadFailed => error.ApiConnection,
    };
}

/// Sends a request with a custom `Accept` header and returns the raw
/// response, for binary downloads. Caller must `close` it.
pub fn sendAccept(client: *Client, method: std.http.Method, path: []const u8, body: ?[]const u8, accept: []const u8, opts: Client.RequestOptions) Client.Error!*transport.Response {
    var headers: std.ArrayList(std.http.Header) = .empty;
    defer headers.deinit(client.gpa);
    try headers.append(client.gpa, .{ .name = "Accept", .value = accept });
    try headers.appendSlice(client.gpa, opts.extra_headers);
    var o = opts;
    o.extra_headers = headers.items;
    return client.send(method, path, body, o);
}

/// Builds `prefix ++ "/" ++ encoded(id) ++ suffix`. Caller owns the result.
pub fn idPath(gpa: Allocator, prefix: []const u8, id: []const u8, suffix: []const u8) Client.Error![]u8 {
    const seg = try Client.pathSegment(gpa, id);
    defer gpa.free(seg);
    return std.fmt.allocPrint(gpa, "{s}/{s}{s}", .{ prefix, seg, suffix });
}

// Tests

const testing = std.testing;

test withQuery {
    const q = try withQuery(testing.allocator, "/files", .{
        .after = @as(?[]const u8, "file a&b"),
        .limit = @as(?u32, 20),
        .order = @as(?Order, .desc),
        .purpose = @as(?[]const u8, null),
        .include = @as([]const []const u8, &.{ "x", "y" }),
    });
    defer testing.allocator.free(q);
    try testing.expectEqualStrings("/files?after=file%20a%26b&limit=20&order=desc&include%5B%5D=x&include%5B%5D=y", q);

    const empty = try withQuery(testing.allocator, "/files", CursorParams{});
    defer testing.allocator.free(empty);
    try testing.expectEqualStrings("/files", empty);
}

test encodeForm {
    const Params = struct {
        file: File,
        purpose: []const u8,
        n: ?u32 = null,
        temperature: ?f32 = null,
        stream: ?bool = null,
        include: ?[]const []const u8 = null,
        expires_after: ?struct { anchor: []const u8 = "created_at", seconds: u32 } = null,
        ref: ?union(enum) { file: File, id: []const u8 } = null,
        mode: ?union(enum) { auto, custom: u8 } = null,
    };
    const form = try encodeForm(testing.allocator, "B", Params{
        .file = .{ .filename = "a\"b.jsonl", .data = "{}\n", .content_type = "application/jsonl" },
        .purpose = "batch",
        .temperature = 0.5,
        .stream = true,
        .include = &.{"logprobs"},
        .expires_after = .{ .seconds = 3600 },
        .ref = .{ .id = "v_1" },
        .mode = .auto,
    });
    defer form.deinit(testing.allocator);
    try testing.expectEqualStrings("multipart/form-data; boundary=B", form.content_type);
    try testing.expectEqualStrings("--B\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a%22b.jsonl\"\r\n" ++
        "Content-Type: application/jsonl\r\n\r\n{}\n\r\n" ++
        "--B\r\nContent-Disposition: form-data; name=\"purpose\"\r\n\r\nbatch\r\n" ++
        "--B\r\nContent-Disposition: form-data; name=\"temperature\"\r\n\r\n0.5\r\n" ++
        "--B\r\nContent-Disposition: form-data; name=\"stream\"\r\n\r\ntrue\r\n" ++
        "--B\r\nContent-Disposition: form-data; name=\"include[]\"\r\n\r\nlogprobs\r\n" ++
        "--B\r\nContent-Disposition: form-data; name=\"expires_after[anchor]\"\r\n\r\ncreated_at\r\n" ++
        "--B\r\nContent-Disposition: form-data; name=\"expires_after[seconds]\"\r\n\r\n3600\r\n" ++
        "--B\r\nContent-Disposition: form-data; name=\"ref\"\r\n\r\nv_1\r\n" ++
        "--B\r\nContent-Disposition: form-data; name=\"mode\"\r\n\r\nauto\r\n" ++
        "--B--\r\n", form.body);
}

test "encodeForm escapes content type and prints large floats" {
    const form = try encodeForm(testing.allocator, "B", .{
        .f = File{ .filename = "a", .data = "x", .content_type = "text/plain\r\nX-Evil: 1" },
        .big = @as(f64, 1e300),
        .tiny = @as(f64, 5e-324),
    });
    defer form.deinit(testing.allocator);
    try testing.expect(std.mem.find(u8, form.body, "Content-Type: text/plain%0D%0AX-Evil: 1\r\n") != null);
    try testing.expect(std.mem.find(u8, form.body, "\r\nX-Evil") == null);
    try testing.expect(std.mem.find(u8, form.body, "name=\"big\"\r\n\r\n1000000000") != null);
    try testing.expect(std.mem.find(u8, form.body, "name=\"tiny\"\r\n\r\n0.000") != null);
}

test idPath {
    const p = try idPath(testing.allocator, "/files", "file 1", "/content");
    defer testing.allocator.free(p);
    try testing.expectEqualStrings("/files/file%201/content", p);
    try testing.expectError(error.InvalidPathSegment, idPath(testing.allocator, "/files", "..", ""));
}
