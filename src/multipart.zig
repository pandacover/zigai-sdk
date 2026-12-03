//! `multipart/form-data` encoding for file uploads, like openai-node's
//! `toFile` and `multipartFormRequestOptions`.
//!
//! `encode` turns a params struct into a form body:
//! - `File` fields become file parts
//! - strings, numbers, bools and enums become text fields
//! - slices repeat the key as `key[]`
//! - nested structs become `key[field]`
//! - `null` optionals are skipped
//!
//! The whole body is built in memory, so it is sent as-is on retries.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;

/// A file to upload. `data` is borrowed unless you got it from `fromPath`.
pub const File = struct {
    /// Sent as the part's `filename`. The API uses its extension to detect
    /// the format for some endpoints (e.g. audio).
    filename: []const u8,
    data: []const u8,
    /// Defaults to `application/octet-stream`.
    content_type: ?[]const u8 = null,

    /// Reads a file from disk. `filename` is the path's basename.
    /// Free with `deinit` using the same allocator.
    pub fn fromPath(gpa: Allocator, io: Io, path: []const u8, limit: Io.Limit) !File {
        const data = try Io.Dir.cwd().readFileAlloc(io, path, gpa, limit);
        errdefer gpa.free(data);
        const filename = try gpa.dupe(u8, std.fs.path.basename(path));
        return .{ .filename = filename, .data = data };
    }

    /// Frees a `File` returned by `fromPath`.
    pub fn deinit(self: File, gpa: Allocator) void {
        gpa.free(self.data);
        gpa.free(self.filename);
    }
};

/// A form body ready to send. Call `deinit`.
pub const Encoded = struct {
    body: []u8,
    /// `multipart/form-data; boundary=...`
    content_type: []u8,

    pub fn deinit(self: Encoded, gpa: Allocator) void {
        gpa.free(self.body);
        gpa.free(self.content_type);
    }
};

/// Low-level builder. Most callers want `encode`.
pub const Form = struct {
    gpa: Allocator,
    boundary: [boundary_len]u8,
    body: std.ArrayList(u8) = .empty,

    const boundary_prefix = "----zigai";
    const boundary_len = boundary_prefix.len + 32;

    /// Picks a random boundary using `io`.
    pub fn init(gpa: Allocator, io: Io) Form {
        var rnd: [16]u8 = undefined;
        io.random(&rnd);
        return initBoundary(gpa, rnd);
    }

    /// Deterministic boundary, for tests.
    pub fn initBoundary(gpa: Allocator, seed: [16]u8) Form {
        var f: Form = .{ .gpa = gpa, .boundary = undefined };
        @memcpy(f.boundary[0..boundary_prefix.len], boundary_prefix);
        const hex = std.fmt.bytesToHex(seed, .lower);
        @memcpy(f.boundary[boundary_prefix.len..], &hex);
        return f;
    }

    pub fn deinit(self: *Form) void {
        self.body.deinit(self.gpa);
    }

    pub fn addField(self: *Form, name: []const u8, value: []const u8) Allocator.Error!void {
        try self.partHead(name, null, null);
        try self.body.appendSlice(self.gpa, value);
        try self.body.appendSlice(self.gpa, "\r\n");
    }

    pub fn addFile(self: *Form, name: []const u8, file: File) Allocator.Error!void {
        try self.partHead(name, file.filename, file.content_type orelse "application/octet-stream");
        try self.body.appendSlice(self.gpa, file.data);
        try self.body.appendSlice(self.gpa, "\r\n");
    }

    fn partHead(self: *Form, name: []const u8, filename: ?[]const u8, content_type: ?[]const u8) Allocator.Error!void {
        const gpa = self.gpa;
        try self.body.print(gpa, "--{s}\r\nContent-Disposition: form-data; name=\"", .{self.boundary});
        try appendQuoted(gpa, &self.body, name);
        try self.body.append(gpa, '"');
        if (filename) |f| {
            try self.body.appendSlice(gpa, "; filename=\"");
            try appendQuoted(gpa, &self.body, f);
            try self.body.append(gpa, '"');
        }
        try self.body.appendSlice(gpa, "\r\n");
        if (content_type) |ct| try self.body.print(gpa, "Content-Type: {s}\r\n", .{ct});
        try self.body.appendSlice(gpa, "\r\n");
    }

    /// Writes the closing boundary and returns the body and content type.
    /// The form is empty afterwards and can be reused or deinited.
    pub fn finish(self: *Form) Allocator.Error!Encoded {
        const gpa = self.gpa;
        try self.body.print(gpa, "--{s}--\r\n", .{self.boundary});
        const content_type = try std.fmt.allocPrint(gpa, "multipart/form-data; boundary={s}", .{self.boundary});
        errdefer gpa.free(content_type);
        return .{ .body = try self.body.toOwnedSlice(gpa), .content_type = content_type };
    }

    /// Adds every field of `params`, following the rules in the file docs.
    pub fn addValue(self: *Form, key: []const u8, value: anytype) Allocator.Error!void {
        const T = @TypeOf(value);
        if (T == File) return self.addFile(key, value);
        const gpa = self.gpa;
        switch (@typeInfo(T)) {
            .optional => if (value) |v| try self.addValue(key, v),
            .null, .void => {},
            .@"struct" => |info| if (comptime @import("query.zig").isJsonMap(T)) {
                var it = value.map.iterator();
                while (it.next()) |e| {
                    const sub = try std.fmt.allocPrint(gpa, "{s}[{s}]", .{ key, e.key_ptr.* });
                    defer gpa.free(sub);
                    try self.addValue(sub, e.value_ptr.*);
                }
            } else inline for (info.field_names) |name| {
                if (key.len == 0) {
                    try self.addValue(name, @field(value, name));
                } else {
                    const sub = try std.fmt.allocPrint(gpa, "{s}[{s}]", .{ key, name });
                    defer gpa.free(sub);
                    try self.addValue(sub, @field(value, name));
                }
            },
            .pointer => |p| {
                if (p.size == .slice and p.child == u8) {
                    try self.addField(key, value);
                } else if (p.size == .slice) {
                    const sub = try std.fmt.allocPrint(gpa, "{s}[]", .{key});
                    defer gpa.free(sub);
                    for (value) |item| try self.addValue(sub, item);
                } else if (p.size == .one) switch (@typeInfo(p.child)) {
                    .array => |a| if (a.child == u8) {
                        try self.addField(key, value);
                    } else {
                        try self.addValue(key, @as([]const a.child, value));
                    },
                    else => try self.addValue(key, value.*),
                } else @compileError("multipart: unsupported pointer type " ++ @typeName(T));
            },
            .@"enum", .enum_literal => try self.addField(key, @tagName(value)),
            .bool => try self.addField(key, if (value) "true" else "false"),
            .int, .comptime_int, .float, .comptime_float => {
                var buf: [64]u8 = undefined;
                try self.addField(key, std.fmt.bufPrint(&buf, "{d}", .{value}) catch unreachable);
            },
            else => @compileError("multipart: unsupported type " ++ @typeName(T)),
        }
    }
};

/// Encodes `params` (a struct) as a multipart form body.
pub fn encode(gpa: Allocator, io: Io, params: anytype) Allocator.Error!Encoded {
    var form: Form = .init(gpa, io);
    defer form.deinit();
    try form.addValue("", params);
    return form.finish();
}

/// Escapes '"', CR and LF in names and filenames like browsers do.
fn appendQuoted(gpa: Allocator, out: *std.ArrayList(u8), s: []const u8) Allocator.Error!void {
    for (s) |c| switch (c) {
        '"' => try out.appendSlice(gpa, "%22"),
        '\r' => try out.appendSlice(gpa, "%0D"),
        '\n' => try out.appendSlice(gpa, "%0A"),
        else => try out.append(gpa, c),
    };
}

const testing = std.testing;

test "Form encodes fields, files and arrays" {
    var form: Form = .initBoundary(testing.allocator, @splat(0xab));
    defer form.deinit();
    const Purpose = enum { assistants, batch };
    try form.addValue("", .{
        .file = File{ .filename = "a\"b.jsonl", .data = "{}\n", .content_type = "application/jsonl" },
        .purpose = Purpose.batch,
        .expires_after = .{ .anchor = "created_at", .seconds = 3600 },
        .include = @as([]const []const u8, &.{ "x", "y" }),
        .skip = @as(?[]const u8, null),
        .stream = false,
    });
    const enc = try form.finish();
    defer enc.deinit(testing.allocator);

    const b = "----zigaiabababababababababababababababab";
    try testing.expectEqualStrings("multipart/form-data; boundary=" ++ b, enc.content_type);
    try testing.expectEqualStrings("--" ++ b ++ "\r\n" ++
        "Content-Disposition: form-data; name=\"file\"; filename=\"a%22b.jsonl\"\r\nContent-Type: application/jsonl\r\n\r\n{}\n\r\n" ++
        "--" ++ b ++ "\r\nContent-Disposition: form-data; name=\"purpose\"\r\n\r\nbatch\r\n" ++
        "--" ++ b ++ "\r\nContent-Disposition: form-data; name=\"expires_after[anchor]\"\r\n\r\ncreated_at\r\n" ++
        "--" ++ b ++ "\r\nContent-Disposition: form-data; name=\"expires_after[seconds]\"\r\n\r\n3600\r\n" ++
        "--" ++ b ++ "\r\nContent-Disposition: form-data; name=\"include[]\"\r\n\r\nx\r\n" ++
        "--" ++ b ++ "\r\nContent-Disposition: form-data; name=\"include[]\"\r\n\r\ny\r\n" ++
        "--" ++ b ++ "\r\nContent-Disposition: form-data; name=\"stream\"\r\n\r\nfalse\r\n" ++
        "--" ++ b ++ "--\r\n", enc.body);
}

test "encode uses a random boundary" {
    const a = try encode(testing.allocator, testing.io, .{ .x = "1" });
    defer a.deinit(testing.allocator);
    const b = try encode(testing.allocator, testing.io, .{ .x = "1" });
    defer b.deinit(testing.allocator);
    try testing.expect(!std.mem.eql(u8, a.content_type, b.content_type));
}

test "File.fromPath reads a file" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.writeFile(testing.io, .{ .sub_path = "speech.mp3", .data = "ID3" });
    const path = try std.fmt.allocPrint(testing.allocator, ".zig-cache/tmp/{s}/speech.mp3", .{tmp.sub_path});
    defer testing.allocator.free(path);
    const f = try File.fromPath(testing.allocator, testing.io, path, .limited(1024));
    defer f.deinit(testing.allocator);
    try testing.expectEqualStrings("speech.mp3", f.filename);
    try testing.expectEqualStrings("ID3", f.data);
}

test "encode does not leak on allocation failure" {
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn f(gpa: Allocator) !void {
            const e = try encode(gpa, testing.io, .{
                .file = File{ .filename = "f", .data = "d" },
                .tags = @as([]const []const u8, &.{"a"}),
                .meta = .{ .k = "v" },
            });
            e.deinit(gpa);
        }
    }.f, .{});
}
