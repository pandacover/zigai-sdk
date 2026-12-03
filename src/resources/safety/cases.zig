//! Generated from openai-node `src/resources/safety/cases.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../Client.zig");
const common = @import("../resource_util.zig");
const Root = @This();

pub const Cases = struct {
    client: *Client,

    /// Get a safety case by ID.
    pub fn retrieve(self: Cases, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.SafetyCase) {
        const path = try common.buildPath(self.client.gpa, "/safety/cases/{}", .{ id });
        defer self.client.gpa.free(path);
        return self.client.request(Root.SafetyCase, .GET, path, null, opts);
    }
};

pub const SafetyCase = struct {
    id: []const u8,
    created_at: i64,
    entity_identifier: []const u8,
    notice: Root.SafetyCase.Notice,
    object: []const u8 = "safety.case",
    reason: ?[]const u8 = null,

    pub const Notice = struct {
        @"type": []const u8,
    };
};
