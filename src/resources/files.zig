//! Files API, ported from openai-node `resources/files.ts`.
//!
//! ```zig
//! const files: zigai.files.Files = .{ .client = &client };
//! const f = try files.create(.{
//!     .file = .{ .filename = "train.jsonl", .data = bytes },
//!     .purpose = .@"fine-tune",
//! }, .{});
//! defer f.deinit();
//! ```

const std = @import("std");
const Client = @import("../Client.zig");
const transport = @import("../transport.zig");
const util = @import("media_util.zig");

pub const File = util.File;
pub const Order = util.Order;
pub const CursorPage = util.CursorPage;

pub const FilePurpose = enum { assistants, batch, @"fine-tune", vision, user_data, evals };

pub const FileObject = struct {
    id: []const u8,
    bytes: u64 = 0,
    created_at: i64 = 0,
    filename: []const u8 = "",
    object: []const u8 = "file",
    /// "assistants", "assistants_output", "batch", "batch_output",
    /// "fine-tune", "fine-tune-results", "vision" or "user_data".
    purpose: []const u8 = "",
    /// "uploaded", "processed" or "error".
    status: ?[]const u8 = null,
    expires_at: ?i64 = null,
    status_details: ?[]const u8 = null,
};

pub const FileDeleted = struct {
    id: []const u8,
    object: []const u8 = "file",
    deleted: bool,
};

pub const ExpiresAfter = struct {
    anchor: []const u8 = "created_at",
    /// Between 3600 (1 hour) and 2592000 (30 days).
    seconds: u32,
};

pub const CreateParams = struct {
    file: File,
    purpose: FilePurpose,
    expires_after: ?ExpiresAfter = null,
};

pub const ListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
    purpose: ?[]const u8 = null,
};

pub const WaitOptions = struct {
    poll_interval_ms: u64 = 5000,
    max_wait_ms: u64 = 30 * 60 * 1000,
};

pub const WaitError = Client.Error || error{ProcessingTimeout};

pub const Files = struct {
    client: *Client,

    /// Uploads a file (multipart/form-data).
    pub fn create(self: Files, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FileObject) {
        return util.postMultipart(self.client, FileObject, "/files", params, opts);
    }

    /// Returns information about a file.
    pub fn retrieve(self: Files, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FileObject) {
        const path = try util.idPath(self.client.gpa, "/files", id, "");
        defer self.client.gpa.free(path);
        return self.client.request(FileObject, .GET, path, null, opts);
    }

    /// Returns one page of files. Pass `last_id` as `after` for the next page.
    pub fn list(self: Files, params: ListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(CursorPage(FileObject)) {
        const path = try util.withQuery(self.client.gpa, "/files", params);
        defer self.client.gpa.free(path);
        return self.client.request(CursorPage(FileObject), .GET, path, null, opts);
    }

    /// Deletes a file.
    pub fn delete(self: Files, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(FileDeleted) {
        const path = try util.idPath(self.client.gpa, "/files", id, "");
        defer self.client.gpa.free(path);
        return self.client.request(FileDeleted, .DELETE, path, null, opts);
    }

    /// Downloads a file's contents, up to `util.default_max_download`
    /// bytes. Caller owns the result. For large files use
    /// `contentResponse` and read the body incrementally.
    pub fn content(self: Files, id: []const u8, opts: Client.RequestOptions) util.DownloadError![]u8 {
        const res = try self.contentResponse(id, opts);
        defer res.close();
        return util.readDownload(self.client, res, util.default_max_download);
    }

    /// Like `content`, but returns the raw response. Caller must `close` it.
    pub fn contentResponse(self: Files, id: []const u8, opts: Client.RequestOptions) Client.Error!*transport.Response {
        const path = try util.idPath(self.client.gpa, "/files", id, "/content");
        defer self.client.gpa.free(path);
        return util.sendAccept(self.client, .GET, path, null, "application/binary", opts);
    }

    /// Polls until the file is "processed", "error" or "deleted", like
    /// openai-node's `files.waitForProcessing`.
    pub fn waitForProcessing(self: Files, id: []const u8, wait: WaitOptions, opts: Client.RequestOptions) WaitError!std.json.Parsed(FileObject) {
        const io = self.client.io;
        const start = std.Io.Timestamp.now(io, .awake).toMilliseconds();
        var file = try self.retrieve(id, opts);
        while (!isTerminal(file.value.status)) {
            file.deinit();
            if (wait.poll_interval_ms > 0) try io.sleep(.fromMilliseconds(@intCast(wait.poll_interval_ms)), .awake);
            file = try self.retrieve(id, opts);
            const elapsed = std.Io.Timestamp.now(io, .awake).toMilliseconds() - start;
            if (elapsed > wait.max_wait_ms) {
                file.deinit();
                return error.ProcessingTimeout;
            }
        }
        return file;
    }
};

fn isTerminal(status: ?[]const u8) bool {
    const s = status orelse return false;
    inline for (.{ "processed", "error", "deleted" }) |t| {
        if (std.mem.eql(u8, s, t)) return true;
    }
    return false;
}

const testing = std.testing;
const MockTransport = transport.MockTransport;

fn testClient(mock: *MockTransport) !Client {
    return Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
}

const file_json =
    \\{"id":"file-abc","object":"file","bytes":120,"created_at":1677610602,"filename":"train.jsonl","purpose":"fine-tune","status":"processed"}
;

test "files create sends multipart" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = file_json });
    var client = try testClient(&mock);
    defer client.deinit();
    const files: Files = .{ .client = &client };

    const f = try files.create(.{
        .file = .{ .filename = "train.jsonl", .data = "{\"a\":1}\n" },
        .purpose = .@"fine-tune",
        .expires_after = .{ .seconds = 3600 },
    }, .{});
    defer f.deinit();
    try testing.expectEqualStrings("file-abc", f.value.id);
    try testing.expectEqual(@as(u64, 120), f.value.bytes);

    const req = mock.requests.items[0];
    try testing.expectEqual(std.http.Method.POST, req.method);
    try testing.expectEqualStrings("https://api.openai.com/v1/files", req.url);
    const ct = req.header("Content-Type").?;
    try testing.expect(std.mem.startsWith(u8, ct, "multipart/form-data; boundary=zigai-form-"));
    const boundary = ct["multipart/form-data; boundary=".len..];
    const body = req.body.?;
    try testing.expect(std.mem.find(u8, body, "name=\"file\"; filename=\"train.jsonl\"\r\nContent-Type: application/octet-stream\r\n\r\n{\"a\":1}\n\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"purpose\"\r\n\r\nfine-tune\r\n") != null);
    try testing.expect(std.mem.find(u8, body, "name=\"expires_after[seconds]\"\r\n\r\n3600\r\n") != null);
    const tail = try std.fmt.allocPrint(testing.allocator, "--{s}--\r\n", .{boundary});
    defer testing.allocator.free(tail);
    try testing.expect(std.mem.endsWith(u8, body, tail));
}

test "files retrieve, list, delete, content" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = file_json });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ file_json ++ "],\"has_more\":true,\"first_id\":\"file-abc\",\"last_id\":\"file-abc\"}" });
    try mock.reply(.{ .body = "{\"id\":\"file-abc\",\"object\":\"file\",\"deleted\":true}" });
    try mock.reply(.{ .body = "raw\x00bytes" });
    var client = try testClient(&mock);
    defer client.deinit();
    const files: Files = .{ .client = &client };

    const f = try files.retrieve("file-abc", .{});
    defer f.deinit();
    try testing.expectEqualStrings("processed", f.value.status.?);

    const page = try files.list(.{ .purpose = "fine-tune", .limit = 10, .order = .asc, .after = "file-0" }, .{});
    defer page.deinit();
    try testing.expect(page.value.has_more);
    try testing.expectEqualStrings("file-abc", page.value.last_id.?);
    try testing.expectEqualStrings("train.jsonl", page.value.data[0].filename);

    const del = try files.delete("file-abc", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);

    const bytes = try files.content("file-abc", .{});
    defer testing.allocator.free(bytes);
    try testing.expectEqualStrings("raw\x00bytes", bytes);

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/files/file-abc", r[0].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/files?after=file-0&limit=10&order=asc&purpose=fine-tune", r[1].url);
    try testing.expectEqual(std.http.Method.DELETE, r[2].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/files/file-abc/content", r[3].url);
    try testing.expectEqualStrings("application/binary", r[3].header("Accept").?);
}

test "files waitForProcessing polls until terminal" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"id\":\"file-abc\",\"status\":\"uploaded\"}" });
    try mock.reply(.{ .body = "{\"id\":\"file-abc\",\"status\":\"uploaded\"}" });
    try mock.reply(.{ .body = file_json });
    var client = try testClient(&mock);
    defer client.deinit();
    const files: Files = .{ .client = &client };

    const f = try files.waitForProcessing("file-abc", .{ .poll_interval_ms = 1 }, .{});
    defer f.deinit();
    try testing.expectEqualStrings("processed", f.value.status.?);
    try testing.expectEqual(@as(usize, 3), mock.requests.items.len);
}

test "files waitForProcessing times out" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"id\":\"file-abc\",\"status\":\"uploaded\"}" });
    try mock.reply(.{ .body = "{\"id\":\"file-abc\",\"status\":\"uploaded\"}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const files: Files = .{ .client = &client };
    try testing.expectError(error.ProcessingTimeout, files.waitForProcessing("file-abc", .{ .poll_interval_ms = 5, .max_wait_ms = 1 }, .{}));
}

fn createAllocFailures(gpa: std.mem.Allocator) !void {
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .body = file_json });
    try mock.reply(.{ .body = "bytes" });
    var client = try Client.init(gpa, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const files: Files = .{ .client = &client };
    const f = try files.create(.{ .file = .{ .filename = "a", .data = "b" }, .purpose = .batch }, .{});
    f.deinit();
    const bytes = try files.content("file-abc", .{});
    gpa.free(bytes);
}

test "files create and content do not leak on allocation failure" {
    try testing.checkAllAllocationFailures(testing.allocator, createAllocFailures, .{});
}

test "files content reports ResponseTooLarge past the limit" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "0123456789" });
    var client = try testClient(&mock);
    defer client.deinit();
    const res = try (Files{ .client = &client }).contentResponse("file-abc", .{});
    defer res.close();
    try testing.expectError(error.ResponseTooLarge, util.readDownload(&client, res, 4));
}
