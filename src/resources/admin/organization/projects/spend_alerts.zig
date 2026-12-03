//! Generated from openai-node `src/resources/admin/organization/projects/spend-alerts.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const SpendAlerts = struct {
    client: *Client,

    /// Creates a project spend alert.
    pub fn create(self: SpendAlerts, project_id: []const u8, params: Root.SpendAlertCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectSpendAlert) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/spend_alerts", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectSpendAlert, path, params, o);
    }

    /// Retrieves a project spend alert.
    pub fn retrieve(self: SpendAlerts, project_id: []const u8, alert_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectSpendAlert) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/spend_alerts/{}", .{ project_id, alert_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectSpendAlert, .GET, path, null, o);
    }

    /// Updates a project spend alert.
    pub fn update(self: SpendAlerts, project_id: []const u8, alert_id: []const u8, params: Root.SpendAlertUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectSpendAlert) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/spend_alerts/{}", .{ project_id, alert_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectSpendAlert, path, params, o);
    }

    pub fn list(self: SpendAlerts, project_id: []const u8, params: Root.SpendAlertListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.ProjectSpendAlert)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/spend_alerts", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.ProjectSpendAlert), .GET, full, null, o);
    }

    /// Deletes a project spend alert.
    pub fn delete(self: SpendAlerts, project_id: []const u8, alert_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectSpendAlertDeleted) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/spend_alerts/{}", .{ project_id, alert_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectSpendAlertDeleted, .DELETE, path, null, o);
    }
};

pub const ProjectSpendAlertsPage = common.List(Root.ProjectSpendAlert);

/// Represents a spend alert configured at the project level.
pub const ProjectSpendAlert = struct {
    /// The identifier, which can be referenced in API endpoints.
    id: []const u8,
    /// The currency for the threshold amount.
    currency: []const u8 = "USD",
    /// The time interval for evaluating spend against the threshold.
    interval: []const u8 = "month",
    /// Email notification settings for a spend alert.
    notification_channel: Root.ProjectSpendAlert.NotificationChannel,
    /// The object type, which is always `project.spend_alert`.
    object: []const u8 = "project.spend_alert",
    /// The alert threshold amount, in cents.
    threshold_amount: f64,

    /// Email notification settings for a spend alert.
    pub const NotificationChannel = struct {
        /// Email addresses that receive the spend alert notification.
        recipients: []const []const u8,
        /// The notification channel type. Currently only `email` is supported.
        @"type": []const u8 = "email",
        /// Optional subject prefix for alert emails.
        subject_prefix: ?[]const u8 = null,
    };
};

/// Confirmation payload returned after deleting a project spend alert.
pub const ProjectSpendAlertDeleted = struct {
    /// The deleted spend alert ID.
    id: []const u8,
    /// Whether the spend alert was deleted.
    deleted: bool,
    /// Always `project.spend_alert.deleted`.
    object: []const u8 = "project.spend_alert.deleted",
};

pub const SpendAlertCreateParams = struct {
    /// The currency for the threshold amount.
    currency: []const u8 = "USD",
    /// The time interval for evaluating spend against the threshold.
    interval: []const u8 = "month",
    /// Email notification settings for a spend alert.
    notification_channel: Root.SpendAlertCreateParams.NotificationChannel,
    /// The alert threshold amount, in cents.
    threshold_amount: f64,

    /// Email notification settings for a spend alert.
    pub const NotificationChannel = struct {
        /// Email addresses that receive the spend alert notification.
        recipients: []const []const u8,
        /// The notification channel type. Currently only `email` is supported.
        @"type": []const u8 = "email",
        /// Optional subject prefix for alert emails.
        subject_prefix: ?common.Nullable([]const u8) = null,
    };
};

pub const SpendAlertRetrieveParams = struct {
};

pub const SpendAlertUpdateParams = struct {
    /// Body param: The currency for the threshold amount.
    currency: []const u8 = "USD",
    /// Body param: The time interval for evaluating spend against the threshold.
    interval: []const u8 = "month",
    /// Body param: Email notification settings for a spend alert.
    notification_channel: Root.SpendAlertUpdateParams.NotificationChannel,
    /// Body param: The alert threshold amount, in cents.
    threshold_amount: f64,

    /// Email notification settings for a spend alert.
    pub const NotificationChannel = struct {
        /// Email addresses that receive the spend alert notification.
        recipients: []const []const u8,
        /// The notification channel type. Currently only `email` is supported.
        @"type": []const u8 = "email",
        /// Optional subject prefix for alert emails.
        subject_prefix: ?common.Nullable([]const u8) = null,
    };
};

pub const SpendAlertListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Cursor for pagination. Provide the ID of the first spend alert from the previous
    /// response to fetch the previous page.
    before: ?[]const u8 = null,
    /// Sort order for the returned spend alerts.
    order: ?[]const u8 = null,
};

pub const SpendAlertDeleteParams = struct {
};
