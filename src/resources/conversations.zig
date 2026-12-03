//! Conversations API, ported from openai-node `client.conversations`.
//!
//! A conversation stores items (messages, tool calls...) that the
//! Responses API can read from and append to.
//!
//! ```zig
//! const conversations = zigai.conversations.Conversations{ .client = &client };
//! const conv = try conversations.create(.{ .items = &.{
//!     .{ .message = .{ .role = "user", .content = "Hi" } },
//! } }, .{});
//! defer conv.deinit();
//! ```

const std = @import("std");
const Client = @import("../Client.zig");
const common = @import("common.zig");
const responses = @import("responses.zig");

const Error = common.Error;
const RequestOptions = common.RequestOptions;
const Parsed = std.json.Parsed;

pub const CursorPage = common.CursorPage;
pub const Order = common.Order;
pub const InputItem = responses.InputItem;

pub const Conversation = struct {
    id: []const u8,
    object: []const u8 = "conversation",
    created_at: i64 = 0,
    metadata: ?std.json.Value = null,
};

pub const CreateParams = struct {
    /// Up to 20 initial items.
    items: ?[]const InputItem = null,
    metadata: ?std.json.Value = null,
    safety_identifier: ?[]const u8 = null,
};

pub const Deleted = struct {
    id: []const u8,
    object: []const u8 = "conversation.deleted",
    deleted: bool = false,
};

/// One content part of a message item.
pub const ContentPart = struct {
    /// "input_text", "output_text", "refusal", "input_image", "input_file"...
    type: []const u8,
    text: ?[]const u8 = null,
    refusal: ?[]const u8 = null,
    annotations: ?std.json.Value = null,
    image_url: ?[]const u8 = null,
    file_id: ?[]const u8 = null,
    detail: ?[]const u8 = null,
};

/// An item stored in a conversation. Fields not used by an item type are
/// null.
pub const Item = struct {
    /// "message", "function_call", "function_call_output", "reasoning"...
    type: []const u8,
    id: ?[]const u8 = null,
    status: ?[]const u8 = null,
    role: ?[]const u8 = null,
    content: ?[]const ContentPart = null,
    name: ?[]const u8 = null,
    arguments: ?[]const u8 = null,
    call_id: ?[]const u8 = null,
    /// Tool output: a string or a list of content parts.
    output: ?std.json.Value = null,
    summary: ?std.json.Value = null,
};

pub const ItemList = CursorPage(Item);

pub const ItemListParams = struct {
    after: ?[]const u8 = null,
    /// Extra output to include, e.g. "message.output_text.logprobs".
    include: ?[]const []const u8 = null,
    limit: ?u32 = null,
    order: ?Order = null,
};

pub const Conversations = struct {
    client: *Client,

    fn api(self: Conversations) common.Api {
        return .{ .client = self.client };
    }

    pub fn items(self: Conversations) Items {
        return .{ .client = self.client };
    }

    pub fn create(self: Conversations, params: CreateParams, opts: RequestOptions) Error!Parsed(Conversation) {
        return self.api().post(Conversation, "/conversations", params, opts);
    }

    pub fn retrieve(self: Conversations, id: []const u8, opts: RequestOptions) Error!Parsed(Conversation) {
        const p = try common.path(self.client.gpa, "/conversations/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().get(Conversation, p, null, opts);
    }

    /// Replaces the conversation's metadata.
    pub fn update(self: Conversations, id: []const u8, metadata: std.json.Value, opts: RequestOptions) Error!Parsed(Conversation) {
        const p = try common.path(self.client.gpa, "/conversations/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().post(Conversation, p, .{ .metadata = metadata }, opts);
    }

    /// Deletes a conversation. Its items are not deleted.
    pub fn delete(self: Conversations, id: []const u8, opts: RequestOptions) Error!Parsed(Deleted) {
        const p = try common.path(self.client.gpa, "/conversations/{s}", .{id});
        defer self.client.gpa.free(p);
        return self.api().delete(Deleted, p, opts);
    }
};

pub const Items = struct {
    client: *Client,

    fn api(self: Items) common.Api {
        return .{ .client = self.client };
    }

    /// Adds up to 20 items to a conversation.
    pub fn create(
        self: Items,
        conversation_id: []const u8,
        params: struct { items: []const InputItem, include: ?[]const []const u8 = null },
        opts: RequestOptions,
    ) Error!Parsed(ItemList) {
        const base = try common.path(self.client.gpa, "/conversations/{s}/items", .{conversation_id});
        defer self.client.gpa.free(base);
        const p = try common.withQuery(self.client.gpa, base, .{ .include = params.include });
        defer self.client.gpa.free(p);
        return self.api().post(ItemList, p, .{ .items = params.items }, opts);
    }

    pub fn retrieve(
        self: Items,
        conversation_id: []const u8,
        item_id: []const u8,
        params: struct { include: ?[]const []const u8 = null },
        opts: RequestOptions,
    ) Error!Parsed(Item) {
        const p = try common.path(self.client.gpa, "/conversations/{s}/items/{s}", .{ conversation_id, item_id });
        defer self.client.gpa.free(p);
        return self.api().get(Item, p, params, opts);
    }

    pub fn list(self: Items, conversation_id: []const u8, params: ItemListParams, opts: RequestOptions) Error!Parsed(ItemList) {
        const p = try common.path(self.client.gpa, "/conversations/{s}/items", .{conversation_id});
        defer self.client.gpa.free(p);
        return self.api().get(ItemList, p, params, opts);
    }

    /// Deletes an item and returns the updated conversation.
    pub fn delete(self: Items, conversation_id: []const u8, item_id: []const u8, opts: RequestOptions) Error!Parsed(Conversation) {
        const p = try common.path(self.client.gpa, "/conversations/{s}/items/{s}", .{ conversation_id, item_id });
        defer self.client.gpa.free(p);
        return self.api().delete(Conversation, p, opts);
    }
};

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "conversations create, retrieve, update, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const conv = "{\"id\":\"conv_1\",\"object\":\"conversation\",\"created_at\":1,\"metadata\":{\"topic\":\"demo\"}}";
    try mock.reply(.{ .body = conv });
    try mock.reply(.{ .body = conv });
    try mock.reply(.{ .body = conv });
    try mock.reply(.{ .body = "{\"id\":\"conv_1\",\"object\":\"conversation.deleted\",\"deleted\":true}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const conversations: Conversations = .{ .client = &client };

    const created = try conversations.create(.{ .items = &.{.{ .message = .{ .role = "user", .content = "Hi" } }} }, .{});
    defer created.deinit();
    try testing.expectEqualStrings("demo", created.value.metadata.?.object.get("topic").?.string);
    try testing.expectEqualStrings(
        \\{"items":[{"type":"message","role":"user","content":"Hi"}]}
    , mock.requests.items[0].body.?);

    (try conversations.retrieve("conv_1", .{})).deinit();

    var meta: std.json.ObjectMap = .empty;
    defer meta.deinit(testing.allocator);
    try meta.put(testing.allocator, "topic", .{ .string = "demo" });
    (try conversations.update("conv_1", .{ .object = meta }, .{})).deinit();
    const del = try conversations.delete("conv_1", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/conversations/conv_1", r[1].url);
    try testing.expectEqualStrings("{\"metadata\":{\"topic\":\"demo\"}}", r[2].body.?);
    try testing.expectEqual(std.http.Method.DELETE, r[3].method);
}

test "conversation items" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    const list =
        \\{"object":"list","data":[
        \\ {"type":"message","id":"msg_1","status":"completed","role":"user","content":[{"type":"input_text","text":"Hi"}]},
        \\ {"type":"function_call_output","id":"fco_1","call_id":"call_1","output":"42"}
        \\],"first_id":"msg_1","last_id":"fco_1","has_more":false}
    ;
    try mock.reply(.{ .body = list });
    try mock.reply(.{ .body = list });
    try mock.reply(.{ .body = "{\"type\":\"message\",\"id\":\"msg_1\",\"role\":\"user\",\"content\":[]}" });
    try mock.reply(.{ .body = "{\"id\":\"conv_1\",\"object\":\"conversation\",\"created_at\":1}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    const items = (Conversations{ .client = &client }).items();

    const added = try items.create("conv_1", .{
        .items = &.{.{ .message = .{ .role = "user", .content = "Hi" } }},
        .include = &.{"message.output_text.logprobs"},
    }, .{});
    defer added.deinit();
    try testing.expectEqualStrings("Hi", added.value.data[0].content.?[0].text.?);
    try testing.expectEqualStrings("42", added.value.data[1].output.?.string);

    (try items.list("conv_1", .{ .limit = 2, .order = .asc }, .{})).deinit();
    (try items.retrieve("conv_1", "msg_1", .{}, .{})).deinit();
    (try items.delete("conv_1", "msg_1", .{})).deinit();

    const r = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/conversations/conv_1/items?include%5B%5D=message.output_text.logprobs", r[0].url);
    try testing.expectEqualStrings(
        \\{"items":[{"type":"message","role":"user","content":"Hi"}]}
    , r[0].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/conversations/conv_1/items?limit=2&order=asc", r[1].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/conversations/conv_1/items/msg_1", r[2].url);
    try testing.expectEqual(std.http.Method.DELETE, r[3].method);
}
