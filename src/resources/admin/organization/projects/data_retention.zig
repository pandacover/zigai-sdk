//! Generated from openai-node `src/resources/admin/organization/projects/data-retention.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const DataRetention = struct {
    client: *Client,

    /// Retrieves project data retention controls.
    pub fn retrieve(self: DataRetention, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectDataRetention) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/data_retention", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectDataRetention, .GET, path, null, o);
    }

    /// Updates project data retention controls.
    pub fn update(self: DataRetention, project_id: []const u8, params: Root.DataRetentionUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectDataRetention) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/data_retention", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectDataRetention, path, params, o);
    }
};

/// Represents a project's data retention control setting.
pub const ProjectDataRetention = struct {
    /// The object type, which is always `project.data_retention`.
    object: []const u8 = "project.data_retention",
    /// The configured project data retention type.
    @"type": []const u8,
};

pub const DataRetentionUpdateParams = struct {
    /// The desired project data retention type.
    retention_type: []const u8,
};
