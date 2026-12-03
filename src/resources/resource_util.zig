//! Small helpers shared by the generated resource modules (admin, skills,
//! safety, decisions, content provenance checks).
//!
//! `List`, `withQuery` and `File` follow the same shapes as the shared
//! pagination, query and multipart helpers so the two can be swapped later.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");

/// A page of results from a list endpoint. Covers openai-node's `Page`,
/// `CursorPage`, `ConversationCursorPage`, `NextCursorPage` and `TokenPage`.
/// To fetch the next page, pass `nextCursor()` as the list params' `after`
/// field, or as `page` for lists whose params have a `page` field
/// (openai-node's `TokenPage`, such as health alert rules).
pub fn List(comptime T: type) type {
    return struct {
        object: []const u8 = "list",
        data: []const T = &.{},
        has_more: bool = false,
        first_id: ?[]const u8 = null,
        last_id: ?[]const u8 = null,
        /// Cursor for `NextCursorPage` and `TokenPage` lists.
        next: ?[]const u8 = null,

        const Self = @This();

        /// The `after` value for the next page, or null on the last page.
        pub fn nextCursor(self: Self) ?[]const u8 {
            if (!self.has_more) return null;
            if (self.next) |n| return n;
            if (self.last_id) |id| return id;
            if (self.data.len == 0) return null;
            const last = self.data[self.data.len - 1];
            if (@hasField(T, "id")) {
                const id = last.id;
                return if (@typeInfo(@TypeOf(id)) == .optional) id else @as(?[]const u8, id);
            }
            return null;
        }
    };
}

/// A request field that can be left out (`null` on the outer optional) or
/// sent as an explicit JSON `null` (`.null`), for example to reset a setting.
pub fn Nullable(comptime T: type) type {
    return union(enum) {
        value: T,
        null,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                .value => |v| try jw.write(v),
                .null => try jw.write(null),
            }
        }
    };
}

/// A file to upload in a multipart request.
pub const File = struct {
    filename: []const u8,
    data: []const u8,
    content_type: ?[]const u8 = null,
};

/// Returns `opts` set to authenticate with the admin API key, like
/// openai-node's `adminAPIKeyAuth` security scheme.
pub fn adminAuth(opts: Client.RequestOptions) Client.RequestOptions {
    var o = opts;
    o.auth = .admin_api_key;
    return o;
}

/// Fills each `{}` in `template` with the next percent-encoded value of
/// `args`. Caller owns the result.
pub fn buildPath(gpa: Allocator, comptime template: []const u8, args: anytype) error{ OutOfMemory, InvalidPathSegment }![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    comptime var rest: []const u8 = template;
    inline for (args) |arg| {
        const i = comptime std.mem.find(u8, rest, "{}").?;
        try out.appendSlice(gpa, rest[0..i]);
        const seg = try Client.pathSegment(gpa, arg);
        defer gpa.free(seg);
        try out.appendSlice(gpa, seg);
        rest = rest[i + 2 ..];
    }
    try out.appendSlice(gpa, rest);
    return out.toOwnedSlice(gpa);
}

/// Returns `path` with `params` appended as a query string. Null fields are
/// skipped, slices repeat as `key[]=v` and nested structs become
/// `key[field]=v`, like openai-node's `qs` settings. Caller owns the result.
pub fn withQuery(gpa: Allocator, path: []const u8, params: anytype) Allocator.Error![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    try out.appendSlice(gpa, path);
    var first = std.mem.findScalar(u8, path, '?') == null;
    try appendQuery(gpa, &out, &first, "", params);
    return out.toOwnedSlice(gpa);
}

fn appendQuery(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, key: []const u8, value: anytype) Allocator.Error!void {
    const T = @TypeOf(value);
    if (T == std.json.Value) return appendJsonQuery(gpa, out, first, key, value);
    switch (@typeInfo(T)) {
        .optional => if (value) |v| try appendQuery(gpa, out, first, key, v),
        .null, .void => {},
        // Tagged unions (variants, `Nullable`) send their active payload.
        .@"union" => switch (value) {
            inline else => |v| try appendQuery(gpa, out, first, key, v),
        },
        .@"struct" => |info| {
            if (@hasDecl(T, "jsonParse")) return; // maps are not sent as query params
            inline for (info.field_names) |name| {
                const sub = if (key.len == 0) name else try std.fmt.allocPrint(gpa, "{s}[{s}]", .{ key, name });
                defer if (key.len != 0) gpa.free(sub);
                try appendQuery(gpa, out, first, sub, @field(value, name));
            }
        },
        .pointer => |p| {
            if (p.size == .slice and p.child == u8) {
                try appendPair(gpa, out, first, key, value);
            } else if (p.size == .slice) {
                const sub = try std.fmt.allocPrint(gpa, "{s}[]", .{key});
                defer gpa.free(sub);
                for (value) |item| try appendQuery(gpa, out, first, sub, item);
            } else if (p.size == .one and @typeInfo(p.child) == .array) {
                try appendQuery(gpa, out, first, key, @as([]const std.meta.Elem(p.child), value));
            } else @compileError("query: unsupported type " ++ @typeName(T));
        },
        .@"enum", .enum_literal => try appendPair(gpa, out, first, key, @tagName(value)),
        .bool => try appendPair(gpa, out, first, key, if (value) "true" else "false"),
        .int, .comptime_int, .float, .comptime_float => {
            var buf: [64]u8 = undefined;
            try appendPair(gpa, out, first, key, std.fmt.bufPrint(&buf, "{d}", .{value}) catch unreachable);
        },
        else => @compileError("query: unsupported type " ++ @typeName(T)),
    }
}

fn appendJsonQuery(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, key: []const u8, value: std.json.Value) Allocator.Error!void {
    switch (value) {
        .null => {},
        .bool => |b| try appendQuery(gpa, out, first, key, b),
        .integer => |i| try appendQuery(gpa, out, first, key, i),
        .float => |f| try appendQuery(gpa, out, first, key, f),
        .number_string, .string => |s| try appendPair(gpa, out, first, key, s),
        .array => |a| try appendQuery(gpa, out, first, key, a.items),
        .object => |o| {
            var it = o.iterator();
            while (it.next()) |e| {
                const sub = try std.fmt.allocPrint(gpa, "{s}[{s}]", .{ key, e.key_ptr.* });
                defer gpa.free(sub);
                try appendJsonQuery(gpa, out, first, sub, e.value_ptr.*);
            }
        },
    }
}

fn appendPair(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, key: []const u8, value: []const u8) Allocator.Error!void {
    try out.append(gpa, if (first.*) '?' else '&');
    first.* = false;
    try escape(gpa, out, key, true);
    try out.append(gpa, '=');
    try escape(gpa, out, value, false);
}

fn escape(gpa: Allocator, out: *std.ArrayList(u8), s: []const u8, is_key: bool) Allocator.Error!void {
    for (s) |c| {
        const keep = std.ascii.isAlphanumeric(c) or std.mem.findScalar(u8, "-_.~", c) != null or
            (is_key and (c == '[' or c == ']'));
        if (keep) try out.append(gpa, c) else try out.print(gpa, "%{X:0>2}", .{c});
    }
}

/// GETs `path` and returns the raw body (for zip downloads). Caller frees.
pub fn getBytes(client: *Client, path: []const u8, opts: Client.RequestOptions) Client.Error![]u8 {
    var extra: std.ArrayList(std.http.Header) = .empty;
    defer extra.deinit(client.gpa);
    try extra.append(client.gpa, .{ .name = "Accept", .value = "application/binary" });
    try extra.appendSlice(client.gpa, opts.extra_headers);
    var o = opts;
    o.extra_headers = extra.items;
    const res = try client.send(.GET, path, null, o);
    defer res.close();
    return res.readAll(client.gpa, Client.max_body_len) catch |err| switch (err) {
        error.OutOfMemory => error.OutOfMemory,
        error.StreamTooLong => error.InvalidResponse,
        error.ReadFailed => error.ApiConnection,
    };
}

/// POSTs `params` as multipart/form-data. `File` fields become file parts,
/// slices repeat as `key[]`, other scalars become text fields and nulls
/// are skipped.
pub fn postMultipart(comptime T: type, client: *Client, path: []const u8, params: anytype, opts: Client.RequestOptions) Client.Error!std.json.Parsed(T) {
    const gpa = client.gpa;
    var boundary_bytes: [12]u8 = undefined;
    client.io.random(&boundary_bytes);
    var boundary_buf: [48]u8 = undefined;
    const boundary = std.fmt.bufPrint(&boundary_buf, "zigai-{x}", .{&boundary_bytes}) catch unreachable;

    var body: std.ArrayList(u8) = .empty;
    defer body.deinit(gpa);
    try appendForm(gpa, &body, boundary, "", params);
    try body.print(gpa, "--{s}--\r\n", .{boundary});

    var ct_buf: [96]u8 = undefined;
    const content_type = std.fmt.bufPrint(&ct_buf, "multipart/form-data; boundary={s}", .{boundary}) catch unreachable;
    var extra: std.ArrayList(std.http.Header) = .empty;
    defer extra.deinit(gpa);
    try extra.append(gpa, .{ .name = "Content-Type", .value = content_type });
    try extra.appendSlice(gpa, opts.extra_headers);
    var o = opts;
    o.extra_headers = extra.items;
    return client.request(T, .POST, path, body.items, o);
}

fn appendForm(gpa: Allocator, body: *std.ArrayList(u8), boundary: []const u8, key: []const u8, value: anytype) Allocator.Error!void {
    const T = @TypeOf(value);
    if (T == File) {
        try body.print(gpa, "--{s}\r\nContent-Disposition: form-data; name=\"", .{boundary});
        try appendEscaped(gpa, body, key);
        try body.appendSlice(gpa, "\"; filename=\"");
        try appendEscaped(gpa, body, value.filename);
        try body.appendSlice(gpa, "\"\r\nContent-Type: ");
        try appendEscaped(gpa, body, value.content_type orelse "application/octet-stream");
        try body.appendSlice(gpa, "\r\n\r\n");
        try body.appendSlice(gpa, value.data);
        try body.appendSlice(gpa, "\r\n");
        return;
    }
    switch (@typeInfo(T)) {
        .optional => if (value) |v| try appendForm(gpa, body, boundary, key, v),
        .null, .void => {},
        .@"union" => switch (value) {
            inline else => |v| try appendForm(gpa, body, boundary, key, v),
        },
        .@"struct" => |info| inline for (info.field_names) |name| {
            const sub = if (key.len == 0) name else try std.fmt.allocPrint(gpa, "{s}[{s}]", .{ key, name });
            defer if (key.len != 0) gpa.free(sub);
            try appendForm(gpa, body, boundary, sub, @field(value, name));
        },
        .pointer => |p| {
            if (p.size == .slice and p.child == u8) {
                try body.print(gpa, "--{s}\r\nContent-Disposition: form-data; name=\"", .{boundary});
                try appendEscaped(gpa, body, key);
                try body.print(gpa, "\"\r\n\r\n{s}\r\n", .{value});
            } else if (p.size == .slice) {
                const sub = try std.fmt.allocPrint(gpa, "{s}[]", .{key});
                defer gpa.free(sub);
                for (value) |item| try appendForm(gpa, body, boundary, sub, item);
            } else @compileError("multipart: unsupported type " ++ @typeName(T));
        },
        .bool, .int, .float, .@"enum" => {
            var buf: [64]u8 = undefined;
            const s = switch (@typeInfo(T)) {
                .bool => if (value) "true" else "false",
                .@"enum" => @tagName(value),
                else => std.fmt.bufPrint(&buf, "{d}", .{value}) catch unreachable,
            };
            try appendForm(gpa, body, boundary, key, @as([]const u8, s));
        },
        else => @compileError("multipart: unsupported type " ++ @typeName(T)),
    }
}

/// Escapes `"`, CR and LF in a multipart header value the way browsers and
/// undici do for `FormData`, so a filename cannot break the part headers.
fn appendEscaped(gpa: Allocator, body: *std.ArrayList(u8), s: []const u8) Allocator.Error!void {
    for (s) |c| switch (c) {
        '"' => try body.appendSlice(gpa, "%22"),
        '\r' => try body.appendSlice(gpa, "%0D"),
        '\n' => try body.appendSlice(gpa, "%0A"),
        else => try body.append(gpa, c),
    };
}

const testing = std.testing;

test buildPath {
    const p = try buildPath(testing.allocator, "/a/{}/b/{}", .{ "x y", "z" });
    defer testing.allocator.free(p);
    try testing.expectEqualStrings("/a/x%20y/b/z", p);
    try testing.expectError(error.InvalidPathSegment, buildPath(testing.allocator, "/a/{}", .{".."}));
}

test withQuery {
    const q = try withQuery(testing.allocator, "/x", .{
        .after = @as(?[]const u8, "a&b"),
        .limit = @as(?i64, 5),
        .skip = @as(?[]const u8, null),
        .ids = @as(?[]const []const u8, &.{ "1", "2" }),
        .range = .{ .gt = @as(?i64, 3) },
    });
    defer testing.allocator.free(q);
    try testing.expectEqualStrings("/x?after=a%26b&limit=5&ids[]=1&ids[]=2&range[gt]=3", q);
}

test "List.nextCursor" {
    const Item = struct { id: []const u8 };
    const items = [_]Item{ .{ .id = "a" }, .{ .id = "b" } };
    try testing.expectEqualStrings("b", (List(Item){ .data = &items, .has_more = true }).nextCursor().?);
    try testing.expectEqualStrings("n", (List(Item){ .data = &items, .has_more = true, .next = "n" }).nextCursor().?);
    try testing.expect((List(Item){ .data = &items }).nextCursor() == null);
}

test "Nullable sends null or the value, and is left out when unset" {
    const P = struct { a: ?Nullable([]const u8) = null, b: ?Nullable([]const u8) = null, c: ?Nullable(i64) = null };
    const json = try Client.encodeJson(testing.allocator, P{ .a = .null, .c = .{ .value = 3 } });
    defer testing.allocator.free(json);
    try testing.expectEqualStrings("{\"a\":null,\"c\":3}", json);
}

test "multipart escapes quotes and newlines in headers" {
    var body: std.ArrayList(u8) = .empty;
    defer body.deinit(testing.allocator);
    try appendForm(testing.allocator, &body, "B", "", .{ .file = File{ .filename = "a\"b\r\nX: y.txt", .data = "d", .content_type = "text/plain\r\nX: z" } });
    try testing.expectEqualStrings(
        "--B\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a%22b%0D%0AX: y.txt\"\r\nContent-Type: text/plain%0D%0AX: z\r\n\r\nd\r\n",
        body.items,
    );
}
