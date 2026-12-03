//! Containers API, ported from openai-node `client.containers`.
//!
//! Containers are sandboxes used by the code interpreter tool.
//!
//! ```zig
//! const containers = zigai.containers.Containers{ .client = &client };
//! const c = try containers.create(.{ .name = "scratch" }, .{});
//! defer c.deinit();
//! ```

const std = @import("std");
const Client = @import("../Client.zig");
const common = @import("common.zig");

const Error = common.Error;
const RequestOptions = common.RequestOptions;
const Parsed = std.json.Parsed;

pub const CursorPage = common.CursorPage;
pub const Order = common.Order;

pub const Container = struct {
    id: []const u8,
    object: []const u8 = "container",
    created_at: i64 = 0,
    name: []const u8 = "",
    status: []const u8 = "",
    expires_after: ?struct { anchor: ?[]const u8 = null, minutes: ?u32 = null } = null,
    last_active_at: ?i64 = null,
    /// "1g", "4g", "16g" or "64g".
    memory_limit: ?[]const u8 = null,
    network_policy: ?std.json.Value = null,
};

pub const CreateParams = struct {
    name: []const u8,
    /// Only `last_active_at` is supported as the anchor.
    expires_after: ?struct { anchor: []const u8 = "last_active_at", minutes: u32 } = null,
    file_ids: ?[]const []const u8 = null,
    memory_limit: ?[]const u8 = null,
    /// `{"type":"disabled"}` or `{"type":"allowlist","allowed_domains":[...]}`.
    network_policy: ?std.json.Value = null,
    /// Skill references or inline skills, as JSON.
    skills: ?std.json.Value = null,
};

pub const ListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    /// Filter by container name.
    name: ?[]const u8 = null,
    order: ?Order = null,
};

pub const Containers = struct {
    client: *Client,

    fn api(self: Containers) common.Api {
        return .{ .client = self.client };
    }

    pub fn files(self: Containers) Files {
        return .{ .client = self.client };
    }

    pub fn create(self: Containers, params: CreateParams, opts: RequestOptions) Error!Parsed(Container) {
        return self.api().post(Container, "/containers", params, opts);
    }

    pub fn retrieve(self: Containers, id: []const u8, opts: RequestOptions) Error!Parsed(Container) {
        const p = try common.path(self.client.gpa, "/containers/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().get(Container, p, null, opts);
    }

    pub fn list(self: Containers, params: ListParams, opts: RequestOptions) Error!Parsed(CursorPage(Container)) {
        return self.api().get(CursorPage(Container), "/containers", params, opts);
    }

    /// Deletes a container. The API returns no body.
    pub fn delete(self: Containers, id: []const u8, opts: RequestOptions) Error!void {
        const p = try common.path(self.client.gpa, "/containers/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().discard(.DELETE, p, "*/*", opts);
    }
};

pub const ContainerFile = struct {
    id: []const u8,
    object: []const u8 = "container.file",
    bytes: ?u64 = null,
    container_id: []const u8 = "",
    created_at: i64 = 0,
    path: []const u8 = "",
    /// "user" or "assistant".
    source: []const u8 = "",
};

pub const FileListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
};

pub const Files = struct {
    client: *Client,

    fn api(self: Files) common.Api {
        return .{ .client = self.client };
    }

    /// Copies a file uploaded with the Files API into the container.
    /// Uploading raw bytes needs multipart support, which is not wired up
    /// here yet.
    pub fn create(self: Files, container_id: []const u8, file_id: []const u8, opts: RequestOptions) Error!Parsed(ContainerFile) {
        const p = try common.path(self.client.gpa, "/containers/{s}/files", .{container_id});
        defer self.client.gpa.free(p);
        return self.api().post(ContainerFile, p, .{ .file_id = file_id }, opts);
    }

    pub fn retrieve(self: Files, container_id: []const u8, file_id: []const u8, opts: RequestOptions) Error!Parsed(ContainerFile) {
        const p = try common.path(self.client.gpa, "/containers/{s}/files/{s}", .{ container_id, file_id });
        defer self.client.gpa.free(p);
        return self.api().get(ContainerFile, p, null, opts);
    }

    pub fn list(self: Files, container_id: []const u8, params: FileListParams, opts: RequestOptions) Error!Parsed(CursorPage(ContainerFile)) {
        const p = try common.path(self.client.gpa, "/containers/{s}/files", .{container_id});
        defer self.client.gpa.free(p);
        return self.api().get(CursorPage(ContainerFile), p, params, opts);
    }

    /// Deletes a file from the container. The API returns no body.
    pub fn delete(self: Files, container_id: []const u8, file_id: []const u8, opts: RequestOptions) Error!void {
        const p = try common.path(self.client.gpa, "/containers/{s}/files/{s}", .{ container_id, file_id });
        defer self.client.gpa.free(p);
        return self.api().discard(.DELETE, p, "*/*", opts);
    }

    /// Downloads the file into memory, like
    /// `containers.files.content.retrieve`. Files over `max_len` fail with
    /// `error.ResponseTooLarge`; use `contentTo` to stream large files.
    /// Caller owns the result.
    pub fn content(self: Files, container_id: []const u8, file_id: []const u8, max_len: usize, opts: RequestOptions) (Error || error{ResponseTooLarge})![]u8 {
        const p = try common.path(self.client.gpa, "/containers/{s}/files/{s}/content", .{ container_id, file_id });
        defer self.client.gpa.free(p);
        const o = try self.api().options(opts, &.{.{ .name = "Accept", .value = "application/binary" }});
        defer self.api().freeOpts(opts, o);
        const res = try self.client.send(.GET, p, null, o);
        defer res.close();
        return res.readAll(self.client.gpa, max_len) catch |err| switch (err) {
            error.OutOfMemory => error.OutOfMemory,
            error.StreamTooLong => error.ResponseTooLarge,
            error.ReadFailed => error.ApiConnection,
        };
    }

    /// Streams the file's bytes into `writer` without buffering it all.
    /// Returns the number of bytes written.
    pub fn contentTo(self: Files, container_id: []const u8, file_id: []const u8, writer: *std.Io.Writer, opts: RequestOptions) (Error || error{WriteFailed})!u64 {
        const p = try common.path(self.client.gpa, "/containers/{s}/files/{s}/content", .{ container_id, file_id });
        defer self.client.gpa.free(p);
        return self.api().streamTo(.GET, p, "application/binary", writer, opts);
    }
};

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "containers create, retrieve, list, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const c =
        \\{"id":"cntr_1","object":"container","created_at":1,"name":"scratch","status":"running","expires_after":{"anchor":"last_active_at","minutes":20},"memory_limit":"4g"}
    ;
    try mock.reply(.{ .body = c });
    try mock.reply(.{ .body = c });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ c ++ "],\"has_more\":false,\"first_id\":\"cntr_1\",\"last_id\":\"cntr_1\"}" });
    try mock.reply(.{});
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const containers: Containers = .{ .client = &client };

    const created = try containers.create(.{ .name = "scratch", .expires_after = .{ .minutes = 20 }, .memory_limit = "4g" }, .{});
    defer created.deinit();
    try testing.expectEqual(@as(?u32, 20), created.value.expires_after.?.minutes);
    try testing.expectEqualStrings(
        \\{"name":"scratch","expires_after":{"anchor":"last_active_at","minutes":20},"memory_limit":"4g"}
    , mock.requests.items[0].body.?);

    (try containers.retrieve("cntr_1", .{})).deinit();
    const page = try containers.list(.{ .name = "scratch", .limit = 5 }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("running", page.value.data[0].status);
    try containers.delete("cntr_1", .{});

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/containers/cntr_1", r[1].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/containers?limit=5&name=scratch", r[2].url);
    try testing.expectEqual(std.http.Method.DELETE, r[3].method);
    try testing.expectEqualStrings("*/*", r[3].header("Accept").?);
    // Containers are not a beta API.
    try testing.expect(r[0].header("OpenAI-Beta") == null);
}

test "container files" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const f =
        \\{"id":"cfile_1","object":"container.file","bytes":5,"container_id":"cntr_1","created_at":1,"path":"/mnt/data/a.txt","source":"user"}
    ;
    try mock.reply(.{ .body = f });
    try mock.reply(.{ .body = f });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ f ++ "],\"has_more\":false}" });
    try mock.reply(.{ .body = "hello" });
    try mock.reply(.{});
    try mock.reply(.{ .body = "hello" });
    try mock.reply(.{ .body = "hello" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const files = (Containers{ .client = &client }).files();

    const created = try files.create("cntr_1", "file_1", .{});
    defer created.deinit();
    try testing.expectEqualStrings("/mnt/data/a.txt", created.value.path);
    try testing.expectEqualStrings("{\"file_id\":\"file_1\"}", mock.requests.items[0].body.?);

    (try files.retrieve("cntr_1", "cfile_1", .{})).deinit();
    (try files.list("cntr_1", .{ .order = .asc }, .{})).deinit();
    const bytes = try files.content("cntr_1", "cfile_1", 1024, .{});
    defer testing.allocator.free(bytes);
    try testing.expectEqualStrings("hello", bytes);
    try files.delete("cntr_1", "cfile_1", .{});

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/containers/cntr_1/files/cfile_1", r[1].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/containers/cntr_1/files?order=asc", r[2].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/containers/cntr_1/files/cfile_1/content", r[3].url);
    try testing.expectEqualStrings("application/binary", r[3].header("Accept").?);
    try testing.expectEqual(std.http.Method.DELETE, r[4].method);

    // Too large for the limit gives a clear error.
    try testing.expectError(error.ResponseTooLarge, files.content("cntr_1", "cfile_1", 3, .{}));

    // contentTo streams into any writer.
    var out: std.Io.Writer.Allocating = .init(testing.allocator);
    defer out.deinit();
    const n = try files.contentTo("cntr_1", "cfile_1", &out.writer, .{});
    try testing.expectEqual(@as(u64, 5), n);
    try testing.expectEqualStrings("hello", out.written());
}
