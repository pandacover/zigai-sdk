//! Models API (`client.models()`).

const std = @import("std");
const Client = @import("../Client.zig");

pub const Model = struct {
    id: []const u8,
    object: []const u8 = "model",
    created: i64 = 0,
    owned_by: []const u8 = "",
};

pub const ModelList = struct {
    object: []const u8 = "list",
    data: []const Model,
};

pub const ModelDeleted = struct {
    id: []const u8,
    object: []const u8 = "model",
    deleted: bool,
};

pub const Models = struct {
    client: *Client,

    /// Lists the models available to the API key.
    pub fn list(self: Models, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ModelList) {
        return self.client.request(ModelList, .GET, "/models", null, opts);
    }

    /// Retrieves one model by id.
    pub fn retrieve(self: Models, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Model) {
        const path = try modelPath(self.client.gpa, id);
        defer self.client.gpa.free(path);
        return self.client.request(Model, .GET, path, null, opts);
    }

    /// Deletes a fine-tuned model you own.
    pub fn delete(self: Models, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(ModelDeleted) {
        const path = try modelPath(self.client.gpa, id);
        defer self.client.gpa.free(path);
        return self.client.request(ModelDeleted, .DELETE, path, null, opts);
    }
};

fn modelPath(gpa: std.mem.Allocator, id: []const u8) ![]u8 {
    const seg = try Client.pathSegment(gpa, id);
    defer gpa.free(seg);
    return std.fmt.allocPrint(gpa, "/models/{s}", .{seg});
}

const testing = std.testing;
const MockTransport = @import("../transport.zig").MockTransport;

test "models list, retrieve, delete" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"list","data":[{"id":"gpt-4o","object":"model","created":1,"owned_by":"system"},{"id":"o3","object":"model","created":2,"owned_by":"system"}]}
    });
    try mock.reply(.{ .body =
        \\{"id":"gpt-4o","object":"model","created":1,"owned_by":"system"}
    });
    try mock.reply(.{ .body =
        \\{"id":"ft:gpt-4o:acme::abc","object":"model","deleted":true}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();

    const list = try client.models().list(.{});
    defer list.deinit();
    try testing.expectEqual(@as(usize, 2), list.value.data.len);
    try testing.expectEqualStrings("o3", list.value.data[1].id);

    const model = try client.models().retrieve("gpt-4o", .{});
    defer model.deinit();
    try testing.expectEqualStrings("system", model.value.owned_by);

    const del = try client.models().delete("ft:gpt-4o:acme::abc", .{});
    defer del.deinit();
    try testing.expect(del.value.deleted);

    try testing.expectEqual(std.http.Method.GET, mock.requests.items[0].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/models/gpt-4o", mock.requests.items[1].url);
    try testing.expectEqual(std.http.Method.DELETE, mock.requests.items[2].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/models/ft:gpt-4o:acme::abc", mock.requests.items[2].url);
}

test "models retrieve maps 404" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .status = 404, .body =
        \\{"error":{"message":"The model 'nope' does not exist","type":"invalid_request_error","param":"model","code":"model_not_found"}}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "k", .transport = mock.transport() });
    defer client.deinit();
    var info: @import("../errors.zig").ErrorInfo = .{};
    defer info.deinit();
    try testing.expectError(error.NotFound, client.models().retrieve("nope", .{ .error_info = &info }));
    try testing.expectEqualStrings("model_not_found", info.code.?);
    try testing.expectEqualStrings("model", info.param.?);
}
