//! Vector Stores API, ported from openai-node `client.vectorStores`.
//!
//! ```zig
//! const vs = zigai.vector_stores.VectorStores{ .client = &client };
//! const store = try vs.create(.{ .name = "docs", .file_ids = &.{"file_1"} }, .{});
//! defer store.deinit();
//! ```

const std = @import("std");
const Client = @import("../Client.zig");
const common = @import("common.zig");

const Error = common.Error;
const RequestOptions = common.RequestOptions;
const Parsed = std.json.Parsed;

pub const CursorPage = common.CursorPage;
pub const Page = common.Page;
pub const Order = common.Order;
pub const ListParams = common.ListParams;
pub const ExpiresAfter = common.ExpiresAfter;

/// How files are split into chunks. `auto` uses 800 token chunks with 400
/// token overlap.
pub const ChunkingStrategy = union(enum) {
    auto,
    static: struct { max_chunk_size_tokens: u32, chunk_overlap_tokens: u32 },

    pub fn jsonStringify(self: ChunkingStrategy, jw: anytype) !void {
        try jw.beginObject();
        try jw.objectField("type");
        try jw.write(@tagName(self));
        switch (self) {
            .auto => {},
            .static => |s| {
                try jw.objectField("static");
                try jw.write(s);
            },
        }
        try jw.endObject();
    }
};

pub const FileCounts = struct {
    cancelled: u64 = 0,
    completed: u64 = 0,
    failed: u64 = 0,
    in_progress: u64 = 0,
    total: u64 = 0,
};

pub const VectorStore = struct {
    id: []const u8,
    object: []const u8 = "vector_store",
    created_at: i64 = 0,
    name: []const u8 = "",
    /// "expired", "in_progress" or "completed".
    status: []const u8 = "",
    usage_bytes: u64 = 0,
    file_counts: FileCounts = .{},
    last_active_at: ?i64 = null,
    expires_after: ?ExpiresAfter = null,
    expires_at: ?i64 = null,
    metadata: ?std.json.Value = null,
};

pub const CreateParams = struct {
    name: ?[]const u8 = null,
    description: ?[]const u8 = null,
    file_ids: ?[]const []const u8 = null,
    chunking_strategy: ?ChunkingStrategy = null,
    expires_after: ?ExpiresAfter = null,
    metadata: ?std.json.Value = null,
};

pub const UpdateParams = struct {
    name: ?[]const u8 = null,
    expires_after: ?ExpiresAfter = null,
    metadata: ?std.json.Value = null,
};

/// Query for `search`: one string or several.
pub const SearchQuery = union(enum) {
    text: []const u8,
    texts: []const []const u8,

    pub fn jsonStringify(self: SearchQuery, jw: anytype) !void {
        switch (self) {
            inline else => |v| try jw.write(v),
        }
    }
};

pub const SearchParams = struct {
    query: SearchQuery,
    /// A comparison or compound filter on file attributes, as JSON.
    filters: ?std.json.Value = null,
    max_num_results: ?u32 = null,
    ranking_options: ?struct {
        ranker: ?[]const u8 = null,
        score_threshold: ?f64 = null,
    } = null,
    rewrite_query: ?bool = null,
};

pub const SearchResult = struct {
    file_id: []const u8,
    filename: []const u8 = "",
    score: f64 = 0,
    content: []const struct { type: []const u8 = "text", text: []const u8 = "" } = &.{},
    attributes: ?std.json.Value = null,
};

pub const SearchResultsPage = struct {
    object: []const u8 = "vector_store.search_results.page",
    search_query: ?std.json.Value = null,
    data: []const SearchResult,
    has_more: bool = false,
    next_page: ?[]const u8 = null,
};

pub const VectorStores = struct {
    client: *Client,

    fn api(self: VectorStores) common.Api {
        return .{ .client = self.client, .beta = true };
    }

    pub fn files(self: VectorStores) Files {
        return .{ .client = self.client };
    }

    pub fn fileBatches(self: VectorStores) FileBatches {
        return .{ .client = self.client };
    }

    pub fn create(self: VectorStores, params: CreateParams, opts: RequestOptions) Error!Parsed(VectorStore) {
        return self.api().post(VectorStore, "/vector_stores", params, opts);
    }

    pub fn retrieve(self: VectorStores, id: []const u8, opts: RequestOptions) Error!Parsed(VectorStore) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().get(VectorStore, p, null, opts);
    }

    pub fn update(self: VectorStores, id: []const u8, params: UpdateParams, opts: RequestOptions) Error!Parsed(VectorStore) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().post(VectorStore, p, params, opts);
    }

    /// Lists one page of vector stores. Pass `last_id` as `after` for the next.
    pub fn list(self: VectorStores, params: ListParams, opts: RequestOptions) Error!Parsed(CursorPage(VectorStore)) {
        return self.api().get(CursorPage(VectorStore), "/vector_stores", params, opts);
    }

    pub fn delete(self: VectorStores, id: []const u8, opts: RequestOptions) Error!Parsed(common.Deleted) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().delete(common.Deleted, p, opts);
    }

    /// Searches a vector store for chunks relevant to a query.
    pub fn search(self: VectorStores, id: []const u8, params: SearchParams, opts: RequestOptions) Error!Parsed(SearchResultsPage) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/search", .{id});
        defer self.client.gpa.free(p);
        return self.api().post(SearchResultsPage, p, params, opts);
    }
};

// Files

pub const LastError = struct {
    code: []const u8 = "",
    message: []const u8 = "",
};

pub const VectorStoreFile = struct {
    id: []const u8,
    object: []const u8 = "vector_store.file",
    created_at: i64 = 0,
    vector_store_id: []const u8 = "",
    /// "in_progress", "completed", "cancelled" or "failed".
    status: []const u8 = "",
    usage_bytes: u64 = 0,
    last_error: ?LastError = null,
    attributes: ?std.json.Value = null,
    chunking_strategy: ?std.json.Value = null,
};

pub const FileStatus = enum { in_progress, completed, failed, cancelled };

pub const FileCreateParams = struct {
    /// Id of a file uploaded with the Files API.
    file_id: []const u8,
    /// Up to 16 string, number or boolean values to filter on.
    attributes: ?std.json.Value = null,
    chunking_strategy: ?ChunkingStrategy = null,
};

pub const FileListParams = struct {
    after: ?[]const u8 = null,
    before: ?[]const u8 = null,
    filter: ?FileStatus = null,
    limit: ?u32 = null,
    order: ?Order = null,
};

pub const FileContent = struct {
    type: ?[]const u8 = null,
    text: ?[]const u8 = null,
};

pub const PollOptions = struct {
    /// Fixed wait between checks. Defaults to the server hint or 5 seconds.
    interval_ms: ?u64 = null,
};

const file_intermediate: []const []const u8 = &.{"in_progress"};
const file_terminal: []const []const u8 = &.{ "completed", "failed", "cancelled" };

pub const Files = struct {
    client: *Client,

    fn api(self: Files) common.Api {
        return .{ .client = self.client, .beta = true };
    }

    /// Attaches an uploaded file to a vector store.
    pub fn create(self: Files, vector_store_id: []const u8, params: FileCreateParams, opts: RequestOptions) Error!Parsed(VectorStoreFile) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/files", .{vector_store_id});
        defer self.client.gpa.free(p);
        return self.api().post(VectorStoreFile, p, params, opts);
    }

    pub fn retrieve(self: Files, vector_store_id: []const u8, file_id: []const u8, opts: RequestOptions) Error!Parsed(VectorStoreFile) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/files/{s}", .{ vector_store_id, file_id });
        defer self.client.gpa.free(p);
        return self.api().get(VectorStoreFile, p, null, opts);
    }

    /// Replaces the file's attributes.
    pub fn update(self: Files, vector_store_id: []const u8, file_id: []const u8, attributes: std.json.Value, opts: RequestOptions) Error!Parsed(VectorStoreFile) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/files/{s}", .{ vector_store_id, file_id });
        defer self.client.gpa.free(p);
        return self.api().post(VectorStoreFile, p, .{ .attributes = attributes }, opts);
    }

    pub fn list(self: Files, vector_store_id: []const u8, params: FileListParams, opts: RequestOptions) Error!Parsed(CursorPage(VectorStoreFile)) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/files", .{vector_store_id});
        defer self.client.gpa.free(p);
        return self.api().get(CursorPage(VectorStoreFile), p, params, opts);
    }

    /// Removes the file from the vector store. The file itself is kept.
    pub fn delete(self: Files, vector_store_id: []const u8, file_id: []const u8, opts: RequestOptions) Error!Parsed(common.Deleted) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/files/{s}", .{ vector_store_id, file_id });
        defer self.client.gpa.free(p);
        return self.api().delete(common.Deleted, p, opts);
    }

    /// Returns the parsed text content of a vector store file.
    pub fn content(self: Files, vector_store_id: []const u8, file_id: []const u8, opts: RequestOptions) Error!Parsed(Page(FileContent)) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/files/{s}/content", .{ vector_store_id, file_id });
        defer self.client.gpa.free(p);
        return self.api().get(Page(FileContent), p, null, opts);
    }

    /// Waits until the file is no longer `in_progress`.
    pub fn poll(self: Files, vector_store_id: []const u8, file_id: []const u8, poll_opts: PollOptions, opts: RequestOptions) Error!Parsed(VectorStoreFile) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/files/{s}", .{ vector_store_id, file_id });
        defer self.client.gpa.free(p);
        return self.api().poll(VectorStoreFile, p, file_intermediate, file_terminal, poll_opts.interval_ms, opts);
    }

    /// Attaches a file and waits for processing to finish.
    pub fn createAndPoll(self: Files, vector_store_id: []const u8, params: FileCreateParams, poll_opts: PollOptions, opts: RequestOptions) Error!Parsed(VectorStoreFile) {
        const created = try self.create(vector_store_id, params, opts);
        defer created.deinit();
        return self.poll(vector_store_id, created.value.id, poll_opts, opts);
    }
};

// File batches

pub const VectorStoreFileBatch = struct {
    id: []const u8,
    object: []const u8 = "vector_store.files_batch",
    created_at: i64 = 0,
    vector_store_id: []const u8 = "",
    /// "in_progress", "completed", "cancelled" or "failed".
    status: []const u8 = "",
    file_counts: FileCounts = .{},
};

pub const BatchFile = struct {
    file_id: []const u8,
    attributes: ?std.json.Value = null,
    chunking_strategy: ?ChunkingStrategy = null,
};

/// Give either `file_ids` (shared `attributes` and `chunking_strategy`) or
/// `files` (per-file settings), not both.
pub const FileBatchCreateParams = struct {
    file_ids: ?[]const []const u8 = null,
    files: ?[]const BatchFile = null,
    attributes: ?std.json.Value = null,
    chunking_strategy: ?ChunkingStrategy = null,
};

pub const FileBatches = struct {
    client: *Client,

    fn api(self: FileBatches) common.Api {
        return .{ .client = self.client, .beta = true };
    }

    pub fn create(self: FileBatches, vector_store_id: []const u8, params: FileBatchCreateParams, opts: RequestOptions) Error!Parsed(VectorStoreFileBatch) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/file_batches", .{vector_store_id});
        defer self.client.gpa.free(p);
        return self.api().post(VectorStoreFileBatch, p, params, opts);
    }

    pub fn retrieve(self: FileBatches, vector_store_id: []const u8, batch_id: []const u8, opts: RequestOptions) Error!Parsed(VectorStoreFileBatch) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/file_batches/{s}", .{ vector_store_id, batch_id });
        defer self.client.gpa.free(p);
        return self.api().get(VectorStoreFileBatch, p, null, opts);
    }

    /// Cancels a batch. Files not yet processed are skipped.
    pub fn cancel(self: FileBatches, vector_store_id: []const u8, batch_id: []const u8, opts: RequestOptions) Error!Parsed(VectorStoreFileBatch) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/file_batches/{s}/cancel", .{ vector_store_id, batch_id });
        defer self.client.gpa.free(p);
        return self.api().post(VectorStoreFileBatch, p, null, opts);
    }

    pub fn listFiles(self: FileBatches, vector_store_id: []const u8, batch_id: []const u8, params: FileListParams, opts: RequestOptions) Error!Parsed(CursorPage(VectorStoreFile)) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/file_batches/{s}/files", .{ vector_store_id, batch_id });
        defer self.client.gpa.free(p);
        return self.api().get(CursorPage(VectorStoreFile), p, params, opts);
    }

    /// Waits until the batch is no longer `in_progress`.
    pub fn poll(self: FileBatches, vector_store_id: []const u8, batch_id: []const u8, poll_opts: PollOptions, opts: RequestOptions) Error!Parsed(VectorStoreFileBatch) {
        const p = try common.path(self.client.gpa, "/vector_stores/{s}/file_batches/{s}", .{ vector_store_id, batch_id });
        defer self.client.gpa.free(p);
        return self.api().poll(VectorStoreFileBatch, p, file_intermediate, file_terminal, poll_opts.interval_ms, opts);
    }

    /// Creates a batch and waits for it to finish.
    pub fn createAndPoll(self: FileBatches, vector_store_id: []const u8, params: FileBatchCreateParams, poll_opts: PollOptions, opts: RequestOptions) Error!Parsed(VectorStoreFileBatch) {
        const created = try self.create(vector_store_id, params, opts);
        defer created.deinit();
        return self.poll(vector_store_id, created.value.id, poll_opts, opts);
    }
};

// Tests

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

fn testClient(mock: *MockTransport) !Client {
    return Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
}

const store_json =
    \\{"id":"vs_1","object":"vector_store","created_at":1,"name":"docs","status":"completed","usage_bytes":10,
    \\ "file_counts":{"in_progress":0,"completed":2,"failed":0,"cancelled":0,"total":2},"last_active_at":2,"metadata":{}}
;

test "vector stores create, retrieve, update, list, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = store_json });
    try mock.reply(.{ .body = store_json });
    try mock.reply(.{ .body = store_json });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ store_json ++ "],\"first_id\":\"vs_1\",\"last_id\":\"vs_1\",\"has_more\":true}" });
    try mock.reply(.{ .body = "{\"id\":\"vs_1\",\"object\":\"vector_store.deleted\",\"deleted\":true}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const vs: VectorStores = .{ .client = &client };

    const created = try vs.create(.{
        .name = "docs",
        .file_ids = &.{"file_1"},
        .chunking_strategy = .{ .static = .{ .max_chunk_size_tokens = 800, .chunk_overlap_tokens = 400 } },
        .expires_after = .{ .days = 7 },
    }, .{});
    defer created.deinit();
    try testing.expectEqual(@as(u64, 2), created.value.file_counts.completed);
    try testing.expectEqualStrings(
        \\{"name":"docs","file_ids":["file_1"],"chunking_strategy":{"type":"static","static":{"max_chunk_size_tokens":800,"chunk_overlap_tokens":400}},"expires_after":{"anchor":"last_active_at","days":7}}
    , mock.requests.items[0].body.?);
    try testing.expectEqualStrings("assistants=v2", mock.requests.items[0].header("OpenAI-Beta").?);

    (try vs.retrieve("vs_1", .{})).deinit();
    (try vs.update("vs_1", .{ .name = "renamed" }, .{})).deinit();
    const page = try vs.list(.{ .limit = 1, .order = .desc, .after = "vs_0" }, .{});
    defer page.deinit();
    try testing.expect(page.value.has_more);
    try testing.expectEqualStrings("vs_1", page.value.last_id.?);
    const del = try vs.delete("vs_1", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/vector_stores/vs_1", r[1].url);
    try testing.expectEqual(std.http.Method.POST, r[2].method);
    try testing.expectEqualStrings("{\"name\":\"renamed\"}", r[2].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/vector_stores?after=vs_0&limit=1&order=desc", r[3].url);
    try testing.expectEqual(std.http.Method.DELETE, r[4].method);
    for (r) |req| try testing.expectEqualStrings("assistants=v2", req.header("OpenAI-Beta").?);
}

test "vector stores search" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"vector_store.search_results.page","search_query":["refund policy"],"data":[
        \\ {"file_id":"file_1","filename":"faq.md","score":0.91,"attributes":{"lang":"en"},"content":[{"type":"text","text":"Refunds take 5 days."}]}
        \\],"has_more":false,"next_page":null}
    });
    var client = try testClient(&mock);
    defer client.deinit();
    const vs: VectorStores = .{ .client = &client };

    const res = try vs.search("vs_1", .{ .query = .{ .text = "refund policy" }, .max_num_results = 3, .ranking_options = .{ .score_threshold = 0.5 } }, .{});
    defer res.deinit();
    try testing.expectEqualStrings("faq.md", res.value.data[0].filename);
    try testing.expectEqualStrings("Refunds take 5 days.", res.value.data[0].content[0].text);
    try testing.expectEqualStrings("https://api.openai.com/v1/vector_stores/vs_1/search", mock.requests.items[0].url);
    try testing.expectEqualStrings(
        \\{"query":"refund policy","max_num_results":3,"ranking_options":{"score_threshold":0.5}}
    , mock.requests.items[0].body.?);
}

test "vector store files: create, list, content, update, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const file_json =
        \\{"id":"file_1","object":"vector_store.file","created_at":1,"vector_store_id":"vs_1","status":"in_progress","usage_bytes":0,"last_error":null}
    ;
    try mock.reply(.{ .body = file_json });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ file_json ++ "],\"has_more\":false}" });
    try mock.reply(.{ .body = "{\"object\":\"vector_store.file_content.page\",\"data\":[{\"type\":\"text\",\"text\":\"hello\"}]}" });
    try mock.reply(.{ .body = file_json });
    try mock.reply(.{ .body = "{\"id\":\"file_1\",\"object\":\"vector_store.file.deleted\",\"deleted\":true}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const f = (VectorStores{ .client = &client }).files();

    (try f.create("vs_1", .{ .file_id = "file_1", .chunking_strategy = .auto }, .{})).deinit();
    try testing.expectEqualStrings(
        \\{"file_id":"file_1","chunking_strategy":{"type":"auto"}}
    , mock.requests.items[0].body.?);

    const page = try f.list("vs_1", .{ .filter = .completed }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("in_progress", page.value.data[0].status);

    const c = try f.content("vs_1", "file_1", .{});
    defer c.deinit();
    try testing.expectEqualStrings("hello", c.value.data[0].text.?);

    var attrs: std.json.ObjectMap = .empty;
    defer attrs.deinit(testing.allocator);
    try attrs.put(testing.allocator, "lang", .{ .string = "en" });
    (try f.update("vs_1", "file_1", .{ .object = attrs }, .{})).deinit();
    (try f.delete("vs_1", "file_1", .{})).deinit();

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/vector_stores/vs_1/files?filter=completed", r[1].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/vector_stores/vs_1/files/file_1/content", r[2].url);
    try testing.expectEqualStrings("{\"attributes\":{\"lang\":\"en\"}}", r[3].body.?);
    try testing.expectEqual(std.http.Method.DELETE, r[4].method);
}

test "vector store files createAndPoll waits for completion" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"id\":\"file_1\",\"status\":\"in_progress\"}" });
    try mock.reply(.{ .body = "{\"id\":\"file_1\",\"status\":\"in_progress\"}", .headers = &.{.{ .name = "openai-poll-after-ms", .value = "1" }} });
    try mock.reply(.{ .body = "{\"id\":\"file_1\",\"status\":\"completed\",\"usage_bytes\":42}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const f = (VectorStores{ .client = &client }).files();

    const done = try f.createAndPoll("vs_1", .{ .file_id = "file_1" }, .{}, .{});
    defer done.deinit();
    try testing.expectEqualStrings("completed", done.value.status);
    try testing.expectEqual(@as(u64, 42), done.value.usage_bytes);
    try testing.expectEqual(@as(usize, 3), mock.requests.items.len);
    try testing.expectEqualStrings("true", mock.requests.items[1].header("X-Stainless-Poll-Helper").?);
    try testing.expectEqual(std.http.Method.GET, mock.requests.items[2].method);
}

test "vector store file batches" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const batch =
        \\{"id":"vsfb_1","object":"vector_store.files_batch","vector_store_id":"vs_1","status":"in_progress","file_counts":{"in_progress":2,"total":2}}
    ;
    try mock.reply(.{ .body = batch });
    try mock.reply(.{ .body = "{\"id\":\"vsfb_1\",\"status\":\"completed\",\"file_counts\":{\"completed\":2,\"total\":2}}" });
    try mock.reply(.{ .body = "{\"id\":\"vsfb_1\",\"status\":\"cancelled\"}" });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[],\"has_more\":false}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const b = (VectorStores{ .client = &client }).fileBatches();

    const done = try b.createAndPoll("vs_1", .{ .files = &.{ .{ .file_id = "f1" }, .{ .file_id = "f2", .chunking_strategy = .auto } } }, .{ .interval_ms = 0 }, .{});
    defer done.deinit();
    try testing.expectEqual(@as(u64, 2), done.value.file_counts.completed);
    try testing.expectEqualStrings(
        \\{"files":[{"file_id":"f1"},{"file_id":"f2","chunking_strategy":{"type":"auto"}}]}
    , mock.requests.items[0].body.?);
    try testing.expectEqualStrings("0", mock.requests.items[1].header("X-Stainless-Custom-Poll-Interval").?);

    (try b.cancel("vs_1", "vsfb_1", .{})).deinit();
    (try b.listFiles("vs_1", "vsfb_1", .{ .limit = 10 }, .{})).deinit();
    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/vector_stores/vs_1/file_batches/vsfb_1/cancel", r[2].url);
    try testing.expectEqual(std.http.Method.POST, r[2].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/vector_stores/vs_1/file_batches/vsfb_1/files?limit=10", r[3].url);
}
test {
    _ = common;
}

test "poll waits on unknown status and rejects a missing status" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"id\":\"file_1\",\"status\":\"some_new_state\"}" });
    try mock.reply(.{ .body = "{\"id\":\"file_1\",\"status\":\"completed\"}" });
    try mock.reply(.{ .body = "{\"id\":\"file_1\"}" });
    var client = try testClient(&mock);
    defer client.deinit();
    const f = (VectorStores{ .client = &client }).files();

    const done = try f.poll("vs_1", "file_1", .{ .interval_ms = 0 }, .{});
    defer done.deinit();
    try testing.expectEqualStrings("completed", done.value.status);
    try testing.expectError(error.InvalidResponse, f.poll("vs_1", "file_1", .{ .interval_ms = 0 }, .{}));
    try testing.expectEqual(@as(usize, 3), mock.requests.items.len);
}
