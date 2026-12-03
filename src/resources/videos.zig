//! Videos API (Sora), ported from openai-node `resources/videos.ts`.
//!
//! Note: OpenAI marks the Sora API as deprecated, scheduled to shut down
//! on September 24, 2026.

const std = @import("std");
const Client = @import("../Client.zig");
const transport = @import("../transport.zig");
const util = @import("media_util.zig");

pub const File = util.File;
pub const Order = util.Order;
pub const CursorPage = util.CursorPage;

pub const VideoSeconds = enum { @"4", @"8", @"12" };
pub const VideoSize = enum { @"720x1280", @"1280x720", @"1024x1792", @"1792x1024" };

pub const VideoError = struct {
    code: []const u8 = "",
    message: []const u8 = "",
    param: ?[]const u8 = null,
    type: ?[]const u8 = null,
};

pub const Video = struct {
    id: []const u8,
    completed_at: ?i64 = null,
    created_at: i64 = 0,
    @"error": ?VideoError = null,
    expires_at: ?i64 = null,
    model: []const u8 = "",
    object: []const u8 = "video",
    /// 0 to 100.
    progress: f64 = 0,
    prompt: ?[]const u8 = null,
    remixed_from_video_id: ?[]const u8 = null,
    seconds: []const u8 = "",
    size: []const u8 = "",
    /// "queued", "in_progress", "completed" or "failed".
    status: []const u8 = "",
};

pub const VideoDeleted = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "video.deleted",
};

pub const Character = struct {
    id: ?[]const u8 = null,
    created_at: i64 = 0,
    name: ?[]const u8 = null,
};

/// An image to start from: an upload, or an existing file id or URL.
pub const InputReference = union(enum) {
    file: File,
    reference: struct {
        file_id: ?[]const u8 = null,
        image_url: ?[]const u8 = null,
    },
};

pub const CreateParams = struct {
    prompt: []const u8,
    input_reference: ?InputReference = null,
    /// e.g. "sora-2", "sora-2-pro".
    model: ?[]const u8 = null,
    seconds: ?VideoSeconds = null,
    size: ?VideoSize = null,
};

pub const ListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
};

/// A source video: an upload, or the id of an existing video.
pub const VideoInput = union(enum) {
    file: File,
    id: []const u8,
};

pub const EditParams = struct {
    prompt: []const u8,
    video: VideoInput,
};

pub const ExtendParams = struct {
    prompt: []const u8,
    seconds: VideoSeconds,
    video: VideoInput,
};

pub const CreateCharacterParams = struct {
    name: []const u8,
    video: File,
};

pub const Variant = enum { video, thumbnail, spritesheet };

pub const Videos = struct {
    client: *Client,

    /// Starts a video render job.
    pub fn create(self: Videos, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Video) {
        return util.postMultipart(self.client, Video, "/videos", params, opts);
    }

    /// Fetches the latest status of a video job.
    pub fn retrieve(self: Videos, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Video) {
        const path = try util.idPath(self.client.gpa, "/videos", id, "");
        defer self.client.gpa.free(path);
        return self.client.request(Video, .GET, path, null, opts);
    }

    /// Returns one page of videos.
    pub fn list(self: Videos, params: ListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(CursorPage(Video)) {
        const path = try util.withQuery(self.client.gpa, "/videos", params);
        defer self.client.gpa.free(path);
        return self.client.request(CursorPage(Video), .GET, path, null, opts);
    }

    pub fn delete(self: Videos, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(VideoDeleted) {
        const path = try util.idPath(self.client.gpa, "/videos", id, "");
        defer self.client.gpa.free(path);
        return self.client.request(VideoDeleted, .DELETE, path, null, opts);
    }

    /// Creates a reusable character from a short video.
    pub fn createCharacter(self: Videos, params: CreateCharacterParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Character) {
        return util.postMultipart(self.client, Character, "/videos/characters", params, opts);
    }

    pub fn getCharacter(self: Videos, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Character) {
        const path = try util.idPath(self.client.gpa, "/videos/characters", id, "");
        defer self.client.gpa.free(path);
        return self.client.request(Character, .GET, path, null, opts);
    }

    /// Downloads the video (or a thumbnail or spritesheet). Caller owns the
    /// result. For large videos use `downloadContentResponse`.
    pub fn downloadContent(self: Videos, id: []const u8, variant: ?Variant, opts: Client.RequestOptions) Client.Error![]u8 {
        const res = try self.downloadContentResponse(id, variant, opts);
        defer res.close();
        return util.readBody(self.client, res);
    }

    /// Like `downloadContent`, but returns the raw response so the body can
    /// be read incrementally. Caller must `close` it.
    pub fn downloadContentResponse(self: Videos, id: []const u8, variant: ?Variant, opts: Client.RequestOptions) Client.Error!*transport.Response {
        const gpa = self.client.gpa;
        const base = try util.idPath(gpa, "/videos", id, "/content");
        defer gpa.free(base);
        const path = try util.withQuery(gpa, base, .{ .variant = variant });
        defer gpa.free(path);
        return util.sendAccept(self.client, .GET, path, null, "application/binary", opts);
    }

    /// Edits a video. An uploaded video is sent as multipart, an id as JSON.
    pub fn edit(self: Videos, params: EditParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Video) {
        return switch (params.video) {
            .file => |f| util.postMultipart(self.client, Video, "/videos/edits", .{ .prompt = params.prompt, .video = f }, opts),
            .id => |id| self.client.post(Video, "/videos/edits", .{ .prompt = params.prompt, .video = .{ .id = id } }, opts),
        };
    }

    /// Extends a video by `seconds`.
    pub fn extend(self: Videos, params: ExtendParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Video) {
        return switch (params.video) {
            .file => |f| util.postMultipart(self.client, Video, "/videos/extensions", .{ .prompt = params.prompt, .seconds = params.seconds, .video = f }, opts),
            .id => |id| self.client.post(Video, "/videos/extensions", .{ .prompt = params.prompt, .seconds = params.seconds, .video = .{ .id = id } }, opts),
        };
    }

    /// Creates a new video from an existing one with a new prompt.
    pub fn remix(self: Videos, id: []const u8, params: struct { prompt: []const u8 }, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Video) {
        const path = try util.idPath(self.client.gpa, "/videos", id, "/remix");
        defer self.client.gpa.free(path);
        return self.client.post(Video, path, params, opts);
    }
};

const testing = std.testing;
const MockTransport = transport.MockTransport;

const video_json =
    \\{"id":"video_1","object":"video","created_at":1,"completed_at":null,"error":null,"expires_at":null,"model":"sora-2","progress":0,"prompt":"a cat","remixed_from_video_id":null,"seconds":"4","size":"720x1280","status":"queued"}
;

test "videos create, retrieve, list, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = video_json });
    try mock.reply(.{ .body =
        \\{"id":"video_1","status":"failed","progress":100,"error":{"code":"moderation","message":"blocked"}}
    });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ video_json ++ "],\"has_more\":false}" });
    try mock.reply(.{ .body = "{\"id\":\"video_1\",\"object\":\"video.deleted\",\"deleted\":true}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const videos: Videos = .{ .client = &client };

    const v = try videos.create(.{
        .prompt = "a cat",
        .model = "sora-2",
        .seconds = .@"4",
        .size = .@"720x1280",
        .input_reference = .{ .reference = .{ .image_url = "https://x/y.png" } },
    }, .{});
    defer v.deinit();
    try testing.expectEqualStrings("queued", v.value.status);
    try testing.expect(v.value.completed_at == null);

    const failed = try videos.retrieve("video_1", .{});
    defer failed.deinit();
    try testing.expectEqualStrings("blocked", failed.value.@"error".?.message);

    const page = try videos.list(.{ .order = .desc }, .{});
    defer page.deinit();
    try testing.expectEqual(@as(usize, 1), page.value.data.len);

    const del = try videos.delete("video_1", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);

    const r = mock.requests.items;
    const body = r[0].body.?;
    try testing.expect(std.mem.find(u8, body, "name=\"seconds\"\r\n\r\n4\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"size\"\r\n\r\n720x1280\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"input_reference[image_url]\"\r\n\r\nhttps://x/y.png\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "file_id") == null);
    try testing.expectEqualStrings("https://api.openai.com/v1/videos?order=desc", r[2].url);
}

test "videos content, characters, edit, extend, remix" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "MP4DATA" });
    try mock.reply(.{ .body = "{\"id\":\"char_1\",\"created_at\":1,\"name\":\"Rex\"}" });
    try mock.reply(.{ .body = "{\"id\":\"char_1\",\"created_at\":1,\"name\":\"Rex\"}" });
    try mock.reply(.{ .body = video_json });
    try mock.reply(.{ .body = video_json });
    try mock.reply(.{ .body = video_json });
    try mock.reply(.{ .body = video_json });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const videos: Videos = .{ .client = &client };

    const bytes = try videos.downloadContent("video_1", .thumbnail, .{});
    defer testing.allocator.free(bytes);
    try testing.expectEqualStrings("MP4DATA", bytes);

    const c = try videos.createCharacter(.{ .name = "Rex", .video = .{ .filename = "rex.mp4", .data = "MP4", .content_type = "video/mp4" } }, .{});
    defer c.deinit();
    const g = try videos.getCharacter("char_1", .{});
    defer g.deinit();
    try testing.expectEqualStrings("Rex", g.value.name.?);

    const e1 = try videos.edit(.{ .prompt = "blue", .video = .{ .id = "video_1" } }, .{});
    defer e1.deinit();
    const e2 = try videos.edit(.{ .prompt = "blue", .video = .{ .file = .{ .filename = "v.mp4", .data = "MP4" } } }, .{});
    defer e2.deinit();
    const x = try videos.extend(.{ .prompt = "more", .seconds = .@"8", .video = .{ .id = "video_1" } }, .{});
    defer x.deinit();
    const rm = try videos.remix("video_1", .{ .prompt = "night" }, .{});
    defer rm.deinit();

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/videos/video_1/content?variant=thumbnail", r[0].url);
    try testing.expectEqualStrings("application/binary", r[0].header("Accept").?);
    try testing.expect(std.mem.find(u8, r[1].body.?, "name=\"video\"; filename=\"rex.mp4\"\r\nContent-Type: video/mp4") != null);
    try testing.expectEqualStrings("https://api.openai.com/v1/videos/characters/char_1", r[2].url);
    try testing.expectEqualStrings("{\"prompt\":\"blue\",\"video\":{\"id\":\"video_1\"}}", r[3].body.?);
    try testing.expectEqualStrings("application/json", r[3].header("Content-Type").?);
    try testing.expect(std.mem.startsWith(u8, r[4].header("Content-Type").?, "multipart/form-data"));
    try testing.expectEqualStrings("https://api.openai.com/v1/videos/extensions", r[5].url);
    try testing.expectEqualStrings("{\"prompt\":\"more\",\"seconds\":\"8\",\"video\":{\"id\":\"video_1\"}}", r[5].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/videos/video_1/remix", r[6].url);
    try testing.expectEqualStrings("{\"prompt\":\"night\"}", r[6].body.?);
}
