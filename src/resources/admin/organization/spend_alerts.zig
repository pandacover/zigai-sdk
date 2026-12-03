//! Generated from openai-node `src/resources/admin/organization/spend-alerts.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const SpendAlerts = struct {
    client: *Client,

    /// Creates an organization spend alert.
    pub fn create(self: SpendAlerts, params: Root.SpendAlertCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationSpendAlert) {
        const path = try self.client.gpa.dupe(u8, "/organization/spend_alerts");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.OrganizationSpendAlert, path, params, o);
    }

    /// Retrieves an organization spend alert.
    pub fn retrieve(self: SpendAlerts, alert_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationSpendAlert) {
        const path = try common.buildPath(self.client.gpa, "/organization/spend_alerts/{}", .{ alert_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.OrganizationSpendAlert, .GET, path, null, o);
    }

    /// Updates an organization spend alert.
    pub fn update(self: SpendAlerts, alert_id: []const u8, params: Root.SpendAlertUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationSpendAlert) {
        const path = try common.buildPath(self.client.gpa, "/organization/spend_alerts/{}", .{ alert_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.OrganizationSpendAlert, path, params, o);
    }

    pub fn list(self: SpendAlerts, params: Root.SpendAlertListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.OrganizationSpendAlert)) {
        const path = try self.client.gpa.dupe(u8, "/organization/spend_alerts");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.OrganizationSpendAlert), .GET, full, null, o);
    }

    /// Deletes an organization spend alert.
    pub fn delete(self: SpendAlerts, alert_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationSpendAlertDeleted) {
        const path = try common.buildPath(self.client.gpa, "/organization/spend_alerts/{}", .{ alert_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.OrganizationSpendAlertDeleted, .DELETE, path, null, o);
    }
};

pub const OrganizationSpendAlertsPage = common.List(Root.OrganizationSpendAlert);

/// Represents a spend alert configured at the organization level.
pub const OrganizationSpendAlert = struct {
    /// The identifier, which can be referenced in API endpoints.
    id: []const u8,
    /// The currency for the threshold amount.
    currency: []const u8 = "USD",
    /// The time interval for evaluating spend against the threshold.
    interval: []const u8 = "month",
    /// Email notification settings for a spend alert.
    notification_channel: Root.OrganizationSpendAlert.NotificationChannel,
    /// The object type, which is always `organization.spend_alert`.
    object: []const u8 = "organization.spend_alert",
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

/// Confirmation payload returned after deleting an organization spend alert.
pub const OrganizationSpendAlertDeleted = struct {
    /// The deleted spend alert ID.
    id: []const u8,
    /// Whether the spend alert was deleted.
    deleted: bool,
    /// Always `organization.spend_alert.deleted`.
    object: []const u8 = "organization.spend_alert.deleted",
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
        subject_prefix: ?[]const u8 = null,
    };
};

pub const SpendAlertUpdateParams = struct {
    /// The currency for the threshold amount.
    currency: []const u8 = "USD",
    /// The time interval for evaluating spend against the threshold.
    interval: []const u8 = "month",
    /// Email notification settings for a spend alert.
    notification_channel: Root.SpendAlertUpdateParams.NotificationChannel,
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

pub const SpendAlertListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Cursor for pagination. Provide the ID of the first spend alert from the previous
    /// response to fetch the previous page.
    before: ?[]const u8 = null,
    /// Sort order for the returned spend alerts.
    order: ?[]const u8 = null,
};
