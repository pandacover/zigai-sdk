//! Generated from openai-node `src/resources/admin/organization/health/alert-rules.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const AlertRules = struct {
    client: *Client,

    /// Create an organization-owned health alert rule.
    pub fn create(self: AlertRules, params: Root.AlertRuleCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.HealthAlertRule) {
        const path = "/organization/health/alert_rules";
        const o = common.adminAuth(opts);
        return self.client.post(Root.HealthAlertRule, path, params, o);
    }

    /// Retrieve the current configuration of an organization-owned health alert rule.
    pub fn retrieve(self: AlertRules, alert_rule_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.HealthAlertRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/health/alert_rules/{}", .{ alert_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.HealthAlertRule, .GET, path, null, o);
    }

    /// Update an organization-owned health alert rule using its current version.
    /// Omitted fields are preserved.
    pub fn update(self: AlertRules, alert_rule_id: []const u8, params: Root.AlertRuleUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.HealthAlertRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/health/alert_rules/{}", .{ alert_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.HealthAlertRule, path, params, o);
    }

    pub fn list(self: AlertRules, params: Root.AlertRuleListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.HealthAlertRule)) {
        const path = "/organization/health/alert_rules";
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.HealthAlertRule), .GET, full, null, o);
    }

    /// Delete an organization-owned health alert rule using its current version.
    pub fn delete(self: AlertRules, alert_rule_id: []const u8, params: Root.AlertRuleDeleteParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.DeletedHealthAlertRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/health/alert_rules/{}", .{ alert_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.DeletedHealthAlertRule, .DELETE, full, null, o);
    }
};

pub const HealthAlertRulesPage = common.List(Root.HealthAlertRule);

pub const DeletedHealthAlertRule = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "health.alert_rule.deleted",
};

pub const HealthAlertRule = struct {
    id: []const u8,
    condition: Root.HealthAlertRule.Condition,
    created_at: i64,
    enabled: bool,
    filters: Root.HealthAlertRule.Filters,
    name: []const u8,
    notifications: Root.HealthAlertRule.Notifications,
    object: []const u8 = "health.alert_rule",
    organization_id: []const u8,
    updated_at: i64,
    version: f64,

    pub const Condition = struct {
        status_class: ?[]const u8 = null,
        status_codes: ?[]const i64 = null,
        threshold: ?f64 = null,
        @"type": ?[]const u8 = null,
        window_seconds: ?f64 = null,
        consecutive_minutes: ?f64 = null,
        metric: ?[]const u8 = null,
        source_tier: ?[]const u8 = null,
    };

    pub const ErrorRate = struct {
        status_class: []const u8,
        status_codes: ?[]const i64 = null,
        threshold: f64,
        @"type": []const u8 = "error_rate",
        window_seconds: f64,
    };

    pub const PromptCacheHitRate = struct {
        threshold: f64,
        @"type": []const u8 = "prompt_cache_hit_rate",
    };

    pub const RateLimitUtilization = struct {
        consecutive_minutes: f64,
        metric: []const u8,
        threshold: f64,
        @"type": []const u8 = "rate_limit_utilization",
    };

    pub const ServiceTierFallbackRate = struct {
        source_tier: []const u8 = "fast",
        threshold: f64,
        @"type": []const u8 = "service_tier_fallback_rate",
    };

    pub const Filters = struct {
        models: []const []const u8,
        observability_tags: []const []const u8,
        project_ids: []const []const u8,
        service_tiers: []const []const u8,
    };

    pub const Notifications = struct {
        email: Root.HealthAlertRule.Notifications.Email,
        webhook: Root.HealthAlertRule.Notifications.Webhook,

        pub const Email = struct {
            addresses: []const []const u8,
            enabled: bool,
            org_owners: bool,
            project_owners: bool,
        };

        pub const Webhook = struct {
            enabled: bool,
        };
    };
};

pub const AlertRuleCreateParams = struct {
    condition: Root.AlertRuleCreateParams.Condition,
    name: []const u8,
    enabled: ?common.Nullable(bool) = null,
    filters: ?common.Nullable(Root.AlertRuleCreateParams.Filters) = null,
    notifications: ?common.Nullable(Root.AlertRuleCreateParams.Notifications) = null,

    pub const Condition = union(enum) {
        error_rate: Root.AlertRuleCreateParams.ErrorRate,
        prompt_cache_hit_rate: Root.AlertRuleCreateParams.PromptCacheHitRate,
        rate_limit_utilization: Root.AlertRuleCreateParams.RateLimitUtilization,
        service_tier_fallback_rate: Root.AlertRuleCreateParams.ServiceTierFallbackRate,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                inline else => |v| try jw.write(v),
            }
        }
    };

    pub const ErrorRate = struct {
        threshold: f64,
        @"type": []const u8 = "error_rate",
        /// Evaluation window in seconds. Must be 300, 900, or 1800 (5, 15, or 30 minutes).
        window_seconds: f64,
        status_class: ?[]const u8 = null,
        status_codes: ?common.Nullable([]const i64) = null,
    };

    pub const PromptCacheHitRate = struct {
        threshold: f64,
        @"type": []const u8 = "prompt_cache_hit_rate",
    };

    pub const RateLimitUtilization = struct {
        metric: []const u8,
        @"type": []const u8 = "rate_limit_utilization",
        consecutive_minutes: ?common.Nullable(f64) = null,
        threshold: ?common.Nullable(f64) = null,
    };

    pub const ServiceTierFallbackRate = struct {
        threshold: f64,
        @"type": []const u8 = "service_tier_fallback_rate",
        source_tier: ?common.Nullable([]const u8) = null,
    };

    pub const Filters = struct {
        models: ?common.Nullable([]const []const u8) = null,
        observability_tags: ?[]const []const u8 = null,
        project_ids: ?common.Nullable([]const []const u8) = null,
        service_tiers: ?common.Nullable([]const []const u8) = null,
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

pub const AlertRuleUpdateParams = struct {
    expected_version: f64,
    /// Update settings for the current condition type. To change the type, create a new
    /// alert rule.
    condition: ?Root.AlertRuleUpdateParams.Condition = null,
    enabled: ?bool = null,
    filters: ?Root.AlertRuleUpdateParams.Filters = null,
    name: ?[]const u8 = null,
    /// Partially update notification settings. Omitted channels and fields retain their
    /// current values. An empty object resets both channels to disabled.
    notifications: ?Root.AlertRuleUpdateParams.Notifications = null,

    pub const Condition = union(enum) {
        error_rate: Root.AlertRuleUpdateParams.ErrorRate,
        prompt_cache_hit_rate: Root.AlertRuleUpdateParams.PromptCacheHitRate,
        rate_limit_utilization: Root.AlertRuleUpdateParams.RateLimitUtilization,
        service_tier_fallback_rate: Root.AlertRuleUpdateParams.ServiceTierFallbackRate,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                inline else => |v| try jw.write(v),
            }
        }
    };

    pub const ErrorRate = struct {
        threshold: f64,
        @"type": []const u8 = "error_rate",
        /// Evaluation window in seconds. Must be 300, 900, or 1800 (5, 15, or 30 minutes).
        window_seconds: f64,
        status_class: ?[]const u8 = null,
        status_codes: ?common.Nullable([]const i64) = null,
    };

    pub const PromptCacheHitRate = struct {
        threshold: f64,
        @"type": []const u8 = "prompt_cache_hit_rate",
    };

    pub const RateLimitUtilization = struct {
        metric: []const u8,
        @"type": []const u8 = "rate_limit_utilization",
        consecutive_minutes: ?common.Nullable(f64) = null,
        threshold: ?common.Nullable(f64) = null,
    };

    pub const ServiceTierFallbackRate = struct {
        threshold: f64,
        @"type": []const u8 = "service_tier_fallback_rate",
        source_tier: ?common.Nullable([]const u8) = null,
    };

    pub const Filters = struct {
        models: ?common.Nullable([]const []const u8) = null,
        observability_tags: ?[]const []const u8 = null,
        project_ids: ?common.Nullable([]const []const u8) = null,
        service_tiers: ?common.Nullable([]const []const u8) = null,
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
    page: ?[]const u8 = null,
    limit: ?i64 = null,
    enabled: ?bool = null,
    @"type": ?[]const u8 = null,
};

pub const AlertRuleDeleteParams = struct {
    expected_version: f64,
};
