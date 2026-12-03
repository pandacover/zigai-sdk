//! Generated from openai-node `src/resources/admin/organization/users/users.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();
const M_admin_organization_users_roles = @import("roles.zig");

pub const Users = struct {
    client: *Client,

    pub fn roles(self: Users) M_admin_organization_users_roles.Roles {
        return .{ .client = self.client };
    }

    /// Retrieves a user by their identifier.
    pub fn retrieve(self: Users, user_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationUser) {
        const path = try common.buildPath(self.client.gpa, "/organization/users/{}", .{ user_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.OrganizationUser, .GET, path, null, o);
    }

    /// Modifies a user's role in the organization.
    pub fn update(self: Users, user_id: []const u8, params: Root.UserUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationUser) {
        const path = try common.buildPath(self.client.gpa, "/organization/users/{}", .{ user_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.OrganizationUser, path, params, o);
    }

    pub fn list(self: Users, params: Root.UserListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.OrganizationUser)) {
        const path = try self.client.gpa.dupe(u8, "/organization/users");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.OrganizationUser), .GET, full, null, o);
    }

    /// Deletes a user from the organization.
    pub fn delete(self: Users, user_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UserDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/users/{}", .{ user_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.UserDeleteResponse, .DELETE, path, null, o);
    }
};

pub const OrganizationUsersPage = common.List(Root.OrganizationUser);

/// Represents an individual `user` within an organization.
pub const OrganizationUser = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The Unix timestamp (in seconds) of when the user was added.
    added_at: i64,
    /// The object type, which is always `organization.user`
    object: []const u8 = "organization.user",
    /// The Unix timestamp (in seconds) of the user's last API key usage.
    api_key_last_used_at: ?i64 = null,
    /// The Unix timestamp (in seconds) of when the user was created.
    created: ?i64 = null,
    /// The developer persona metadata for the user.
    developer_persona: ?[]const u8 = null,
    /// The email address of the user
    email: ?[]const u8 = null,
    /// Whether this is the organization's default user.
    is_default: ?bool = null,
    /// Whether the user is an authorized purchaser for Scale Tier.
    is_scale_tier_authorized_purchaser: ?bool = null,
    /// Whether the user is managed through SCIM.
    is_scim_managed: ?bool = null,
    /// Whether the user is a service account.
    is_service_account: ?bool = null,
    /// The name of the user
    name: ?[]const u8 = null,
    /// Projects associated with the user, if included.
    projects: ?Root.OrganizationUser.Projects = null,
    /// `owner` or `reader`
    role: ?[]const u8 = null,
    /// The technical level metadata for the user.
    technical_level: ?[]const u8 = null,
    /// Nested user details.
    user: ?Root.OrganizationUser.User = null,

    /// Projects associated with the user, if included.
    pub const Projects = struct {
        data: []const Root.OrganizationUser.Projects.Data,
        object: []const u8 = "list",

        pub const Data = struct {
            id: ?[]const u8 = null,
            name: ?[]const u8 = null,
            role: ?[]const u8 = null,
        };
    };

    /// Nested user details.
    pub const User = struct {
        id: []const u8,
        object: []const u8 = "user",
        banned: ?bool = null,
        banned_at: ?i64 = null,
        email: ?[]const u8 = null,
        enabled: ?bool = null,
        name: ?[]const u8 = null,
        picture: ?[]const u8 = null,
    };
};

pub const UserDeleteResponse = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "organization.user.deleted",
};

pub const UserUpdateParams = struct {
    /// Developer persona metadata.
    developer_persona: ?[]const u8 = null,
    /// `owner` or `reader`
    role: ?[]const u8 = null,
    /// Role ID to assign to the user.
    role_id: ?[]const u8 = null,
    /// Technical level metadata.
    technical_level: ?[]const u8 = null,
};

pub const UserListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Filter by the email address of users.
    emails: ?[]const []const u8 = null,
};
