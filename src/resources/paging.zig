//! List and query helpers shared by the batch, fine-tuning and eval
//! resources.
//!
//! The names and shapes match the planned `pagination.zig` / `query.zig`
//! from the client infrastructure work (`CursorPage(T)`, `Page(T)`,
//! `withQuery`), so these can be swapped for the shared versions later.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");

/// String to string map, like openai-node's `Shared.Metadata`.
pub const Metadata = std.json.ArrayHashMap([]const u8);

pub const Order = enum { asc, desc };

/// A cursor-paginated list, like openai-node's `CursorPage<T>`.
pub fn CursorPage(comptime T: type) type {
    return struct {
        object: []const u8 = "list",
        data: []const T,
        has_more: bool = false,
        first_id: ?[]const u8 = null,
        last_id: ?[]const u8 = null,
    };
}

/// A plain list with no cursor, like openai-node's `Page<T>`.
pub fn Page(comptime T: type) type {
    return struct {
        object: []const u8 = "list",
        data: []const T,
    };
}

/// Returns an owned `path?a=b&c=d` built from the fields of `params`.
/// Null fields are skipped, enums use their tag name, slices repeat as
/// `key[]=v`, and `Metadata` maps become `key[k]=v`.
pub fn withQuery(gpa: Allocator, path: []const u8, params: anytype) Allocator.Error![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    try out.appendSlice(gpa, path);
    var first = std.mem.findScalar(u8, path, '?') == null;
    inline for (@typeInfo(@TypeOf(params)).@"struct".field_names) |f_name| {
        try appendField(gpa, &out, &first, f_name, @field(params, f_name));
    }
    return out.toOwnedSlice(gpa);
}

fn appendField(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, comptime key: []const u8, value: anytype) Allocator.Error!void {
    const T = @TypeOf(value);
    switch (@typeInfo(T)) {
        .optional => if (value) |v| try appendField(gpa, out, first, key, v),
        .pointer => |p| if (p.size == .slice and p.child == u8) {
            try appendPair(gpa, out, first, key, value);
        } else if (p.size == .slice) {
            for (value) |item| try appendField(gpa, out, first, key ++ "[]", item);
        } else {
            try appendField(gpa, out, first, key, value.*);
        },
        .@"enum" => try appendPair(gpa, out, first, key, @tagName(value)),
        .bool => try appendPair(gpa, out, first, key, if (value) "true" else "false"),
        .int, .comptime_int => {
            var buf: [32]u8 = undefined;
            try appendPair(gpa, out, first, key, std.fmt.bufPrint(&buf, "{d}", .{value}) catch unreachable);
        },
        .@"struct" => if (T == Metadata) {
            var it = value.map.iterator();
            while (it.next()) |e| {
                try sep(gpa, out, first);
                try appendKey(gpa, out, key);
                try out.append(gpa, '[');
                try appendEncoded(gpa, out, e.key_ptr.*);
                try out.append(gpa, ']');
                try out.append(gpa, '=');
                try appendEncoded(gpa, out, e.value_ptr.*);
            }
        } else @compileError("withQuery: unsupported struct field " ++ key),
        else => @compileError("withQuery: unsupported field type for " ++ key),
    }
}

fn sep(gpa: Allocator, out: *std.ArrayList(u8), first: *bool) Allocator.Error!void {
    try out.append(gpa, if (first.*) '?' else '&');
    first.* = false;
}

fn appendPair(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, key: []const u8, value: []const u8) Allocator.Error!void {
    try sep(gpa, out, first);
    try appendKey(gpa, out, key);
    try out.append(gpa, '=');
    try appendEncoded(gpa, out, value);
}

/// Keys keep `[` and `]` literal, like the shared `query.zig`.
fn appendKey(gpa: Allocator, out: *std.ArrayList(u8), s: []const u8) Allocator.Error!void {
    for (s) |c| {
        if (c == '[' or c == ']') try out.append(gpa, c) else try appendEncoded(gpa, out, &.{c});
    }
}

fn appendEncoded(gpa: Allocator, out: *std.ArrayList(u8), s: []const u8) Allocator.Error!void {
    for (s) |c| {
        if (std.ascii.isAlphanumeric(c) or std.mem.findScalar(u8, "-._~", c) != null) {
            try out.append(gpa, c);
        } else {
            try out.print(gpa, "%{X:0>2}", .{c});
        }
    }
}

/// GETs `path` with `params` as the query and parses a `CursorPage(T)`.
pub fn getList(client: *Client, comptime T: type, path: []const u8, params: anytype, opts: Client.RequestOptions) Client.Error!std.json.Parsed(CursorPage(T)) {
    const full = try withQuery(client.gpa, path, params);
    defer client.gpa.free(full);
    return client.request(CursorPage(T), .GET, full, null, opts);
}

/// Builds `fmt` with each `{s}` replaced by the next id, percent-encoded
/// as a path segment.
pub fn idPath(gpa: Allocator, comptime fmt: []const u8, ids: anytype) Client.Error![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    comptime var rest: []const u8 = fmt;
    inline for (@typeInfo(@TypeOf(ids)).@"struct".field_names) |f_name| {
        const i = comptime std.mem.find(u8, rest, "{s}").?;
        try out.appendSlice(gpa, rest[0..i]);
        const seg = try Client.pathSegment(gpa, @field(ids, f_name));
        defer gpa.free(seg);
        try out.appendSlice(gpa, seg);
        rest = rest[i + 3 ..];
    }
    try out.appendSlice(gpa, rest);
    return out.toOwnedSlice(gpa);
}

/// Parses a JSON literal into a `Metadata` map. For tests and examples.
pub fn parseMetadataLeaky(a: Allocator, json: []const u8) !Metadata {
    return std.json.parseFromSliceLeaky(Metadata, a, json, .{});
}

const testing = std.testing;

test "withQuery encodes fields" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const md = try parseMetadataLeaky(arena.allocator(), "{\"team\":\"a b\"}");
    const q = try withQuery(testing.allocator, "/x", .{
        .after = @as(?[]const u8, "id/1"),
        .limit = @as(?u32, 5),
        .order = @as(?Order, .desc),
        .skip = @as(?u32, null),
        .metadata = @as(?Metadata, md),
        .ids = @as([]const []const u8, &.{ "a", "b" }),
        .flag = true,
    });
    defer testing.allocator.free(q);
    try testing.expectEqualStrings("/x?after=id%2F1&limit=5&order=desc&metadata[team]=a%20b&ids[]=a&ids[]=b&flag=true", q);
}

test "withQuery with no fields keeps the path" {
    const q = try withQuery(testing.allocator, "/batches", .{ .after = @as(?[]const u8, null) });
    defer testing.allocator.free(q);
    try testing.expectEqualStrings("/batches", q);
}

test "idPath escapes each id" {
    const p = try idPath(testing.allocator, "/evals/{s}/runs/{s}", .{ "e 1", "r/2" });
    defer testing.allocator.free(p);
    try testing.expectEqualStrings("/evals/e%201/runs/r%2F2", p);
    try testing.expectError(error.InvalidPathSegment, idPath(testing.allocator, "/x/{s}", .{".."}));
}
