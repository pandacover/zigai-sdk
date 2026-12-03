//! Generated from openai-node `src/resources/admin/organization/health/alerts.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const Alerts = struct {
    client: *Client,

    /// Retrieve an immutable trigger or recovery snapshot, retained for 30 days.
    pub fn retrieve(self: Alerts, alert_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.HealthAlert) {
        const path = try common.buildPath(self.client.gpa, "/organization/health/alerts/{}", .{ alert_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.HealthAlert, .GET, path, null, o);
    }
};

pub const HealthAlert = struct {
    id: []const u8,
    alert_rule_id: []const u8,
    /// Initial notification persistence, in Unix seconds.
    created_at: i64,
    dimensions: Root.HealthAlert.Dimensions,
    measurement: Root.HealthAlert.Measurement,
    object: []const u8,
    /// Evaluated transition time, in Unix seconds.
    occurred_at: i64,
    @"type": []const u8,
    window: Root.HealthAlert.Window,
    /// Present only on legacy notifications.
    group_by: ?[]const []const u8 = null,

    pub const Measurement = struct {
        /// Requests with dimensions.http_status for per-status rules; all 5xx errors for
        /// legacy aggregate snapshots.
        error_count: ?i64 = null,
        /// All matching requests, including successes and other HTTP statuses.
        request_count: ?i64 = null,
        threshold: ?f64 = null,
        @"type": ?[]const u8 = null,
        value: ?f64 = null,
        cached_input_token_count: ?i64 = null,
        input_token_count: ?i64 = null,
        /// Configured consecutive breaching minutes required to trigger.
        consecutive_minutes: ?i64 = null,
        metric: ?[]const u8 = null,
        /// Enforced quota scope, which can be shared by multiple models.
        rate_limit_scope: ?[]const u8 = null,
        /// Eligible routing attempts in the evaluated window.
        eligible_attempt_count: ?i64 = null,
        /// Eligible attempts downgraded to standard due to capacity.
        fallback_count: ?i64 = null,
        /// Effective requested service tier.
        source_tier: ?[]const u8 = null,
    };

    pub const Dimensions = struct {
        model: ?[]const u8 = null,
        project_id: ?[]const u8 = null,
        service_tier: ?[]const u8 = null,
        /// Independently evaluated 4xx or 5xx code. Omitted for legacy aggregate snapshots
        /// and other alert types.
        http_status: ?i64 = null,
        observability_tag: ?[]const u8 = null,
    };

    pub const ErrorRate = struct {
        /// Requests with dimensions.http_status for per-status rules; all 5xx errors for
        /// legacy aggregate snapshots.
        error_count: i64,
        /// All matching requests, including successes and other HTTP statuses.
        request_count: i64,
        threshold: f64,
        @"type": []const u8 = "error_rate",
        value: f64,
    };

    pub const PromptCacheHitRate = struct {
        cached_input_token_count: i64,
        input_token_count: i64,
        threshold: f64,
        @"type": []const u8 = "prompt_cache_hit_rate",
        value: f64,
    };

    pub const RateLimitUtilization = struct {
        /// Configured consecutive breaching minutes required to trigger.
        consecutive_minutes: i64,
        metric: []const u8,
        /// Enforced quota scope, which can be shared by multiple models.
        rate_limit_scope: []const u8,
        threshold: f64,
        @"type": []const u8 = "rate_limit_utilization",
        /// Peak utilization of the enforced bucket in the evaluated minute.
        value: f64,
    };

    pub const ServiceTierFallbackRate = struct {
        /// Eligible routing attempts in the evaluated window.
        eligible_attempt_count: i64,
        /// Eligible attempts downgraded to standard due to capacity.
        fallback_count: i64,
        /// Effective requested service tier.
        source_tier: []const u8 = "fast",
        threshold: f64,
        @"type": []const u8 = "service_tier_fallback_rate",
        /// Fallback count divided by eligible attempt count.
        value: f64,
    };

    pub const Window = struct {
        /// Exclusive window end, in Unix seconds.
        ended_at: i64,
        /// Inclusive window start, in Unix seconds.
        started_at: i64,
    };
};
