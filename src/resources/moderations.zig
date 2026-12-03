//! Moderations API (`client.moderations()`).

const std = @import("std");
const Client = @import("../Client.zig");

/// One multi-modal input part.
pub const InputPart = union(enum) {
    text: []const u8,
    image_url: []const u8,

    pub fn jsonStringify(self: InputPart, jw: anytype) !void {
        try jw.beginObject();
        try jw.objectField("type");
        switch (self) {
            .text => |t| {
                try jw.write("text");
                try jw.objectField("text");
                try jw.write(t);
            },
            .image_url => |url| {
                try jw.write("image_url");
                try jw.objectField("image_url");
                try jw.beginObject();
                try jw.objectField("url");
                try jw.write(url);
                try jw.endObject();
            },
        }
        try jw.endObject();
    }
};

pub const Input = union(enum) {
    text: []const u8,
    texts: []const []const u8,
    parts: []const InputPart,

    pub fn jsonStringify(self: Input, jw: anytype) !void {
        switch (self) {
            inline else => |v| try jw.write(v),
        }
    }
};

pub const CreateParams = struct {
    input: Input,
    /// e.g. "omni-moderation-latest". Server default when null.
    model: ?[]const u8 = null,
};

pub const Categories = struct {
    harassment: bool = false,
    @"harassment/threatening": bool = false,
    hate: bool = false,
    @"hate/threatening": bool = false,
    illicit: ?bool = null,
    @"illicit/violent": ?bool = null,
    @"self-harm": bool = false,
    @"self-harm/instructions": bool = false,
    @"self-harm/intent": bool = false,
    sexual: bool = false,
    @"sexual/minors": bool = false,
    violence: bool = false,
    @"violence/graphic": bool = false,
};

pub const CategoryScores = struct {
    harassment: f64 = 0,
    @"harassment/threatening": f64 = 0,
    hate: f64 = 0,
    @"hate/threatening": f64 = 0,
    illicit: f64 = 0,
    @"illicit/violent": f64 = 0,
    @"self-harm": f64 = 0,
    @"self-harm/instructions": f64 = 0,
    @"self-harm/intent": f64 = 0,
    sexual: f64 = 0,
    @"sexual/minors": f64 = 0,
    violence: f64 = 0,
    @"violence/graphic": f64 = 0,
};

pub const Moderation = struct {
    flagged: bool,
    categories: Categories,
    category_scores: CategoryScores,
    /// Which input types ("text", "image") each category was applied to.
    category_applied_input_types: ?std.json.Value = null,
};

pub const ModerationCreateResponse = struct {
    id: []const u8,
    model: []const u8,
    results: []const Moderation,
};

pub const Moderations = struct {
    client: *Client,

    /// Classifies whether text or images are potentially harmful.
    pub fn create(self: Moderations, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ModerationCreateResponse) {
        return self.client.post(ModerationCreateResponse, "/moderations", params, opts);
    }
};

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "moderations create" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"id":"modr-1","model":"omni-moderation-latest","results":[{"flagged":true,
        \\"categories":{"harassment":false,"harassment/threatening":false,"hate":false,"hate/threatening":false,"illicit":null,"illicit/violent":null,"self-harm":false,"self-harm/instructions":false,"self-harm/intent":false,"sexual":false,"sexual/minors":false,"violence":true,"violence/graphic":false},
        \\"category_scores":{"harassment":0.01,"violence":0.93},
        \\"category_applied_input_types":{"violence":["text","image"]}}]}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const res = try client.moderations().create(.{
        .model = "omni-moderation-latest",
        .input = .{ .parts = &.{ .{ .text = "hi" }, .{ .image_url = "https://x/y.png" } } },
    }, .{});
    defer res.deinit();
    const r = res.value.results[0];
    try testing.expect(r.flagged);
    try testing.expect(r.categories.violence);
    try testing.expectEqual(@as(?bool, null), r.categories.illicit);
    try testing.expectApproxEqAbs(@as(f64, 0.93), r.category_scores.violence, 1e-9);
    try testing.expectEqualStrings("https://api.openai.com/v1/moderations", mock.requests.items[0].url);
    try testing.expectEqualStrings(
        \\{"input":[{"type":"text","text":"hi"},{"type":"image_url","image_url":{"url":"https://x/y.png"}}],"model":"omni-moderation-latest"}
    , mock.requests.items[0].body.?);
}

test "moderations accepts a list of strings" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"id":"modr-2","model":"m","results":[]}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const res = try client.moderations().create(.{ .input = .{ .texts = &.{ "a", "b" } } }, .{});
    defer res.deinit();
    try testing.expectEqualStrings(
        \\{"input":["a","b"]}
    , mock.requests.items[0].body.?);
}
