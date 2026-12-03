//! Images API, ported from openai-node `resources/images.ts`.
//!
//! `generate` sends JSON. `edit` and `createVariation` upload images as
//! multipart/form-data. Both `generate` and `edit` can stream partial images.

const std = @import("std");
const Client = @import("../Client.zig");
const sse = @import("../sse.zig");
const util = @import("media_util.zig");

pub const File = util.File;

pub const Background = enum { transparent, @"opaque", auto };
pub const OutputFormat = enum { png, webp, jpeg, gif, svg };
pub const ResponseFormat = enum { url, b64_json };

pub const Svg = struct {
    model: ?[]const u8 = null,
    reasoning: ?struct {
        /// "none", "minimal", "low", "medium", "high", "xhigh" or "max".
        effort: ?[]const u8 = null,
    } = null,
};

pub const GenerateParams = struct {
    prompt: []const u8,
    /// e.g. "gpt-image-1", "gpt-image-1-mini", "dall-e-3".
    model: ?[]const u8 = null,
    background: ?Background = null,
    /// "low", "medium" or "high".
    complexity: ?[]const u8 = null,
    frame_count: ?u32 = null,
    frame_duration_ms: ?u32 = null,
    moderation: ?enum { low, auto } = null,
    n: ?u32 = null,
    output_compression: ?u8 = null,
    output_format: ?OutputFormat = null,
    partial_images: ?u8 = null,
    /// e.g. "low", "medium", "high", "auto", "standard", "hd".
    quality: ?[]const u8 = null,
    response_format: ?ResponseFormat = null,
    safety_identifier: ?[]const u8 = null,
    /// e.g. "1024x1024", "1536x1024", "auto".
    size: ?[]const u8 = null,
    /// Set by `generate` and `generateStream`.
    stream: ?bool = null,
    style: ?enum { vivid, natural } = null,
    svg: ?Svg = null,
    user: ?[]const u8 = null,
};

/// One image or several. Several are sent as repeated `image[]` parts.
pub const ImageInput = union(enum) {
    one: File,
    many: []const File,
};

pub const EditParams = struct {
    image: ImageInput,
    prompt: []const u8,
    background: ?Background = null,
    complexity: ?[]const u8 = null,
    frame_count: ?u32 = null,
    frame_duration_ms: ?u32 = null,
    input_fidelity: ?enum { high, low } = null,
    markup: ?File = null,
    mask: ?File = null,
    model: ?[]const u8 = null,
    n: ?u32 = null,
    output_compression: ?u8 = null,
    output_format: ?OutputFormat = null,
    partial_images: ?u8 = null,
    quality: ?[]const u8 = null,
    response_format: ?ResponseFormat = null,
    safety_identifier: ?[]const u8 = null,
    size: ?[]const u8 = null,
    /// Set by `edit` and `editStream`.
    stream: ?bool = null,
    svg: ?Svg = null,
    user: ?[]const u8 = null,
};

pub const CreateVariationParams = struct {
    image: File,
    model: ?[]const u8 = null,
    n: ?u32 = null,
    response_format: ?ResponseFormat = null,
    /// "256x256", "512x512" or "1024x1024".
    size: ?[]const u8 = null,
    user: ?[]const u8 = null,
};

pub const Image = struct {
    b64_json: ?[]const u8 = null,
    revised_prompt: ?[]const u8 = null,
    url: ?[]const u8 = null,
};

pub const TokenDetails = struct {
    image_tokens: u64 = 0,
    text_tokens: u64 = 0,
};

pub const Usage = struct {
    input_tokens: u64 = 0,
    input_tokens_details: ?TokenDetails = null,
    output_tokens: u64 = 0,
    total_tokens: u64 = 0,
    output_tokens_details: ?TokenDetails = null,
};

pub const SvgUsage = struct {
    input_tokens: u64 = 0,
    model: []const u8 = "",
    output_tokens: u64 = 0,
    reasoning_tokens: u64 = 0,
    total_tokens: u64 = 0,
};

pub const ImagesResponse = struct {
    created: i64 = 0,
    background: ?[]const u8 = null,
    data: []const Image = &.{},
    output_format: ?[]const u8 = null,
    quality: ?[]const u8 = null,
    safety_identifier: ?[]const u8 = null,
    size: ?[]const u8 = null,
    svg_usage: ?SvgUsage = null,
    usage: ?Usage = null,
};

/// A streamed image event. `type` is "image_generation.partial_image",
/// "image_generation.completed", "image_edit.partial_image" or
/// "image_edit.completed". `usage` is set on completed events.
pub const StreamEvent = struct {
    type: []const u8,
    b64_json: []const u8 = "",
    background: ?[]const u8 = null,
    created_at: i64 = 0,
    output_format: ?[]const u8 = null,
    partial_image_index: ?u32 = null,
    quality: ?[]const u8 = null,
    size: ?[]const u8 = null,
    usage: ?Usage = null,
    safety_identifier: ?[]const u8 = null,
};

pub const ImageStream = sse.Stream(StreamEvent);

pub const Images = struct {
    client: *Client,

    /// Creates images from a prompt.
    pub fn generate(self: Images, params: GenerateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ImagesResponse) {
        var p = params;
        p.stream = null;
        return self.client.post(ImagesResponse, "/images/generations", p, opts);
    }

    /// Like `generate`, but streams partial and completed images.
    pub fn generateStream(self: Images, params: GenerateParams, opts: Client.RequestOptions) Client.Error!ImageStream {
        var p = params;
        p.stream = true;
        return self.client.postStream(StreamEvent, "/images/generations", p, opts);
    }

    /// Edits or extends one or more source images.
    pub fn edit(self: Images, params: EditParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ImagesResponse) {
        var p = params;
        p.stream = null;
        return util.postMultipart(self.client, ImagesResponse, "/images/edits", p, opts);
    }

    /// Like `edit`, but streams partial and completed images.
    pub fn editStream(self: Images, params: EditParams, opts: Client.RequestOptions) Client.Error!ImageStream {
        var p = params;
        p.stream = true;
        return util.postMultipartStream(self.client, StreamEvent, "/images/edits", p, opts);
    }

    /// Creates variations of an image (dall-e-2 only).
    pub fn createVariation(self: Images, params: CreateVariationParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ImagesResponse) {
        return util.postMultipart(self.client, ImagesResponse, "/images/variations", params, opts);
    }
};

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

fn testClient(mock: *MockTransport) !Client {
    return Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
}

test "images generate sends JSON" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"created":1713833628,"data":[{"b64_json":"aGk="}],"usage":{"total_tokens":100,"input_tokens":50,"output_tokens":50,"input_tokens_details":{"text_tokens":10,"image_tokens":40}}}
    });
    var client = try testClient(&mock);
    defer client.deinit();
    const images: Images = .{ .client = &client };

    const res = try images.generate(.{ .prompt = "a cat", .model = "gpt-image-1", .size = "1024x1024", .background = .transparent, .stream = true }, .{});
    defer res.deinit();
    try testing.expectEqualStrings("aGk=", res.value.data[0].b64_json.?);
    try testing.expectEqual(@as(u64, 40), res.value.usage.?.input_tokens_details.?.image_tokens);
    try testing.expectEqualStrings(
        \\{"prompt":"a cat","model":"gpt-image-1","background":"transparent","size":"1024x1024"}
    , mock.requests.items[0].body.?);
}

test "images generateStream yields partial and completed events" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "event: image_generation.partial_image\n" ++
        "data: {\"type\":\"image_generation.partial_image\",\"b64_json\":\"cA==\",\"partial_image_index\":0,\"created_at\":1}\n\n" ++
        "event: image_generation.completed\n" ++
        "data: {\"type\":\"image_generation.completed\",\"b64_json\":\"Zg==\",\"created_at\":2,\"usage\":{\"total_tokens\":3}}\n\n" });
    var client = try testClient(&mock);
    defer client.deinit();
    const images: Images = .{ .client = &client };

    var stream = try images.generateStream(.{ .prompt = "a cat", .partial_images = 1 }, .{});
    defer stream.deinit();
    const a = (try stream.next()).?;
    defer a.deinit();
    try testing.expectEqualStrings("image_generation.partial_image", a.value.type);
    try testing.expectEqual(@as(?u32, 0), a.value.partial_image_index);
    const b = (try stream.next()).?;
    defer b.deinit();
    try testing.expectEqual(@as(u64, 3), b.value.usage.?.total_tokens);
    try testing.expect((try stream.next()) == null);
    try testing.expectEqualStrings(
        \\{"prompt":"a cat","partial_images":1,"stream":true}
    , mock.requests.items[0].body.?);
}

test "images edit uploads several images and a mask" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"created\":1,\"data\":[{\"url\":\"https://x/y.png\"}]}" });
    try mock.reply(.{ .body = "data: {\"type\":\"image_edit.completed\",\"b64_json\":\"Zg==\"}\n\n" });
    var client = try testClient(&mock);
    defer client.deinit();
    const images: Images = .{ .client = &client };

    const res = try images.edit(.{
        .image = .{ .many = &.{
            .{ .filename = "a.png", .data = "PNG1", .content_type = "image/png" },
            .{ .filename = "b.png", .data = "PNG2", .content_type = "image/png" },
        } },
        .mask = .{ .filename = "m.png", .data = "MASK", .content_type = "image/png" },
        .prompt = "merge",
        .n = 1,
    }, .{});
    defer res.deinit();
    try testing.expectEqualStrings("https://x/y.png", res.value.data[0].url.?);

    const body = mock.requests.items[0].body.?;
    try testing.expectEqualStrings("https://api.openai.com/v1/images/edits", mock.requests.items[0].url);
    try testing.expect(std.mem.find(u8, body, "name=\"image[]\"; filename=\"a.png\"\r\nContent-Type: image/png\r\n\r\nPNG1") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"image[]\"; filename=\"b.png\"\r\nContent-Type: image/png\r\n\r\nPNG2") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"mask\"; filename=\"m.png\"") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"n\"\r\n\r\n1\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"stream\"") == null);

    var stream = try images.editStream(.{ .image = .{ .one = .{ .filename = "a.png", .data = "PNG1" } }, .prompt = "x" }, .{});
    defer stream.deinit();
    const ev = (try stream.next()).?;
    defer ev.deinit();
    try testing.expectEqualStrings("image_edit.completed", ev.value.type);
    const req = mock.requests.items[1];
    try testing.expectEqualStrings("text/event-stream", req.header("Accept").?);
    try testing.expect(std.mem.find(u8, req.body.?, "name=\"image\"; filename=\"a.png\"") != null);
    try testing.expect(std.mem.find(u8, req.body.?, "name=\"stream\"\r\n\r\ntrue\r\n") != null);
}

test "images createVariation" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"created\":1,\"data\":[{\"url\":\"u\"}]}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const images: Images = .{ .client = &client };
    const res = try images.createVariation(.{ .image = .{ .filename = "a.png", .data = "PNG" }, .size = "256x256" }, .{});
    defer res.deinit();
    try testing.expectEqualStrings("https://api.openai.com/v1/images/variations", mock.requests.items[0].url);
    try testing.expect(std.mem.find(u8, mock.requests.items[0].body.?, "name=\"size\"\r\n\r\n256x256\r\n") != null);
}
