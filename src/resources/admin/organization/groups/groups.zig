//! Generated from openai-node `src/resources/admin/organization/groups/groups.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();
const M_admin_organization_groups_roles = @import("roles.zig");
const M_admin_organization_groups_users = @import("users.zig");

pub const Groups = struct {
    client: *Client,

    pub fn users(self: Groups) M_admin_organization_groups_users.Users {
        return .{ .client = self.client };
    }

    pub fn roles(self: Groups) M_admin_organization_groups_roles.Roles {
        return .{ .client = self.client };
    }

    /// Creates a new group in the organization.
    pub fn create(self: Groups, params: Root.GroupCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Group) {
        const path = try self.client.gpa.dupe(u8, "/organization/groups");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.Group, path, params, o);
    }

    /// Retrieves a group.
    pub fn retrieve(self: Groups, group_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Group) {
        const path = try common.buildPath(self.client.gpa, "/organization/groups/{}", .{ group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.Group, .GET, path, null, o);
    }

    /// Updates a group's information.
    pub fn update(self: Groups, group_id: []const u8, params: Root.GroupUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.GroupUpdateResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/groups/{}", .{ group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.GroupUpdateResponse, path, params, o);
    }

    pub fn list(self: Groups, params: Root.GroupListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.Group)) {
        const path = try self.client.gpa.dupe(u8, "/organization/groups");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.Group), .GET, full, null, o);
    }

    /// Deletes a group from the organization.
    pub fn delete(self: Groups, group_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.GroupDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/groups/{}", .{ group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.GroupDeleteResponse, .DELETE, path, null, o);
    }
};

pub const GroupsPage = common.List(Root.Group);

/// Details about an organization group.
pub const Group = struct {
    /// Identifier for the group.
    id: []const u8,
    /// Unix timestamp (in seconds) when the group was created.
    created_at: i64,
    /// The type of the group.
    group_type: []const u8,
    /// Whether the group is managed through SCIM and controlled by your identity
    /// provider.
    is_scim_managed: bool,
    /// Display name of the group.
    name: []const u8,
};

/// Response returned after updating a group.
pub const GroupUpdateResponse = struct {
    /// Identifier for the group.
    id: []const u8,
    /// Unix timestamp (in seconds) when the group was created.
    created_at: i64,
    /// Whether the group is managed through SCIM and controlled by your identity
    /// provider.
    is_scim_managed: bool,
    /// Updated display name for the group.
    name: []const u8,
};

/// Confirmation payload returned after deleting a group.
pub const GroupDeleteResponse = struct {
    /// Identifier of the deleted group.
    id: []const u8,
    /// Whether the group was deleted.
    deleted: bool,
    /// Always `group.deleted`.
    object: []const u8 = "group.deleted",
};

pub const GroupCreateParams = struct {
    /// Human readable name for the group.
    name: []const u8,
};

pub const GroupUpdateParams = struct {
    /// New display name for the group.
    name: []const u8,
};

pub const GroupListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Specifies the sort order of the returned groups.
    order: ?[]const u8 = null,
};
