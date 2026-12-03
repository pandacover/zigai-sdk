//! Generated from openai-node `src/resources/admin/organization/projects/health/alert-rules.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../../Client.zig");
const common = @import("../../../../resource_util.zig");
const Root = @This();
const M_admin_organization_health_alert_rules = @import("../../health/alert_rules.zig");

pub const AlertRules = struct {
    client: *Client,

    /// Create a project-owned health alert rule. Project filters are bound to the URL
    /// project.
    pub fn create(self: AlertRules, project_id: []const u8, params: Root.AlertRuleCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(M_admin_organization_health_alert_rules.HealthAlertRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/health/alert_rules", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(M_admin_organization_health_alert_rules.HealthAlertRule, path, params, o);
    }

    /// Retrieve the current configuration of a health alert rule owned by this project.
    pub fn retrieve(self: AlertRules, project_id: []const u8, alert_rule_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(M_admin_organization_health_alert_rules.HealthAlertRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/health/alert_rules/{}", .{ project_id, alert_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(M_admin_organization_health_alert_rules.HealthAlertRule, .GET, path, null, o);
    }

    /// Update a project-owned health alert rule using its current version. Omitted
    /// fields are preserved.
    pub fn update(self: AlertRules, project_id: []const u8, alert_rule_id: []const u8, params: Root.AlertRuleUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(M_admin_organization_health_alert_rules.HealthAlertRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/health/alert_rules/{}", .{ project_id, alert_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(M_admin_organization_health_alert_rules.HealthAlertRule, path, params, o);
    }

    pub fn list(self: AlertRules, project_id: []const u8, params: Root.AlertRuleListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(M_admin_organization_health_alert_rules.HealthAlertRule)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/health/alert_rules", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(M_admin_organization_health_alert_rules.HealthAlertRule), .GET, full, null, o);
    }

    /// Delete a project-owned health alert rule using its current version.
    pub fn delete(self: AlertRules, project_id: []const u8, alert_rule_id: []const u8, params: Root.AlertRuleDeleteParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(M_admin_organization_health_alert_rules.DeletedHealthAlertRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/health/alert_rules/{}", .{ project_id, alert_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(M_admin_organization_health_alert_rules.DeletedHealthAlertRule, .DELETE, full, null, o);
    }
};

pub const AlertRuleCreateParams = struct {
    condition: Root.AlertRuleCreateParams.Condition,
    name: []const u8,
    enabled: ?bool = null,
    filters: ?Root.AlertRuleCreateParams.Filters = null,
    notifications: ?Root.AlertRuleCreateParams.Notifications = null,

    pub const Condition = struct {
        threshold: ?f64 = null,
        @"type": ?[]const u8 = null,
        /// Evaluation window in seconds. Must be 300, 900, or 1800 (5, 15, or 30 minutes).
        window_seconds: ?i64 = null,
        status_class: ?[]const u8 = null,
        status_codes: ?[]const i64 = null,
        metric: ?[]const u8 = null,
        consecutive_minutes: ?i64 = null,
        source_tier: ?[]const u8 = null,
    };

    pub const ErrorRate = struct {
        threshold: f64,
        @"type": []const u8 = "error_rate",
        /// Evaluation window in seconds. Must be 300, 900, or 1800 (5, 15, or 30 minutes).
        window_seconds: i64,
        status_class: ?[]const u8 = null,
        status_codes: ?[]const i64 = null,
    };

    pub const PromptCacheHitRate = struct {
        threshold: f64,
        @"type": []const u8 = "prompt_cache_hit_rate",
    };

    pub const RateLimitUtilization = struct {
        metric: []const u8,
        @"type": []const u8 = "rate_limit_utilization",
        consecutive_minutes: ?i64 = null,
        threshold: ?f64 = null,
    };

    pub const ServiceTierFallbackRate = struct {
        threshold: f64,
        @"type": []const u8 = "service_tier_fallback_rate",
        source_tier: ?[]const u8 = null,
    };

    pub const Filters = struct {
        models: ?[]const []const u8 = null,
        observability_tags: ?[]const []const u8 = null,
        project_ids: ?[]const []const u8 = null,
        service_tiers: ?[]const []const u8 = null,
    };

    pub const Notifications = struct {
        email: ?Root.AlertRuleCreateParams.Notifications.Email = null,
        webhook: ?Root.AlertRuleCreateParams.Notifications.Webhook = null,

        pub const Email = struct {
            addresses: ?[]const []const u8 = null,
            enabled: ?bool = null,
            org_owners: ?bool = null,
            project_owners: ?bool = null,
        };

        pub const Webhook = struct {
            enabled: ?bool = null,
        };
    };
};

pub const AlertRuleRetrieveParams = struct {
};

pub const AlertRuleUpdateParams = struct {
    /// Body param
    expected_version: i64,
    /// Body param: Update settings for the current condition type. To change the type,
    /// create a new alert rule.
    condition: ?Root.AlertRuleUpdateParams.Condition = null,
    /// Body param
    enabled: ?bool = null,
    /// Body param
    filters: ?Root.AlertRuleUpdateParams.Filters = null,
    /// Body param
    name: ?[]const u8 = null,
    /// Body param: Partially update notification settings. Omitted channels and fields
    /// retain their current values. An empty object resets both channels to disabled.
    notifications: ?Root.AlertRuleUpdateParams.Notifications = null,

    pub const Condition = struct {
        threshold: ?f64 = null,
        @"type": ?[]const u8 = null,
        /// Evaluation window in seconds. Must be 300, 900, or 1800 (5, 15, or 30 minutes).
        window_seconds: ?i64 = null,
        status_class: ?[]const u8 = null,
        status_codes: ?[]const i64 = null,
        metric: ?[]const u8 = null,
        consecutive_minutes: ?i64 = null,
        source_tier: ?[]const u8 = null,
    };

    pub const ErrorRate = struct {
        threshold: f64,
        @"type": []const u8 = "error_rate",
        /// Evaluation window in seconds. Must be 300, 900, or 1800 (5, 15, or 30 minutes).
        window_seconds: i64,
        status_class: ?[]const u8 = null,
        status_codes: ?[]const i64 = null,
    };

    pub const PromptCacheHitRate = struct {
        threshold: f64,
        @"type": []const u8 = "prompt_cache_hit_rate",
    };

    pub const RateLimitUtilization = struct {
        metric: []const u8,
        @"type": []const u8 = "rate_limit_utilization",
        consecutive_minutes: ?i64 = null,
        threshold: ?f64 = null,
    };

    pub const ServiceTierFallbackRate = struct {
        threshold: f64,
        @"type": []const u8 = "service_tier_fallback_rate",
        source_tier: ?[]const u8 = null,
    };

    pub const Filters = struct {
        models: ?[]const []const u8 = null,
        observability_tags: ?[]const []const u8 = null,
        project_ids: ?[]const []const u8 = null,
        service_tiers: ?[]const []const u8 = null,
    };

    /// Partially update notification settings. Omitted channels and fields retain their
    /// current values. An empty object resets both channels to disabled.
    pub const Notifications = struct {
        email: ?Root.AlertRuleUpdateParams.Notifications.Email = null,
        webhook: ?Root.AlertRuleUpdateParams.Notifications.Webhook = null,

        pub const Email = struct {
            addresses: ?[]const []const u8 = null,
            enabled: ?bool = null,
            org_owners: ?bool = null,
            project_owners: ?bool = null,
        };

        pub const Webhook = struct {
            enabled: ?bool = null,
        };
    };
};

pub const AlertRuleListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    enabled: ?bool = null,
    @"type": ?[]const u8 = null,
};

pub const AlertRuleDeleteParams = struct {
    /// Query param
    expected_version: i64,
};
