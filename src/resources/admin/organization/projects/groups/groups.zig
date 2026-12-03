//! Generated from openai-node `src/resources/admin/organization/projects/groups/groups.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../../Client.zig");
const common = @import("../../../../resource_util.zig");
const Root = @This();
const M_admin_organization_projects_groups_roles = @import("roles.zig");

pub const Groups = struct {
    client: *Client,

    pub fn roles(self: Groups) M_admin_organization_projects_groups_roles.Roles {
        return .{ .client = self.client };
    }

    /// Grants a group access to a project.
    pub fn create(self: Groups, project_id: []const u8, params: Root.GroupCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectGroup) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/groups", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectGroup, path, params, o);
    }

    /// Retrieves a project's group.
    pub fn retrieve(self: Groups, project_id: []const u8, group_id: []const u8, params: Root.GroupRetrieveParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectGroup) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/groups/{}", .{ project_id, group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.ProjectGroup, .GET, full, null, o);
    }

    pub fn list(self: Groups, project_id: []const u8, params: Root.GroupListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.ProjectGroup)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/groups", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.ProjectGroup), .GET, full, null, o);
    }

    /// Revokes a group's access to a project.
    pub fn delete(self: Groups, project_id: []const u8, group_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.GroupDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/groups/{}", .{ project_id, group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.GroupDeleteResponse, .DELETE, path, null, o);
    }
};

pub const ProjectGroupsPage = common.List(Root.ProjectGroup);

/// Details about a group's membership in a project.
pub const ProjectGroup = struct {
    /// Unix timestamp (in seconds) when the group was granted project access.
    created_at: i64,
    /// Identifier of the group that has access to the project.
    group_id: []const u8,
    /// Display name of the group.
    group_name: []const u8,
    /// The type of the group.
    group_type: []const u8,
    /// Always `project.group`.
    object: []const u8 = "project.group",
    /// Identifier of the project.
    project_id: []const u8,
};

/// Confirmation payload returned after removing a group from a project.
pub const GroupDeleteResponse = struct {
    /// Whether the group membership in the project was removed.
    deleted: bool,
    /// Always `project.group.deleted`.
    object: []const u8 = "project.group.deleted",
};

pub const GroupCreateParams = struct {
    /// Identifier of the group to add to the project.
    group_id: []const u8,
    /// Identifier of the project role to grant to the group.
    role: []const u8,
};

pub const GroupRetrieveParams = struct {
    /// Query param: The type of group to retrieve.
    group_type: ?[]const u8 = null,
};

pub const GroupListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Sort order for the returned groups.
    order: ?[]const u8 = null,
};

pub const GroupDeleteParams = struct {
};
