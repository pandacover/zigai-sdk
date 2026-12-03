//! Generated from openai-node `src/resources/admin/organization/projects/service-accounts/api-keys.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../../Client.zig");
const common = @import("../../../../resource_util.zig");
const Root = @This();
const M_admin_organization_projects_projects = @import("../projects.zig");

pub const APIKeys = struct {
    client: *Client,

    /// Creates an API key for a service account in the project.
    pub fn create(self: APIKeys, project_id: []const u8, service_account_id: []const u8, params: Root.APIKeyCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.APIKeyCreateResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/service_accounts/{}/api_keys", .{ project_id, service_account_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.APIKeyCreateResponse, path, params, o);
    }
};

pub const APIKeyCreateResponse = struct {
    /// The identifier of the API key.
    id: []const u8,
    /// The Unix timestamp (in seconds) when the API key was created.
    created_at: i64,
    /// The name of the API key.
    name: []const u8,
    /// The object type, which is always `organization.project.service_account.api_key`
    object: []const u8 = "organization.project.service_account.api_key",
    /// The unredacted API key value.
    value: []const u8,
    /// The Unix timestamp (in seconds) when the API key expires, or null if it does not
    /// expire.
    expires_at: ?i64 = null,
    /// The hard spend limit for this API key, or null if no limit is configured.
    spend_limit: ?M_admin_organization_projects_projects.ProjectAPIKeySpendLimit = null,
};

pub const APIKeyCreateParams = struct {
    /// Body param: Number of seconds until the API key expires.
    expires_in_seconds: ?common.Nullable(i64) = null,
    /// Body param: API key name.
    name: ?[]const u8 = null,
    /// Body param: API key scopes.
    scopes: ?[]const []const u8 = null,
    /// Body param: The monthly hard spend limit for the new API key.
    spend_limit: ?common.Nullable(Root.APIKeyCreateParams.SpendLimit) = null,

    /// The monthly hard spend limit for the new API key.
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
