//! Generated from openai-node `src/resources/admin/organization/groups/users.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const Users = struct {
    client: *Client,

    /// Adds a user to a group.
    pub fn create(self: Users, group_id: []const u8, params: Root.UserCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UserCreateResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/groups/{}/users", .{ group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.UserCreateResponse, path, params, o);
    }

    /// Retrieves a user in a group.
    pub fn retrieve(self: Users, group_id: []const u8, user_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UserRetrieveResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/groups/{}/users/{}", .{ group_id, user_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.UserRetrieveResponse, .GET, path, null, o);
    }

    pub fn list(self: Users, group_id: []const u8, params: Root.UserListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.OrganizationGroupUser)) {
        const path = try common.buildPath(self.client.gpa, "/organization/groups/{}/users", .{ group_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.OrganizationGroupUser), .GET, full, null, o);
    }

    /// Removes a user from a group.
    pub fn delete(self: Users, group_id: []const u8, user_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UserDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/groups/{}/users/{}", .{ group_id, user_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.UserDeleteResponse, .DELETE, path, null, o);
    }
};

pub const OrganizationGroupUsersPage = common.List(Root.OrganizationGroupUser);

/// Represents an individual user returned when inspecting group membership.
pub const OrganizationGroupUser = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The email address of the user.
    email: ?[]const u8 = null,
    /// The name of the user.
    name: []const u8,
};

/// Confirmation payload returned after adding a user to a group.
pub const UserCreateResponse = struct {
    /// Identifier of the group the user was added to.
    group_id: []const u8,
    /// Always `group.user`.
    object: []const u8 = "group.user",
    /// Identifier of the user that was added.
    user_id: []const u8,
};

/// Details about a user returned from an organization group membership lookup.
pub const UserRetrieveResponse = struct {
    /// Identifier for the user.
    id: []const u8,
    /// Email address of the user, or `null` for users without an email.
    email: ?[]const u8 = null,
    /// Whether the user is a service account.
    is_service_account: ?bool = null,
    /// Display name of the user.
    name: []const u8,
    /// URL of the user's profile picture, if available.
    picture: ?[]const u8 = null,
    /// The type of user.
    user_type: []const u8,
};

/// Confirmation payload returned after removing a user from a group.
pub const UserDeleteResponse = struct {
    /// Whether the group membership was removed.
    deleted: bool,
    /// Always `group.user.deleted`.
    object: []const u8 = "group.user.deleted",
};

pub const UserCreateParams = struct {
    /// Identifier of the user to add to the group.
    user_id: []const u8,
};

pub const UserRetrieveParams = struct {
};

pub const UserListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Specifies the sort order of users in the list.
    order: ?[]const u8 = null,
};

pub const UserDeleteParams = struct {
};
