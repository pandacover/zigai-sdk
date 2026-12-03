//! Generated from openai-node `src/resources/admin/organization/projects/roles.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();
const M_admin_organization_roles = @import("../roles.zig");

pub const Roles = struct {
    client: *Client,

    /// Creates a custom role for a project.
    pub fn create(self: Roles, project_id: []const u8, params: Root.RoleCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(M_admin_organization_roles.Role) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/roles", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(M_admin_organization_roles.Role, path, params, o);
    }

    /// Retrieves a project role.
    pub fn retrieve(self: Roles, project_id: []const u8, role_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(M_admin_organization_roles.Role) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/roles/{}", .{ project_id, role_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(M_admin_organization_roles.Role, .GET, path, null, o);
    }

    /// Updates an existing project role.
    pub fn update(self: Roles, project_id: []const u8, role_id: []const u8, params: Root.RoleUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(M_admin_organization_roles.Role) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/roles/{}", .{ project_id, role_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(M_admin_organization_roles.Role, path, params, o);
    }

    pub fn list(self: Roles, project_id: []const u8, params: Root.RoleListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(M_admin_organization_roles.Role)) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/roles", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(M_admin_organization_roles.Role), .GET, full, null, o);
    }

    /// Deletes a custom role from a project.
    pub fn delete(self: Roles, project_id: []const u8, role_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.RoleDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/roles/{}", .{ project_id, role_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.RoleDeleteResponse, .DELETE, path, null, o);
    }
};

/// Confirmation payload returned after deleting a role.
pub const RoleDeleteResponse = struct {
    /// Identifier of the deleted role.
    id: []const u8,
    /// Whether the role was deleted.
    deleted: bool,
    /// Always `role.deleted`.
    object: []const u8 = "role.deleted",
};

pub const RoleCreateParams = struct {
    /// Permissions to grant to the role.
    permissions: []const []const u8,
    /// Unique name for the role.
    role_name: []const u8,
    /// Optional description of the role.
    description: ?common.Nullable([]const u8) = null,
};

pub const RoleRetrieveParams = struct {
};

pub const RoleUpdateParams = struct {
    /// Body param: New description for the role.
    description: ?common.Nullable([]const u8) = null,
    /// Body param: Updated set of permissions for the role.
    permissions: ?common.Nullable([]const []const u8) = null,
    /// Body param: New name for the role.
    role_name: ?common.Nullable([]const u8) = null,
};

pub const RoleListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Sort order for the returned roles.
    order: ?[]const u8 = null,
};

pub const RoleDeleteParams = struct {
};
