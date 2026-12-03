//! Generated from openai-node `src/resources/admin/organization/roles.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const Roles = struct {
    client: *Client,

    /// Creates a custom role for the organization.
    pub fn create(self: Roles, params: Root.RoleCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Role) {
        const path = try self.client.gpa.dupe(u8, "/organization/roles");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.Role, path, params, o);
    }

    /// Retrieves an organization role.
    pub fn retrieve(self: Roles, role_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Role) {
        const path = try common.buildPath(self.client.gpa, "/organization/roles/{}", .{ role_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.Role, .GET, path, null, o);
    }

    /// Updates an existing organization role.
    pub fn update(self: Roles, role_id: []const u8, params: Root.RoleUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Role) {
        const path = try common.buildPath(self.client.gpa, "/organization/roles/{}", .{ role_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.Role, path, params, o);
    }

    pub fn list(self: Roles, params: Root.RoleListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.Role)) {
        const path = try self.client.gpa.dupe(u8, "/organization/roles");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.Role), .GET, full, null, o);
    }

    /// Deletes a custom role from the organization.
    pub fn delete(self: Roles, role_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.RoleDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/roles/{}", .{ role_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.RoleDeleteResponse, .DELETE, path, null, o);
    }
};

pub const RolesPage = common.List(Root.Role);

/// Details about a role that can be assigned through the public Roles API.
pub const Role = struct {
    /// Identifier for the role.
    id: []const u8,
    /// Optional description of the role.
    description: ?[]const u8 = null,
    /// Unique name for the role.
    name: []const u8,
    /// Always `role`.
    object: []const u8 = "role",
    /// Permissions granted by the role.
    permissions: []const []const u8,
    /// Whether the role is predefined and managed by OpenAI.
    predefined_role: bool,
    /// Resource type the role is bound to (for example `api.organization` or
    /// `api.project`).
    resource_type: []const u8,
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
    description: ?[]const u8 = null,
};

pub const RoleUpdateParams = struct {
    /// New description for the role.
    description: ?[]const u8 = null,
    /// Updated set of permissions for the role.
    permissions: ?[]const []const u8 = null,
    /// New name for the role.
    role_name: ?[]const u8 = null,
};

pub const RoleListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Sort order for the returned roles.
    order: ?[]const u8 = null,
};
