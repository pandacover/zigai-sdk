//! List and query helpers shared by the batch, fine-tuning and eval
//! resources.
//!
//! Paging and query encoding come from the shared `pagination.zig` and
//! `query.zig`; this file keeps the resource-specific bits.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("../Client.zig");
const pagination = @import("../pagination.zig");
const query = @import("../query.zig");

/// String to string map, like openai-node's `Shared.Metadata`.
pub const Metadata = std.json.ArrayHashMap([]const u8);

pub const Order = pagination.Order;
pub const CursorPage = pagination.CursorPage;
pub const Page = pagination.Page;
pub const withQuery = query.withQuery;

/// GETs `path` with `params` as the query and parses a `CursorPage(T)`.
pub fn getList(client: *Client, comptime T: type, path: []const u8, params: anytype, opts: Client.RequestOptions) Client.Error!std.json.Parsed(CursorPage(T)) {
    return client.getList(T, path, params, opts);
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
