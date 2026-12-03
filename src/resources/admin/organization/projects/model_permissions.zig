//! Generated from openai-node `src/resources/admin/organization/projects/model-permissions.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const ModelPermissions = struct {
    client: *Client,

    /// Returns model permissions for a project.
    pub fn retrieve(self: ModelPermissions, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectModelPermissions) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/model_permissions", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectModelPermissions, .GET, path, null, o);
    }

    /// Updates model permissions for a project.
    pub fn update(self: ModelPermissions, project_id: []const u8, params: Root.ModelPermissionUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectModelPermissions) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/model_permissions", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectModelPermissions, path, params, o);
    }

    /// Deletes model permissions for a project.
    pub fn delete(self: ModelPermissions, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectModelPermissionsDeleted) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/model_permissions", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectModelPermissionsDeleted, .DELETE, path, null, o);
    }
};

/// Represents the model allowlist or denylist policy for a project.
pub const ProjectModelPermissions = struct {
    /// Whether the project uses an allowlist or a denylist.
    mode: []const u8,
    /// The model IDs included in the model permissions policy.
    model_ids: []const []const u8,
    /// The object type, which is always `project.model_permissions`.
    object: []const u8 = "project.model_permissions",
};

/// Confirmation payload returned after deleting project model permissions.
pub const ProjectModelPermissionsDeleted = struct {
    /// Whether the project model permissions were deleted.
    deleted: bool,
    /// The object type, which is always `project.model_permissions.deleted`.
    object: []const u8 = "project.model_permissions.deleted",
};

pub const ModelPermissionUpdateParams = struct {
    /// The model permissions mode to apply.
    mode: []const u8,
    /// The model IDs included in this permissions policy.
    model_ids: []const []const u8,
};
