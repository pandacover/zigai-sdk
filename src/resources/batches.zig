//! Batch API (`client.batches()`): run large groups of requests
//! asynchronously from an uploaded JSONL file.

const std = @import("std");
const Client = @import("../Client.zig");
const paging = @import("paging.zig");

pub const Metadata = paging.Metadata;

pub const BatchError = struct {
    code: ?[]const u8 = null,
    line: ?u64 = null,
    message: ?[]const u8 = null,
    param: ?[]const u8 = null,
};

pub const BatchErrors = struct {
    object: ?[]const u8 = null,
    data: ?[]const BatchError = null,
};

pub const BatchRequestCounts = struct {
    completed: u64 = 0,
    failed: u64 = 0,
    total: u64 = 0,
};

pub const InputTokensDetails = struct { cached_tokens: u64 = 0 };
pub const OutputTokensDetails = struct { reasoning_tokens: u64 = 0 };

pub const BatchUsage = struct {
    input_tokens: u64 = 0,
    input_tokens_details: ?InputTokensDetails = null,
    output_tokens: u64 = 0,
    output_tokens_details: ?OutputTokensDetails = null,
    total_tokens: u64 = 0,
};

pub const Batch = struct {
    id: []const u8,
    object: []const u8 = "batch",
    endpoint: []const u8,
    input_file_id: []const u8,
    completion_window: []const u8,
    /// "validating", "failed", "in_progress", "finalizing", "completed",
    /// "expired", "cancelling" or "cancelled". A string so new values parse.
    status: []const u8,
    created_at: i64 = 0,
    cancelled_at: ?i64 = null,
    cancelling_at: ?i64 = null,
    completed_at: ?i64 = null,
    expired_at: ?i64 = null,
    expires_at: ?i64 = null,
    failed_at: ?i64 = null,
    finalizing_at: ?i64 = null,
    in_progress_at: ?i64 = null,
    error_file_id: ?[]const u8 = null,
    output_file_id: ?[]const u8 = null,
    errors: ?BatchErrors = null,
    metadata: ?Metadata = null,
    model: ?[]const u8 = null,
    request_counts: ?BatchRequestCounts = null,
    usage: ?BatchUsage = null,
};

/// When the output and error files expire.
pub const OutputExpiresAfter = struct {
    anchor: []const u8 = "created_at",
    seconds: u64,
};

pub const CreateParams = struct {
    /// The endpoint every request in the file targets, e.g.
    /// "/v1/chat/completions", "/v1/responses" or "/v1/embeddings".
    endpoint: []const u8,
    /// Id of an uploaded `.jsonl` file with purpose `batch`.
    input_file_id: []const u8,
    /// Only "24h" is supported today.
    completion_window: []const u8 = "24h",
    metadata: ?Metadata = null,
    output_expires_after: ?OutputExpiresAfter = null,
};

pub const ListParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
};

pub const BatchesPage = paging.CursorPage(Batch);

pub const Batches = struct {
    client: *Client,

    /// Creates and starts a batch from an uploaded file of requests.
    pub fn create(self: Batches, params: CreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Batch) {
        return self.client.post(Batch, "/batches", params, opts);
    }

    pub fn retrieve(self: Batches, batch_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Batch) {
        const path = try paging.idPath(self.client.gpa, "/batches/{s}", .{batch_id});
        defer self.client.gpa.free(path);
        return self.client.request(Batch, .GET, path, null, opts);
    }

    /// Lists your organization's batches, one page at a time.
    pub fn list(self: Batches, params: ListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(BatchesPage) {
        return paging.getList(self.client, Batch, "/batches", params, opts);
    }

    /// Cancels an in-progress batch. It moves to `cancelling` and then
    /// `cancelled`, keeping any partial results.
    pub fn cancel(self: Batches, batch_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Batch) {
        const path = try paging.idPath(self.client.gpa, "/batches/{s}/cancel", .{batch_id});
        defer self.client.gpa.free(path);
        return self.client.request(Batch, .POST, path, null, opts);
    }
};

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

const batch_json =
    \\{"id":"batch_1","object":"batch","endpoint":"/v1/chat/completions","input_file_id":"file-1",
    \\"completion_window":"24h","status":"in_progress","created_at":10,"output_file_id":null,
    \\"errors":{"object":"list","data":[{"code":"invalid","line":3,"message":"bad","param":null}]},
    \\"metadata":{"job":"nightly"},"request_counts":{"completed":1,"failed":0,"total":2},
    \\"usage":{"input_tokens":5,"input_tokens_details":{"cached_tokens":1},"output_tokens":2,"output_tokens_details":{"reasoning_tokens":0},"total_tokens":7}}
;

test "batches create, retrieve, cancel" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = batch_json });
    try mock.reply(.{ .body = batch_json });
    try mock.reply(.{ .body =
        \\{"id":"batch_1","endpoint":"/v1/chat/completions","input_file_id":"file-1","completion_window":"24h","status":"cancelling"}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const md = try paging.parseMetadataLeaky(arena.allocator(), "{\"job\":\"nightly\"}");

    const created = try client.batches().create(.{
        .endpoint = "/v1/chat/completions",
        .input_file_id = "file-1",
        .metadata = md,
        .output_expires_after = .{ .seconds = 3600 },
    }, .{});
    defer created.deinit();
    try testing.expectEqualStrings("in_progress", created.value.status);
    try testing.expectEqualStrings("nightly", created.value.metadata.?.map.get("job").?);
    try testing.expectEqual(@as(?u64, 3), created.value.errors.?.data.?[0].line);
    try testing.expectEqual(@as(u64, 7), created.value.usage.?.total_tokens);
    try testing.expectEqualStrings(
        \\{"endpoint":"/v1/chat/completions","input_file_id":"file-1","completion_window":"24h","metadata":{"job":"nightly"},"output_expires_after":{"anchor":"created_at","seconds":3600}}
    , mock.requests.items[0].body.?);

    const got = try client.batches().retrieve("batch_1", .{});
    defer got.deinit();
    try testing.expectEqualStrings("https://api.openai.com/v1/batches/batch_1", mock.requests.items[1].url);

    const cancelled = try client.batches().cancel("batch_1", .{});
    defer cancelled.deinit();
    try testing.expectEqualStrings("cancelling", cancelled.value.status);
    try testing.expectEqual(std.http.Method.POST, mock.requests.items[2].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/batches/batch_1/cancel", mock.requests.items[2].url);
    try testing.expectEqual(@as(?[]const u8, null), mock.requests.items[2].body);
}

test "batches list" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ batch_json ++ "],\"has_more\":true,\"first_id\":\"batch_1\",\"last_id\":\"batch_1\"}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const page = try client.batches().list(.{ .after = "batch_0", .limit = 1 }, .{});
    defer page.deinit();
    try testing.expect(page.value.has_more);
    try testing.expectEqualStrings("batch_1", page.value.last_id.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/batches?after=batch_0&limit=1", mock.requests.items[0].url);
}

test "batches reject a bad id before sending" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    try testing.expectError(error.InvalidPathSegment, client.batches().retrieve("..", .{}));
    try testing.expectError(error.InvalidPathSegment, client.evals().runs().retrieve("eval_1", "", .{}));
    try testing.expectEqual(@as(usize, 0), mock.requests.items.len);
}
