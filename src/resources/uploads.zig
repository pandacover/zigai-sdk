//! Uploads API, ported from openai-node `resources/uploads`.
//!
//! Large files are sent in parts of up to 64 MB: `create` an upload, add
//! `parts().create` for each chunk, then `complete` with the part ids.

const std = @import("std");
const Client = @import("../Client.zig");
const util = @import("media_util.zig");
const files = @import("files.zig");

pub const File = util.File;

pub const Upload = struct {
    id: []const u8,
    bytes: u64 = 0,
    created_at: i64 = 0,
    expires_at: i64 = 0,
    filename: []const u8 = "",
    object: []const u8 = "upload",
    purpose: []const u8 = "",
    /// "pending", "completed", "cancelled" or "expired".
    status: []const u8 = "",
    /// The ready File once the upload is completed.
    file: ?files.FileObject = null,
};

pub const UploadPart = struct {
    id: []const u8,
    created_at: i64 = 0,
    object: []const u8 = "upload.part",
    upload_id: []const u8 = "",
};

pub const CreateParams = struct {
    bytes: u64,
    filename: []const u8,
    mime_type: []const u8,
    purpose: files.FilePurpose,
    expires_after: ?files.ExpiresAfter = null,
};

pub const CompleteParams = struct {
    part_ids: []const []const u8,
    md5: ?[]const u8 = null,
};

pub const PartCreateParams = struct {
    data: File,
};

pub const Uploads = struct {
    client: *Client,

    /// Starts an upload you can add parts to.
    pub fn create(self: Uploads, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Upload) {
        return self.client.post(Upload, "/uploads", params, opts);
    }

    /// Cancels an upload. No parts can be added after this.
    pub fn cancel(self: Uploads, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Upload) {
        const path = try util.idPath(self.client.gpa, "/uploads", id, "/cancel");
        defer self.client.gpa.free(path);
        return self.client.request(Upload, .POST, path, null, opts);
    }

    /// Completes an upload. `part_ids` sets the order of the parts.
    pub fn complete(self: Uploads, id: []const u8, params: CompleteParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Upload) {
        const path = try util.idPath(self.client.gpa, "/uploads", id, "/complete");
        defer self.client.gpa.free(path);
        return self.client.post(Upload, path, params, opts);
    }

    pub fn parts(self: Uploads) Parts {
        return .{ .client = self.client };
    }
};

pub const Parts = struct {
    client: *Client,

    /// Adds one part (up to 64 MB) to an upload.
    pub fn create(self: Parts, upload_id: []const u8, params: PartCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(UploadPart) {
        const path = try util.idPath(self.client.gpa, "/uploads", upload_id, "/parts");
        defer self.client.gpa.free(path);
        return util.postMultipart(self.client, UploadPart, path, params, opts);
    }
};

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "uploads create, add part, complete, cancel" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"id":"upload_1","object":"upload","bytes":4,"created_at":1,"expires_at":2,"filename":"a.jsonl","purpose":"batch","status":"pending"}
    });
    try mock.reply(.{ .body =
        \\{"id":"part_1","object":"upload.part","created_at":1,"upload_id":"upload_1"}
    });
    try mock.reply(.{ .body =
        \\{"id":"upload_1","object":"upload","bytes":4,"created_at":1,"expires_at":2,"filename":"a.jsonl","purpose":"batch","status":"completed","file":{"id":"file-1","object":"file","bytes":4,"created_at":1,"filename":"a.jsonl","purpose":"batch","status":"uploaded"}}
    });
    try mock.reply(.{ .body =
        \\{"id":"upload_2","object":"upload","status":"cancelled"}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const uploads: Uploads = .{ .client = &client };

    const up = try uploads.create(.{ .bytes = 4, .filename = "a.jsonl", .mime_type = "text/jsonl", .purpose = .batch }, .{});
    defer up.deinit();
    try testing.expectEqualStrings("pending", up.value.status);

    const part = try uploads.parts().create("upload_1", .{ .data = .{ .filename = "blob", .data = "abcd" } }, .{});
    defer part.deinit();
    try testing.expectEqualStrings("part_1", part.value.id);

    const done = try uploads.complete("upload_1", .{ .part_ids = &.{"part_1"} }, .{});
    defer done.deinit();
    try testing.expectEqualStrings("file-1", done.value.file.?.id);

    const c = try uploads.cancel("upload_2", .{});
    defer c.deinit();
    try testing.expectEqualStrings("cancelled", c.value.status);

    const r = mock.requests.items;
    try testing.expectEqualStrings(
        \\{"bytes":4,"filename":"a.jsonl","mime_type":"text/jsonl","purpose":"batch"}
    , r[0].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/uploads/upload_1/parts", r[1].url);
    try testing.expect(std.mem.find(u8, r[1].body.?, "name=\"data\"; filename=\"blob\"") != null);
    try testing.expectEqualStrings("https://api.openai.com/v1/uploads/upload_1/complete", r[2].url);
    try testing.expectEqualStrings("{\"part_ids\":[\"part_1\"]}", r[2].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/uploads/upload_2/cancel", r[3].url);
    try testing.expectEqual(std.http.Method.POST, r[3].method);
}
