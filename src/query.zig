//! Query-string encoding for GET endpoints, like the `qs` stringify step in
//! openai-node.
//!
//! Encodes the fields of a params struct:
//! - `null` optionals are skipped
//! - strings are percent-encoded
//! - integers, floats and bools are printed as-is
//! - enums use their tag name
//! - slices repeat the key as `key[]=v` (openai-node's `arrayFormat: brackets`)
//! - nested structs become `key[field]=v`

const std = @import("std");
const Allocator = std.mem.Allocator;

/// Returns `path` with `params` appended as a query string, e.g.
/// `withQuery(gpa, "/files", .{ .limit = 10 })` gives "/files?limit=10".
/// Returns a copy of `path` when every field is null. Caller owns the result.
pub fn withQuery(gpa: Allocator, path: []const u8, params: anytype) Allocator.Error![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(gpa);
    try out.appendSlice(gpa, path);
    var first = std.mem.findScalar(u8, path, '?') == null;
    try appendValue(gpa, &out, &first, "", params);
    return out.toOwnedSlice(gpa);
}

/// Appends `params` to `out` as `key=value` pairs joined by '&'. `first`
/// says whether the next pair starts the query (and so gets a '?').
fn appendValue(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, key: []const u8, value: anytype) Allocator.Error!void {
    const T = @TypeOf(value);
    switch (@typeInfo(T)) {
        .optional => if (value) |v| try appendValue(gpa, out, first, key, v),
        .null => {},
        .@"struct" => |info| if (comptime isJsonMap(T)) {
            // `std.json.ArrayHashMap(V)`, e.g. metadata: `key[k]=v`.
            var it = value.map.iterator();
            while (it.next()) |e| {
                const sub = if (key.len == 0) try gpa.dupe(u8, e.key_ptr.*) else try std.fmt.allocPrint(gpa, "{s}[{s}]", .{ key, e.key_ptr.* });
                defer gpa.free(sub);
                try appendValue(gpa, out, first, sub, e.value_ptr.*);
            }
        } else {
            inline for (info.field_names) |name| {
                const sub = if (key.len == 0) name else blk: {
                    // Nested keys are rare; build them on the heap.
                    break :blk try std.fmt.allocPrint(gpa, "{s}[{s}]", .{ key, name });
                };
                defer if (key.len != 0) gpa.free(sub);
                try appendValue(gpa, out, first, sub, @field(value, name));
            }
        },
        .pointer => |p| {
            if (p.size == .slice and p.child == u8) {
                try appendPair(gpa, out, first, key, value);
            } else if (p.size == .slice) {
                const sub = try std.fmt.allocPrint(gpa, "{s}[]", .{key});
                defer gpa.free(sub);
                for (value) |item| try appendValue(gpa, out, first, sub, item);
            } else if (p.size == .one) {
                // String literals and pointers to arrays.
                switch (@typeInfo(p.child)) {
                    .array => |a| if (a.child == u8) {
                        try appendPair(gpa, out, first, key, value);
                    } else {
                        try appendValue(gpa, out, first, key, @as([]const a.child, value));
                    },
                    else => try appendValue(gpa, out, first, key, value.*),
                }
            } else @compileError("query: unsupported pointer type " ++ @typeName(T));
        },
        .array => |a| try appendValue(gpa, out, first, key, @as([]const a.child, &value)),
        .@"enum", .enum_literal => try appendPair(gpa, out, first, key, @tagName(value)),
        .bool => try appendPair(gpa, out, first, key, if (value) "true" else "false"),
        .int, .comptime_int, .float, .comptime_float => {
            var buf: [64]u8 = undefined;
            const s = std.fmt.bufPrint(&buf, "{d}", .{value}) catch unreachable;
            try appendPair(gpa, out, first, key, s);
        },
        .void => {},
        else => @compileError("query: unsupported type " ++ @typeName(T)),
    }
}

/// True for `std.json.ArrayHashMap(V)`.
pub fn isJsonMap(comptime T: type) bool {
    return @typeInfo(T) == .@"struct" and @hasField(T, "map") and @hasDecl(T, "jsonParse") and
        T == std.json.ArrayHashMap(@FieldType(@FieldType(T, "map").KV, "value"));
}

fn appendPair(gpa: Allocator, out: *std.ArrayList(u8), first: *bool, key: []const u8, value: []const u8) Allocator.Error!void {
    try out.append(gpa, if (first.*) '?' else '&');
    first.* = false;
    try escape(gpa, out, key, true);
    try out.append(gpa, '=');
    try escape(gpa, out, value, false);
}

/// Percent-encodes like `encodeURIComponent`. Brackets in keys stay as-is
/// for readability; servers accept both forms.
fn escape(gpa: Allocator, out: *std.ArrayList(u8), s: []const u8, is_key: bool) Allocator.Error!void {
    for (s) |c| {
        const keep = std.ascii.isAlphanumeric(c) or std.mem.findScalar(u8, "-_.~", c) != null or
            (is_key and (c == '[' or c == ']'));
        if (keep) {
            try out.append(gpa, c);
        } else {
            try out.print(gpa, "%{X:0>2}", .{c});
        }
    }
}

const testing = std.testing;

test "withQuery encodes scalars, enums, slices and skips nulls" {
    const Order = enum { asc, desc };
    const Params = struct {
        after: ?[]const u8 = null,
        limit: ?u32 = null,
        order: ?Order = null,
        include: ?[]const []const u8 = null,
        archived: bool = false,
        before: ?[]const u8 = null,
    };
    const q = try withQuery(testing.allocator, "/files", Params{
        .after = "file a&b",
        .limit = 20,
        .order = .desc,
        .include = &.{ "x", "y" },
    });
    defer testing.allocator.free(q);
    try testing.expectEqualStrings("/files?after=file%20a%26b&limit=20&order=desc&include[]=x&include[]=y&archived=false", q);
}

test "withQuery with no fields set returns the path" {
    const q = try withQuery(testing.allocator, "/models", struct { limit: ?u32 = null }{});
    defer testing.allocator.free(q);
    try testing.expectEqualStrings("/models", q);
}

test "withQuery appends to an existing query and nests structs" {
    const q = try withQuery(testing.allocator, "/x?a=1", .{ .metadata = .{ .k = "v" }, .n = 1.5 });
    defer testing.allocator.free(q);
    try testing.expectEqualStrings("/x?a=1&metadata[k]=v&n=1.5", q);
}

test "withQuery encodes std.json.ArrayHashMap as key[k]=v" {
    var md: std.json.ArrayHashMap([]const u8) = .{};
    defer md.deinit(testing.allocator);
    try md.map.put(testing.allocator, "team", "a b");
    const q = try withQuery(testing.allocator, "/jobs", .{ .metadata = @as(?std.json.ArrayHashMap([]const u8), md) });
    defer testing.allocator.free(q);
    try testing.expectEqualStrings("/jobs?metadata[team]=a%20b", q);
}

test "withQuery does not leak on allocation failure" {
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn f(gpa: Allocator) !void {
            const q = try withQuery(gpa, "/x", .{ .tags = &[_][]const u8{ "a", "b" }, .meta = .{ .k = "v" } });
            gpa.free(q);
        }
    }.f, .{});
}
