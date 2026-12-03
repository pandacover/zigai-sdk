//! Generated from openai-node `src/resources/safety/alerts.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../Client.zig");
const common = @import("../resource_util.zig");
const Root = @This();

pub const Alerts = struct {
    client: *Client,

    /// Get a safety alert belonging to the authenticated API project.
    pub fn retrieve(self: Alerts, id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.SafetyAlert) {
        const path = try common.buildPath(self.client.gpa, "/safety/alerts/{}", .{ id });
        defer self.client.gpa.free(path);
        return self.client.request(Root.SafetyAlert, .GET, path, null, opts);
    }
};

pub const SafetyAlert = struct {
    id: []const u8,
    created_at: i64,
    error_type: []const u8,
    model: []const u8,
    object: []const u8 = "safety.alert",
    /// A customer-safe description derived from error_type, or null for zero data
    /// retention requests.
    reason: ?[]const u8 = null,
    request_id: []const u8,
    /// Whether block registration succeeded for this request. This does not confirm
    /// that response execution stopped.
    request_paused: bool,
    response_id: []const u8,
    /// A generated explanation, temporarily available for eligible zero data retention
    /// alerts. Omitted when unavailable.
    detailed_explanation: ?[]const u8 = null,
};
