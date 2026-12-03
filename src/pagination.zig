//! Paginated list responses, ported from openai-node `core/pagination.ts`.
//!
//! `CursorPage(T)` is one page of a cursor-paginated list endpoint.
//! `Iterator(T)` walks every item across pages, fetching the next page with
//! `after=<cursor>` when the current one runs out.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("Client.zig");
const query = @import("query.zig");

pub const Order = enum { asc, desc };

/// The common cursor params. Endpoint param structs can declare these fields
/// inline next to their own filters.
pub const CursorParams = struct {
    after: ?[]const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
};

/// A list response without a cursor, like `GET /models`.
pub fn Page(comptime T: type) type {
    return struct {
        object: []const u8 = "list",
        data: []const T,
    };
}

/// One page of a cursor-paginated list.
pub fn CursorPage(comptime T: type) type {
    return struct {
        object: []const u8 = "list",
        data: []const T,
        has_more: bool = false,
        first_id: ?[]const u8 = null,
        last_id: ?[]const u8 = null,

        /// The `after` value for the next page, or null on the last page.
        /// Uses the last item's `id` when `T` has one (openai-node's
        /// `CursorPage`), else `last_id` (`ConversationCursorPage`).
        pub fn nextCursor(self: @This()) ?[]const u8 {
            // Like openai-node's hasNextPage: an empty page ends the list.
            if (!self.has_more or self.data.len == 0) return null;
            if (comptime @hasField(T, "id")) {
                if (self.data.len > 0) return self.data[self.data.len - 1].id;
            }
            return self.last_id;
        }
    };
}

/// Iterates every item of a cursor-paginated list. Create with
/// `Client.list`. Items returned by `next` stay valid until the following
/// page is fetched; copy anything you need to keep. Call `deinit`.
pub fn Iterator(comptime T: type, comptime Params: type) type {
    if (!@hasField(Params, "after")) @compileError("pagination.Iterator: params type needs an `after` field");
    return struct {
        const Self = @This();

        client: *Client,
        path: []const u8,
        params: Params,
        opts: Client.RequestOptions,
        page: ?std.json.Parsed(CursorPage(T)) = null,
        index: usize = 0,
        /// Owned copy of the cursor for the next request.
        cursor: ?[]u8 = null,
        done: bool = false,

        pub fn deinit(self: *Self) void {
            if (self.page) |p| p.deinit();
            if (self.cursor) |c| self.client.gpa.free(c);
            self.* = undefined;
        }

        /// Returns the next item, fetching a new page when needed, or null
        /// when the list is exhausted.
        pub fn next(self: *Self) Client.Error!?T {
            while (true) {
                if (self.page) |p| {
                    if (self.index < p.value.data.len) {
                        defer self.index += 1;
                        return p.value.data[self.index];
                    }
                }
                if (!try self.nextPage()) return null;
            }
        }

        /// Fetches the next page into `self.page`. Returns false at the end.
        pub fn nextPage(self: *Self) Client.Error!bool {
            if (self.done) return false;
            const gpa = self.client.gpa;

            // Remember the cursor before freeing the page it points into.
            if (self.page) |p| {
                const c = p.value.nextCursor() orelse {
                    self.done = true;
                    return false;
                };
                const owned = try gpa.dupe(u8, c);
                if (self.cursor) |old| gpa.free(old);
                self.cursor = owned;
                p.deinit();
                self.page = null;
                self.index = 0;
            }

            var params = self.params;
            if (comptime @hasField(Params, "after")) {
                if (self.cursor) |c| params.after = c;
            }
            self.page = try self.client.getList(T, self.path, params, self.opts);
            self.index = 0;
            return true;
        }
    };
}

const testing = std.testing;
const MockTransport = @import("transport.zig").MockTransport;

const Item = struct { id: []const u8, n: u32 = 0 };

test "CursorPage.nextCursor" {
    const P = CursorPage(Item);
    try testing.expectEqual(@as(?[]const u8, null), (P{ .data = &.{.{ .id = "a" }} }).nextCursor());
    try testing.expectEqualStrings("b", (P{ .data = &.{ .{ .id = "a" }, .{ .id = "b" } }, .has_more = true }).nextCursor().?);
    const Q = CursorPage(struct { n: u32 });
    try testing.expectEqualStrings("z", (Q{ .data = &.{.{ .n = 1 }}, .has_more = true, .last_id = "z" }).nextCursor().?);
    try testing.expectEqual(@as(?[]const u8, null), (P{ .data = &.{}, .has_more = true, .last_id = "z" }).nextCursor());
}

test "Client.list iterates across pages using after" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"list","data":[{"id":"a","n":1},{"id":"b","n":2}],"has_more":true,"first_id":"a","last_id":"b"}
    });
    try mock.reply(.{ .body =
        \\{"object":"list","data":[{"id":"c","n":3}],"has_more":false}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    var it = client.list(Item, "/things", CursorParams{ .limit = 2, .order = .asc }, .{});
    defer it.deinit();
    var sum: u32 = 0;
    var count: usize = 0;
    while (try it.next()) |item| {
        sum += item.n;
        count += 1;
    }
    try testing.expectEqual(@as(usize, 3), count);
    try testing.expectEqual(@as(u32, 6), sum);
    try testing.expectEqual(@as(?Item, null), try it.next());

    try testing.expectEqual(@as(usize, 2), mock.requests.items.len);
    try testing.expectEqualStrings("https://api.openai.com/v1/things?limit=2&order=asc", mock.requests.items[0].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/things?after=b&limit=2&order=asc", mock.requests.items[1].url);
}

test "Client.getList returns one page" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"list","data":[],"has_more":false}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const page = try client.getList(Item, "/things", .{}, .{});
    defer page.deinit();
    try testing.expectEqual(@as(usize, 0), page.value.data.len);
    try testing.expectEqualStrings("https://api.openai.com/v1/things", mock.requests.items[0].url);
}

fn iterAllocFailures(gpa: Allocator) !void {
    var mock: MockTransport = .init(gpa);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"data":[{"id":"a"}],"has_more":true}
    });
    try mock.reply(.{ .body =
        \\{"data":[{"id":"b"}],"has_more":false}
    });
    var client = try Client.init(gpa, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    var it = client.list(Item, "/things", CursorParams{}, .{});
    defer it.deinit();
    while (try it.next()) |_| {}
}

test "Iterator does not leak on allocation failure" {
    try testing.checkAllAllocationFailures(testing.allocator, iterAllocFailures, .{});
}
