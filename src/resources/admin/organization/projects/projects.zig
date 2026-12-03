//! Generated from openai-node `src/resources/admin/organization/projects/projects.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();
const M_admin_organization_projects_api_keys = @import("api_keys.zig");
const M_admin_organization_projects_certificates = @import("certificates.zig");
const M_admin_organization_projects_data_retention = @import("data_retention.zig");
const M_admin_organization_projects_groups_groups = @import("groups/groups.zig");
const M_admin_organization_projects_health_health = @import("health/health.zig");
const M_admin_organization_projects_rate_limits = @import("rate_limits.zig");
const M_admin_organization_projects_roles = @import("roles.zig");
const M_admin_organization_projects_service_accounts_service_accounts = @import("service_accounts/service_accounts.zig");
const M_admin_organization_projects_spend_alerts = @import("spend_alerts.zig");
const M_admin_organization_projects_spend_limit = @import("spend_limit.zig");
const M_admin_organization_projects_users_users = @import("users/users.zig");

pub const Projects = struct {
    client: *Client,

    pub fn users(self: Projects) M_admin_organization_projects_users_users.Users {
        return .{ .client = self.client };
    }

    pub fn serviceAccounts(self: Projects) M_admin_organization_projects_service_accounts_service_accounts.ServiceAccounts {
        return .{ .client = self.client };
    }

    pub fn apiKeys(self: Projects) M_admin_organization_projects_api_keys.APIKeys {
        return .{ .client = self.client };
    }

    pub fn rateLimits(self: Projects) M_admin_organization_projects_rate_limits.RateLimits {
        return .{ .client = self.client };
    }

    pub fn groups(self: Projects) M_admin_organization_projects_groups_groups.Groups {
        return .{ .client = self.client };
    }

    pub fn roles(self: Projects) M_admin_organization_projects_roles.Roles {
        return .{ .client = self.client };
    }

    pub fn dataRetention(self: Projects) M_admin_organization_projects_data_retention.DataRetention {
        return .{ .client = self.client };
    }

    pub fn spendLimit(self: Projects) M_admin_organization_projects_spend_limit.SpendLimit {
        return .{ .client = self.client };
    }

    pub fn spendAlerts(self: Projects) M_admin_organization_projects_spend_alerts.SpendAlerts {
        return .{ .client = self.client };
    }

    pub fn certificates(self: Projects) M_admin_organization_projects_certificates.Certificates {
        return .{ .client = self.client };
    }

    pub fn health(self: Projects) M_admin_organization_projects_health_health.Health {
        return .{ .client = self.client };
    }

    /// Create a new project in the organization. Projects can be created and archived,
    /// but cannot be deleted.
    pub fn create(self: Projects, params: Root.ProjectCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Project) {
        const path = try self.client.gpa.dupe(u8, "/organization/projects");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.Project, path, params, o);
    }

    /// Retrieves a project.
    pub fn retrieve(self: Projects, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Project) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.Project, .GET, path, null, o);
    }

    /// Modifies a project in the organization.
    pub fn update(self: Projects, project_id: []const u8, params: Root.ProjectUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Project) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.Project, path, params, o);
    }

    pub fn list(self: Projects, params: Root.ProjectListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.Project)) {
        const path = try self.client.gpa.dupe(u8, "/organization/projects");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.Project), .GET, full, null, o);
    }

    /// Archives a project in the organization. Archived projects cannot be used or
    /// updated.
    pub fn archive(self: Projects, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Project) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/archive", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.Project, .POST, path, null, o);
    }
};

pub const ProjectsPage = common.List(Root.Project);

/// Represents an individual project.
pub const Project = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The Unix timestamp (in seconds) of when the project was created.
    created_at: i64,
    /// The object type, which is always `organization.project`
    object: []const u8 = "organization.project",
    /// The Unix timestamp (in seconds) of when the project was archived or `null`.
    archived_at: ?i64 = null,
    /// The external key associated with the project.
    external_key_id: ?[]const u8 = null,
    /// The name of the project. This appears in reporting.
    name: ?[]const u8 = null,
    /// The residency configuration for the project.
    residency: ?[]const u8 = null,
    /// `active` or `archived`
    status: ?[]const u8 = null,
};

/// Represents a hard spend limit configured for a project API key.
pub const ProjectAPIKeySpendLimit = struct {
    /// The currency for the threshold amount. Currently, only `USD` is supported.
    currency: []const u8 = "USD",
    /// The current enforcement state of the hard spend limit.
    enforcement: Root.ProjectAPIKeySpendLimit.Enforcement,
    /// The time interval for evaluating spend against the threshold. Currently, only
    /// `month` is supported.
    interval: []const u8 = "month",
    /// The monthly hard spend limit amount, in USD cents.
    threshold_amount: f64,

    /// The current enforcement state of the hard spend limit.
    pub const Enforcement = struct {
        /// The status is `enforcing` while the spend limit is blocking requests made with
        /// this API key, and `inactive` otherwise.
        status: []const u8,
    };
};

pub const ProjectResidency = []const u8;

pub const ProjectCreateParams = struct {
    /// The friendly name of the project, this name appears in reports.
    name: []const u8,
    /// External key ID to associate with the project.
    external_key_id: ?[]const u8 = null,
    /// @deprecated Create the project with the specified data residency region. Your
    /// organization must have access to Data residency functionality in order to use.
    /// See
    /// [data residency controls](https://developers.openai.com/api/docs/guides/your-data#data-residency-controls)
    /// to review the functionality and limitations of setting this field. Deprecated:
    /// use `residency` instead. Do not provide both `geography` and `residency`.
    geography: ?[]const u8 = null,
    /// Create the project with the specified residency configuration. Your organization
    /// must have access to the requested residency configuration in order to use it.
    /// See
    /// [data residency controls](https://developers.openai.com/api/docs/guides/your-data#data-residency-controls)
    /// to review the functionality and limitations of setting this field.
    residency: ?[]const u8 = null,
};

pub const ProjectUpdateParams = struct {
    /// External key ID to associate with the project.
    external_key_id: ?[]const u8 = null,
    /// @deprecated Geography for the project. Deprecated: use `residency` when creating
    /// a project to configure data residency. This field is retained for backward
    /// compatibility.
    geography: ?[]const u8 = null,
    /// The updated name of the project, this name appears in reports.
    name: ?[]const u8 = null,
};

pub const ProjectListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// If `true` returns all projects including those that have been `archived`.
    /// Archived projects are not included by default.
    include_archived: ?bool = null,
};
