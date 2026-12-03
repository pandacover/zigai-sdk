//! Generated from openai-node `src/resources/admin/organization/invites.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const Invites = struct {
    client: *Client,

    /// Create an invite for a user to the organization. The invite must be accepted by
    /// the user before they have access to the organization.
    pub fn create(self: Invites, params: Root.InviteCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Invite) {
        const path = try self.client.gpa.dupe(u8, "/organization/invites");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.Invite, path, params, o);
    }

    /// Retrieves an invite.
    pub fn retrieve(self: Invites, invite_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Invite) {
        const path = try common.buildPath(self.client.gpa, "/organization/invites/{}", .{ invite_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.Invite, .GET, path, null, o);
    }

    pub fn list(self: Invites, params: Root.InviteListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.Invite)) {
        const path = try self.client.gpa.dupe(u8, "/organization/invites");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.Invite), .GET, full, null, o);
    }

    /// Delete an invite. If the invite has already been accepted, it cannot be deleted.
    pub fn delete(self: Invites, invite_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.InviteDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/invites/{}", .{ invite_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.InviteDeleteResponse, .DELETE, path, null, o);
    }
};

pub const InvitesPage = common.List(Root.Invite);

/// Represents an individual `invite` to the organization.
pub const Invite = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The Unix timestamp (in seconds) of when the invite was sent.
    created_at: i64,
    /// The email address of the individual to whom the invite was sent
    email: []const u8,
    /// The object type, which is always `organization.invite`
    object: []const u8 = "organization.invite",
    /// The projects that were granted membership upon acceptance of the invite.
    projects: []const Root.Invite.Project,
    /// `owner` or `reader`
    role: []const u8,
    /// `accepted`,`expired`, or `pending`
    status: []const u8,
    /// The Unix timestamp (in seconds) of when the invite was accepted.
    accepted_at: ?i64 = null,
    /// The Unix timestamp (in seconds) of when the invite expires.
    expires_at: ?i64 = null,

    pub const Project = struct {
        /// Project's public ID
        id: []const u8,
        /// Project membership role
        role: []const u8,
    };
};

pub const InviteDeleteResponse = struct {
    id: []const u8,
    deleted: bool,
    /// The object type, which is always `organization.invite.deleted`
    object: []const u8 = "organization.invite.deleted",
};

pub const InviteCreateParams = struct {
    /// Send an email to this address
    email: []const u8,
    /// `owner` or `reader`
    role: []const u8,
    /// An array of projects to which membership is granted at the same time the org
    /// invite is accepted. If omitted, the user will be invited to the default project
    /// for compatibility with legacy behavior. If empty list is passed, the user will
    /// not be invited to any projects, including the default one.
    projects: ?[]const Root.InviteCreateParams.Project = null,

    pub const Project = struct {
        /// Project's public ID
        id: []const u8,
        /// Project membership role
        role: []const u8,
    };
};

pub const InviteListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
};
