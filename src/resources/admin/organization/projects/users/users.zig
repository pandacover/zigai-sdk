//! Generated from openai-node `src/resources/admin/organization/projects/users/users.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../../Client.zig");
const common = @import("../../../../resource_util.zig");
const Root = @This();
const M_admin_organization_projects_users_roles = @import("roles.zig");

pub const Users = struct {
    client: *Client,

    pub fn roles(self: Users) M_admin_organization_projects_users_roles.Roles {
        return .{ .client = self.client };
    }

    /// Adds a user to the project. Users must already be members of the organization to
    /// be added to a project.
    pub fn create(self: Users, project_id: []const u8, params: Root.UserCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectUser) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/users", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectUser, path, params, o);
    }

    /// Retrieves a user in the project.
    pub fn retrieve(self: Users, project_id: []const u8, user_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectUser) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/users/{}", .{ project_id, user_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectUser, .GET, path, null, o);
    }

    /// Modifies a user's role in the project.
    pub fn update(self: Users, project_id: []const u8, user_id: []const u8, params: Root.UserUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectUser) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/users/{}", .{ project_id, user_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectUser, path, params, o);
    }

    pub fn list(self: Users, project_id: []const u8, params: Root.UserListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.ProjectUser)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/users", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.ProjectUser), .GET, full, null, o);
    }

    /// Deletes a user from the project.
    ///
    /// Returns confirmation of project user deletion, or an error if the project is
    /// archived (archived projects have no users).
    pub fn delete(self: Users, project_id: []const u8, user_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UserDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/users/{}", .{ project_id, user_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.UserDeleteResponse, .DELETE, path, null, o);
    }
};

pub const ProjectUsersPage = common.List(Root.ProjectUser);

/// Represents an individual user in a project.
pub const ProjectUser = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The Unix timestamp (in seconds) of when the project was added.
    added_at: i64,
    /// The object type, which is always `organization.project.user`
    object: []const u8 = "organization.project.user",
    /// `owner` or `member`
    role: []const u8,
    /// The email address of the user
    email: ?[]const u8 = null,
    /// The name of the user
    name: ?[]const u8 = null,
};

pub const UserDeleteResponse = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "organization.project.user.deleted",
};

pub const UserCreateParams = struct {
    /// `owner` or `member`
    role: []const u8,
    /// Email of the user to add.
    email: ?common.Nullable([]const u8) = null,
    /// The ID of the user.
    user_id: ?common.Nullable([]const u8) = null,
};

pub const UserRetrieveParams = struct {
};

pub const UserUpdateParams = struct {
    /// Body param: `owner` or `member`
    role: ?common.Nullable([]const u8) = null,
};

pub const UserListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
};

pub const UserDeleteParams = struct {
};
