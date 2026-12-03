//! Generated from openai-node `src/resources/admin/organization/projects/service-accounts/service-accounts.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../../Client.zig");
const common = @import("../../../../resource_util.zig");
const Root = @This();
const M_admin_organization_projects_projects = @import("../projects.zig");
const M_admin_organization_projects_service_accounts_api_keys = @import("api_keys.zig");

pub const ServiceAccounts = struct {
    client: *Client,

    pub fn apiKeys(self: ServiceAccounts) M_admin_organization_projects_service_accounts_api_keys.APIKeys {
        return .{ .client = self.client };
    }

    /// Creates a new service account in the project. By default, this also returns an
    /// unredacted API key for the service account.
    pub fn create(self: ServiceAccounts, project_id: []const u8, params: Root.ServiceAccountCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ServiceAccountCreateResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/service_accounts", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ServiceAccountCreateResponse, path, params, o);
    }

    /// Retrieves a service account in the project.
    pub fn retrieve(self: ServiceAccounts, project_id: []const u8, service_account_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectServiceAccount) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/service_accounts/{}", .{ project_id, service_account_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectServiceAccount, .GET, path, null, o);
    }

    /// Updates a service account in the project.
    pub fn update(self: ServiceAccounts, project_id: []const u8, service_account_id: []const u8, params: Root.ServiceAccountUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectServiceAccount) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/service_accounts/{}", .{ project_id, service_account_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectServiceAccount, path, params, o);
    }

    pub fn list(self: ServiceAccounts, project_id: []const u8, params: Root.ServiceAccountListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.ProjectServiceAccount)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/service_accounts", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.ProjectServiceAccount), .GET, full, null, o);
    }

    /// Deletes a service account from the project.
    ///
    /// Returns confirmation of service account deletion, or an error if the project is
    /// archived (archived projects have no service accounts).
    pub fn delete(self: ServiceAccounts, project_id: []const u8, service_account_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ServiceAccountDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/service_accounts/{}", .{ project_id, service_account_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ServiceAccountDeleteResponse, .DELETE, path, null, o);
    }
};

pub const ProjectServiceAccountsPage = common.List(Root.ProjectServiceAccount);

/// Represents an individual service account in a project.
pub const ProjectServiceAccount = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The Unix timestamp (in seconds) of when the service account was created
    created_at: i64,
    /// The name of the service account
    name: []const u8,
    /// The object type, which is always `organization.project.service_account`
    object: []const u8 = "organization.project.service_account",
    /// `owner`, `member`, or `none`
    role: []const u8,
};

pub const ServiceAccountCreateResponse = struct {
    id: []const u8,
    api_key: ?Root.ServiceAccountCreateResponse.APIKey = null,
    created_at: i64,
    name: []const u8,
    object: []const u8 = "organization.project.service_account",
    /// Service accounts created with default project membership have role `member`.
    /// Accounts created with `create_service_account_only` have role `none`.
    role: []const u8,

    pub const APIKey = struct {
        id: []const u8,
        created_at: i64,
        name: []const u8,
        /// The object type, which is always `organization.project.service_account.api_key`
        object: []const u8 = "organization.project.service_account.api_key",
        value: []const u8,
        /// The Unix timestamp (in seconds) when the API key expires, or null if it does not
        /// expire.
        expires_at: ?i64 = null,
        /// Represents a hard spend limit configured for a project API key.
        spend_limit: ?M_admin_organization_projects_projects.ProjectAPIKeySpendLimit = null,
    };
};

pub const ServiceAccountDeleteResponse = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "organization.project.service_account.deleted",
};

pub const ServiceAccountCreateParams = struct {
    /// The name of the service account being created.
    name: []const u8,
    /// Create the service account without default roles or an API key.
    create_service_account_only: ?common.Nullable(bool) = null,
    /// Number of seconds until the initial API key expires. If omitted or null, the key
    /// does not expire unless the effective organization or project policy requires an
    /// expiration. When a policy sets a maximum lifetime, this value must be provided
    /// and must not exceed that limit. A non-null value cannot be used when
    /// `create_service_account_only` is true.
    expires_in_seconds: ?common.Nullable(i64) = null,
    /// The monthly hard spend limit to set on the API key.
    spend_limit: ?common.Nullable(Root.ServiceAccountCreateParams.SpendLimit) = null,

    /// The monthly hard spend limit to set on the API key.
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

pub const ServiceAccountRetrieveParams = struct {
};

pub const ServiceAccountUpdateParams = struct {
    /// Body param: The updated service account name.
    name: ?[]const u8 = null,
    /// Body param: The updated service account role.
    role: ?[]const u8 = null,
};

pub const ServiceAccountListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
};

pub const ServiceAccountDeleteParams = struct {
};
