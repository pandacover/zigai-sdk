//! Generated from openai-node `src/resources/admin/organization/projects/api-keys.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();
const M_admin_organization_projects_projects = @import("projects.zig");

pub const APIKeys = struct {
    client: *Client,

    /// Retrieves an API key in the project.
    pub fn retrieve(self: APIKeys, project_id: []const u8, api_key_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectAPIKey) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/api_keys/{}", .{ project_id, api_key_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectAPIKey, .GET, path, null, o);
    }

    /// Updates the scopes, expiration, or monthly hard spend limit of an existing
    /// project API key, including keys owned by service accounts. Requires permission
    /// to write project API keys.
    ///
    /// Provide at least one of `scopes`, `expires_in_seconds`, or `spend_limit`.
    /// Omitted fields stay unchanged. Set `spend_limit` to `null` to remove the limit.
    ///
    /// `scopes` replaces the key's scope restrictions using the same scope identifiers
    /// as the dashboard. An empty array means All permissions, subject to the owner's
    /// effective access; it does not mean no access. Use `["api.all.read"]` for
    /// read-only access or specific scopes such as `["api.files.read"]` for restricted
    /// access. This does not change user or service-account roles or grant admin
    /// permissions. Scope changes follow the same authentication-cache propagation as
    /// dashboard edits.
    ///
    /// Provide `expires_in_seconds` to set the expiration relative to this request. The
    /// value must satisfy the organization's and project's expiry policies. Expired
    /// keys cannot be updated. Retrying resets the expiration relative to the new
    /// request. The response contains only the redacted key, not its secret.
    pub fn update(self: APIKeys, project_id: []const u8, api_key_id: []const u8, params: Root.APIKeyUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectAPIKey) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/api_keys/{}", .{ project_id, api_key_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectAPIKey, path, params, o);
    }

    pub fn list(self: APIKeys, project_id: []const u8, params: Root.APIKeyListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.ProjectAPIKey)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/api_keys", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.ProjectAPIKey), .GET, full, null, o);
    }

    /// Deletes an API key from the project, including keys owned by service accounts.
    ///
    /// Requires permission to write project API keys. Deleting a service-account key
    /// does not delete the service account or its other keys.
    ///
    /// Returns confirmation of the key deletion.
    pub fn delete(self: APIKeys, project_id: []const u8, api_key_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.APIKeyDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/api_keys/{}", .{ project_id, api_key_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.APIKeyDeleteResponse, .DELETE, path, null, o);
    }
};

pub const ProjectAPIKeysPage = common.List(Root.ProjectAPIKey);

/// Represents an individual API key in a project.
pub const ProjectAPIKey = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The Unix timestamp (in seconds) of when the API key was created
    created_at: i64,
    /// The Unix timestamp (in seconds) of when the API key was last used.
    last_used_at: ?i64 = null,
    /// The name of the API key
    name: []const u8,
    /// The object type, which is always `organization.project.api_key`
    object: []const u8 = "organization.project.api_key",
    owner: Root.ProjectAPIKey.Owner,
    /// Whether the API key's owner currently has effective access to the project.
    owner_project_access: []const u8,
    /// The redacted value of the API key
    redacted_value: []const u8,
    /// The Unix timestamp (in seconds) when the API key expires, or null if it does not
    /// expire.
    expires_at: ?i64 = null,
    /// Represents a hard spend limit configured for a project API key.
    spend_limit: ?M_admin_organization_projects_projects.ProjectAPIKeySpendLimit = null,

    pub const Owner = struct {
        /// The service account that owns a project API key.
        service_account: ?Root.ProjectAPIKey.Owner.ServiceAccount = null,
        /// `user` or `service_account`
        @"type": ?[]const u8 = null,
        /// The user that owns a project API key.
        user: ?Root.ProjectAPIKey.Owner.User = null,

        /// The service account that owns a project API key.
        pub const ServiceAccount = struct {
            /// The identifier, which can be referenced in API endpoints
            id: []const u8,
            /// The Unix timestamp (in seconds) of when the service account was created.
            created_at: i64,
            /// The name of the service account.
            name: []const u8,
            /// The service account's project role.
            role: []const u8,
        };

        /// The user that owns a project API key.
        pub const User = struct {
            /// The identifier, which can be referenced in API endpoints
            id: []const u8,
            /// The Unix timestamp (in seconds) of when the user was created.
            created_at: i64,
            /// The email address of the user.
            email: []const u8,
            /// The name of the user.
            name: []const u8,
            /// The user's project role.
            role: []const u8,
        };
    };
};

pub const APIKeyDeleteResponse = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "organization.project.api_key.deleted",
};

pub const APIKeyRetrieveParams = struct {
};

pub const APIKeyUpdateParams = struct {
    /// Body param: Number of seconds from this request until the API key expires. Must
    /// comply with the organization and project expiry policies. Expired keys cannot be
    /// updated. Retrying resets the expiry relative to the new request. Omit to keep
    /// the current expiration.
    expires_in_seconds: ?i64 = null,
    /// Body param: Replace the API key scope restrictions. Omit to leave scopes
    /// unchanged. An empty array removes key restrictions (All permissions), subject to
    /// the owner's effective permissions. Use ["api.all.read"] for read-only access.
    /// Scopes do not change the owner's roles or grant administrative permissions.
    scopes: ?[]const []const u8 = null,
    /// Body param: The monthly hard spend limit for this API key. Set to `null` to
    /// remove the limit.
    spend_limit: ?common.Nullable(Root.APIKeyUpdateParams.SpendLimit) = null,

    /// The monthly hard spend limit for this API key. Set to `null` to remove the
    /// limit.
    pub const SpendLimit = struct {
        /// The currency for the threshold amount. Currently, only `USD` is supported.
        currency: []const u8 = "USD",
        /// The time interval for evaluating spend against the threshold. Currently, only
        /// `month` is supported.
        interval: []const u8 = "month",
        /// The monthly hard spend limit amount, in USD cents.
        threshold_amount: f64,
    };
};

pub const APIKeyListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Filter API keys by whether the owner currently has effective access to the
    /// project. Use `active` for owners with access, `inactive` for owners without
    /// access, or `any` for all enabled project API keys. If omitted, the endpoint
    /// applies its existing membership-based visibility rules, which may exclude some
    /// enabled keys.
    owner_project_access: ?[]const u8 = null,
};

pub const APIKeyDeleteParams = struct {
};
