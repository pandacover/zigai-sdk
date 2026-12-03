//! JSON helpers for `type`-tagged unions, used by graders, fine-tuning
//! methods and integrations, and eval data sources.
//!
//! Two JSON shapes are supported:
//! - `.flat`: `{"type":"python","name":...,"source":...}`
//! - `.nested`: `{"type":"wandb","wandb":{...}}`
//!
//! A union may have a `raw: std.json.Value` field. It is written as is,
//! and parsing puts objects with an unknown `type` there.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Value = std.json.Value;
const ParseOptions = std.json.ParseOptions;

pub const Style = enum { flat, nested };

/// Writes the non-null fields of struct `payload` into the current object.
pub fn writeFields(jw: anytype, payload: anytype) !void {
    const T = @TypeOf(payload);
    inline for (comptime std.meta.fieldNames(T), comptime std.meta.fieldTypes(T)) |name, FT| {
        const v = @field(payload, name);
        if (@typeInfo(FT) != .optional or v != null) {
            try jw.objectField(name);
            try jw.write(v);
        }
    }
}

/// Writes union `u` as a tagged object.
pub fn write(u: anytype, jw: anytype, comptime style: Style) !void {
    switch (u) {
        inline else => |payload, tag| {
            if (comptime std.mem.eql(u8, @tagName(tag), "raw")) return jw.write(payload);
            try jw.beginObject();
            try jw.objectField("type");
            try jw.write(@tagName(tag));
            switch (style) {
                .flat => try writeFields(jw, payload),
                .nested => {
                    try jw.objectField(@tagName(tag));
                    try jw.write(payload);
                },
            }
            try jw.endObject();
        },
    }
}

/// How `parse` stores a `raw` fallback.
pub const RawMode = enum {
    /// `v` already lives in the result allocator; keep it.
    own,
    /// `v` belongs to the caller; deep-copy it.
    copy,
};

/// Parses a tagged object into union `U`. A known `type` whose payload
/// does not parse is an error. An unknown `type` becomes `.raw` when `U`
/// has that field, and an error otherwise.
pub fn parse(comptime U: type, a: Allocator, v: Value, options: ParseOptions, comptime style: Style, mode: RawMode) !U {
    const obj = switch (v) {
        .object => |o| o,
        else => return error.UnexpectedToken,
    };
    const ty = switch (obj.get("type") orelse return fallback(U, a, v, mode)) {
        .string => |s| s,
        else => return error.UnexpectedToken,
    };
    var o = options;
    o.ignore_unknown_fields = true;
    inline for (comptime std.meta.fieldNames(U), comptime std.meta.fieldTypes(U)) |name, FT| {
        if (comptime std.mem.eql(u8, name, "raw")) continue;
        if (std.mem.eql(u8, ty, name)) {
            const src = switch (style) {
                .flat => v,
                .nested => obj.get(name) orelse return error.MissingField,
            };
            return @unionInit(U, name, try std.json.innerParseFromValue(FT, a, src, o));
        }
    }
    return fallback(U, a, v, mode);
}

fn fallback(comptime U: type, a: Allocator, v: Value, mode: RawMode) !U {
    if (!@hasField(U, "raw")) return error.UnexpectedToken;
    return .{ .raw = switch (mode) {
        .own => v,
        .copy => try cloneValue(a, v),
    } };
}

/// Deep-copies `v` into `a`.
pub fn cloneValue(a: Allocator, v: Value) Allocator.Error!Value {
    return switch (v) {
        .null, .bool, .integer, .float => v,
        .number_string => |s| .{ .number_string = try a.dupe(u8, s) },
        .string => |s| .{ .string = try a.dupe(u8, s) },
        .array => |arr| blk: {
            var out: std.json.Array = try .initCapacity(a, arr.items.len);
            for (arr.items) |item| out.appendAssumeCapacity(try cloneValue(a, item));
            break :blk .{ .array = out };
        },
        .object => |obj| blk: {
            var out: std.json.ObjectMap = .empty;
            try out.ensureTotalCapacity(a, obj.count());
            var it = obj.iterator();
            while (it.next()) |e| {
                out.putAssumeCapacity(try a.dupe(u8, e.key_ptr.*), try cloneValue(a, e.value_ptr.*));
            }
            break :blk .{ .object = out };
        },
    };
}

/// A field that can be left out, sent as `null`, or sent with a value.
/// Use as `?Nullable(T)`: outer `null` omits it, `.null` clears it.
pub fn Nullable(comptime T: type) type {
    return union(enum) {
        null,
        value: T,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                .null => try jw.write(null),
                .value => |v| try jw.write(v),
            }
        }
    };
}

const testing = std.testing;

test "cloneValue makes an independent copy" {
    var src = try std.json.parseFromSlice(Value, testing.allocator,
        \\{"a":[1,"x",{"b":null}],"c":1.5}
    , .{});
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const copy = try cloneValue(arena.allocator(), src.value);
    src.deinit();
    const s = try std.json.Stringify.valueAlloc(testing.allocator, copy, .{});
    defer testing.allocator.free(s);
    try testing.expectEqualStrings(
        \\{"a":[1,"x",{"b":null}],"c":1.5}
    , s);
}

test "Nullable writes null or the value" {
    const P = struct { m: ?Nullable(u32) = null, n: ?Nullable(u32) = null, o: ?Nullable(u32) = null };
    const s = try std.json.Stringify.valueAlloc(testing.allocator, P{ .m = .null, .n = .{ .value = 2 } }, .{ .emit_null_optional_fields = false });
    defer testing.allocator.free(s);
    try testing.expectEqualStrings("{\"m\":null,\"n\":2}", s);
}
