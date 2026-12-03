//! Generated from openai-node `src/resources/admin/organization/projects/groups/roles.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../../Client.zig");
const common = @import("../../../../resource_util.zig");
const Root = @This();
const M_admin_organization_roles = @import("../../roles.zig");

pub const Roles = struct {
    client: *Client,

    /// Assigns a project role to a group within a project.
    pub fn create(self: Roles, project_id: []const u8, group_id: []const u8, params: Root.RoleCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.RoleCreateResponse) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/groups/{}/roles", .{ project_id, group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.RoleCreateResponse, path, params, o);
    }

    /// Retrieves a project role assigned to a group.
    pub fn retrieve(self: Roles, project_id: []const u8, group_id: []const u8, role_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.RoleRetrieveResponse) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/groups/{}/roles/{}", .{ project_id, group_id, role_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.RoleRetrieveResponse, .GET, path, null, o);
    }

    /// Lists the project roles assigned to a group within a project.
    pub fn list(self: Roles, project_id: []const u8, group_id: []const u8, params: Root.RoleListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.RoleListResponse)) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/groups/{}/roles", .{ project_id, group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.RoleListResponse), .GET, full, null, o);
    }

    /// Unassigns a project role from a group within a project.
    pub fn delete(self: Roles, project_id: []const u8, group_id: []const u8, role_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.RoleDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/projects/{}/groups/{}/roles/{}", .{ project_id, group_id, role_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.RoleDeleteResponse, .DELETE, path, null, o);
    }
};

pub const RoleListResponsesPage = common.List(Root.RoleListResponse);

/// Role assignment linking a group to a role.
pub const RoleCreateResponse = struct {
    /// Summary information about a group returned in role assignment responses.
    group: Root.RoleCreateResponse.Group,
    /// Always `group.role`.
    object: []const u8 = "group.role",
    /// Details about a role that can be assigned through the public Roles API.
    role: M_admin_organization_roles.Role,

    /// Summary information about a group returned in role assignment responses.
    pub const Group = struct {
        /// Identifier for the group.
        id: []const u8,
        /// Unix timestamp (in seconds) when the group was created.
        created_at: i64,
        /// Display name of the group.
        name: []const u8,
        /// Always `group`.
        object: []const u8 = "group",
        /// Whether the group is managed through SCIM.
        scim_managed: bool,
    };
};

/// Detailed information about a role assignment entry returned when listing
/// assignments.
pub const RoleRetrieveResponse = struct {
    /// Identifier for the role.
    id: []const u8,
    /// Principals from which the role assignment is inherited, when available.
    assignment_sources: ?[]const Root.RoleRetrieveResponse.AssignmentSource = null,
    /// When the role was created.
    created_at: ?i64 = null,
    /// Identifier of the actor who created the role.
    created_by: ?[]const u8 = null,
    /// User details for the actor that created the role, when available.
    created_by_user_obj: ?std.json.Value = null,
    /// Description of the role.
    description: ?[]const u8 = null,
    /// Arbitrary metadata stored on the role.
    metadata: ?std.json.Value = null,
    /// Name of the role.
    name: []const u8,
    /// Permissions associated with the role.
    permissions: []const []const u8,
    /// Whether the role is predefined by OpenAI.
    predefined_role: bool,
    /// Resource type the role applies to.
    resource_type: []const u8,
    /// When the role was last updated.
    updated_at: ?i64 = null,

    pub const AssignmentSource = struct {
        principal_id: []const u8,
        principal_type: []const u8,
    };
};

/// Detailed information about a role assignment entry returned when listing
/// assignments.
pub const RoleListResponse = struct {
    /// Identifier for the role.
    id: []const u8,
    /// Principals from which the role assignment is inherited, when available.
    assignment_sources: ?[]const Root.RoleListResponse.AssignmentSource = null,
    /// When the role was created.
    created_at: ?i64 = null,
    /// Identifier of the actor who created the role.
    created_by: ?[]const u8 = null,
    /// User details for the actor that created the role, when available.
    created_by_user_obj: ?std.json.Value = null,
    /// Description of the role.
    description: ?[]const u8 = null,
    /// Arbitrary metadata stored on the role.
    metadata: ?std.json.Value = null,
    /// Name of the role.
    name: []const u8,
    /// Permissions associated with the role.
    permissions: []const []const u8,
    /// Whether the role is predefined by OpenAI.
    predefined_role: bool,
    /// Resource type the role applies to.
    resource_type: []const u8,
    /// When the role was last updated.
    updated_at: ?i64 = null,

    pub const AssignmentSource = struct {
        principal_id: []const u8,
        principal_type: []const u8,
    };
};

/// Confirmation payload returned after unassigning a role.
pub const RoleDeleteResponse = struct {
    /// Whether the assignment was removed.
    deleted: bool,
    /// Identifier for the deleted assignment, such as `group.role.deleted` or
    /// `user.role.deleted`.
    object: []const u8,
};

pub const RoleCreateParams = struct {
    /// Body param: Identifier of the role to assign.
    role_id: []const u8,
};

pub const RoleRetrieveParams = struct {
};

pub const RoleListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Query param: Sort order for the returned project roles.
    order: ?[]const u8 = null,
};

pub const RoleDeleteParams = struct {
};
