//! Embeddings API (`client.embeddings()`).

const std = @import("std");
const Client = @import("../Client.zig");

pub const Input = union(enum) {
    text: []const u8,
    texts: []const []const u8,
    tokens: []const u32,
    token_lists: []const []const u32,

    pub fn jsonStringify(self: Input, jw: anytype) !void {
        switch (self) {
            inline else => |v| try jw.write(v),
        }
    }
};

pub const EncodingFormat = enum { float, base64 };

pub const CreateParams = struct {
    model: []const u8,
    input: Input,
    dimensions: ?u32 = null,
    /// When null, the SDK asks for base64 (smaller over the wire) and decodes
    /// it to floats for you, like openai-node does.
    encoding_format: ?EncodingFormat = null,
    user: ?[]const u8 = null,
};

pub const Embedding = struct {
    index: u32 = 0,
    object: []const u8 = "embedding",
    embedding: []const f32,
};

pub const Usage = struct {
    prompt_tokens: u64 = 0,
    total_tokens: u64 = 0,
};

pub const CreateEmbeddingResponse = struct {
    object: []const u8 = "list",
    model: []const u8,
    data: []const Embedding,
    usage: ?Usage = null,
};

/// A vector sent either as a JSON float array or as base64 little-endian
/// f32s. Parsed straight into `[]f32` with no intermediate `Value` tree.
const Vector = struct {
    values: []f32,

    pub fn jsonParse(a: std.mem.Allocator, source: anytype, options: std.json.ParseOptions) !Vector {
        switch (try source.peekNextTokenType()) {
            .array_begin => return .{ .values = try std.json.innerParse([]f32, a, source, options) },
            .string => {
                const s = try std.json.innerParse([]const u8, a, source, options);
                return .{ .values = decodeBase64(a, s) catch |err| switch (err) {
                    error.OutOfMemory => return error.OutOfMemory,
                    error.InvalidBase64 => return error.UnexpectedToken,
                } };
            },
            else => return error.UnexpectedToken,
        }
    }
};

const RawResponse = struct {
    object: []const u8 = "list",
    model: []const u8,
    data: []const struct {
        index: u32 = 0,
        object: []const u8 = "embedding",
        embedding: Vector,
    },
    usage: ?Usage = null,
};

pub const Embeddings = struct {
    client: *Client,

    /// Creates embeddings. Vectors are always returned as `[]const f32`.
    pub fn create(self: Embeddings, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(CreateEmbeddingResponse) {
        var p = params;
        if (p.encoding_format == null) p.encoding_format = .base64;

        const raw = try self.client.post(RawResponse, "/embeddings", p, opts);
        errdefer raw.deinit();
        const a = raw.arena.allocator();

        const data = try a.alloc(Embedding, raw.value.data.len);
        for (raw.value.data, data) |src, *dst| {
            dst.* = .{
                .index = src.index,
                .object = src.object,
                .embedding = src.embedding.values,
            };
        }
        return .{
            .arena = raw.arena,
            .value = .{
                .object = raw.value.object,
                .model = raw.value.model,
                .data = data,
                .usage = raw.value.usage,
            },
        };
    }
};

/// Decodes base64 little-endian f32s directly into the output slice.
fn decodeBase64(a: std.mem.Allocator, s: []const u8) error{ OutOfMemory, InvalidBase64 }![]f32 {
    const dec = std.base64.standard.Decoder;
    const n = dec.calcSizeForSlice(s) catch return error.InvalidBase64;
    if (n % 4 != 0) return error.InvalidBase64;
    const out = try a.alloc(f32, n / 4);
    dec.decode(std.mem.sliceAsBytes(out), s) catch return error.InvalidBase64;
    if (@import("builtin").cpu.arch.endian() == .big) {
        for (out) |*f| f.* = @bitCast(@byteSwap(@as(u32, @bitCast(f.*))));
    }
    return out;
}

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "embeddings decodes base64 by default" {
    // [1.0, -2.5] as little-endian f32 => 0000803f 000020c0
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"list","model":"text-embedding-3-small","data":[{"object":"embedding","index":0,"embedding":"AACAPwAAIMA="}],"usage":{"prompt_tokens":2,"total_tokens":2}}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const res = try client.embeddings().create(.{ .model = "text-embedding-3-small", .input = .{ .text = "hi" } }, .{});
    defer res.deinit();
    try testing.expectEqualSlices(f32, &.{ 1.0, -2.5 }, res.value.data[0].embedding);
    try testing.expectEqual(@as(u64, 2), res.value.usage.?.total_tokens);
    try testing.expectEqualStrings(
        \\{"model":"text-embedding-3-small","input":"hi","encoding_format":"base64"}
    , mock.requests.items[0].body.?);
}

test "embeddings accepts float arrays and batch input" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"list","model":"m","data":[{"index":0,"embedding":[0.5,1]},{"index":1,"embedding":[-1.25,0e0]}]}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const res = try client.embeddings().create(.{
        .model = "m",
        .input = .{ .texts = &.{ "a", "b" } },
        .encoding_format = .float,
        .dimensions = 2,
    }, .{});
    defer res.deinit();
    try testing.expectEqualSlices(f32, &.{ 0.5, 1.0 }, res.value.data[0].embedding);
    try testing.expectEqualSlices(f32, &.{ -1.25, 0.0 }, res.value.data[1].embedding);
    try testing.expectEqualStrings(
        \\{"model":"m","input":["a","b"],"dimensions":2,"encoding_format":"float"}
    , mock.requests.items[0].body.?);
}
