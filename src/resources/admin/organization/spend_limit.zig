//! Generated from openai-node `src/resources/admin/organization/spend-limit.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const SpendLimit = struct {
    client: *Client,

    /// Get the organization's hard spend limit.
    pub fn retrieve(self: SpendLimit, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationSpendLimit) {
        const path = try self.client.gpa.dupe(u8, "/organization/spend_limit");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.OrganizationSpendLimit, .GET, path, null, o);
    }

    /// Create or replace the organization's hard spend limit.
    pub fn update(self: SpendLimit, params: Root.SpendLimitUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationSpendLimit) {
        const path = try self.client.gpa.dupe(u8, "/organization/spend_limit");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.OrganizationSpendLimit, path, params, o);
    }

    /// Delete the organization's hard spend limit.
    pub fn delete(self: SpendLimit, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationSpendLimitDeleted) {
        const path = try self.client.gpa.dupe(u8, "/organization/spend_limit");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.OrganizationSpendLimitDeleted, .DELETE, path, null, o);
    }
};

/// Represents a hard spend limit configured at the organization level.
pub const OrganizationSpendLimit = struct {
    /// The currency for the threshold amount. Currently, only `USD` is supported.
    currency: std.json.Value,
    /// The current enforcement state of the hard spend limit.
    enforcement: Root.OrganizationSpendLimit.Enforcement,
    /// The time interval for evaluating spend against the threshold. Currently, only
    /// `month` is supported.
    interval: std.json.Value,
    /// The object type, which is always `organization.spend_limit`.
    object: []const u8 = "organization.spend_limit",
    /// The hard spend limit amount, in cents.
    threshold_amount: f64,
    /// Email notifications sent when the hard spend limit is reached.
    notification_channel: ?Root.OrganizationSpendLimit.NotificationChannel = null,

    /// The current enforcement state of the hard spend limit.
    pub const Enforcement = struct {
        /// Whether the hard spend limit is currently enforcing.
        status: std.json.Value,
    };

    /// Email notifications sent when the hard spend limit is reached.
    pub const NotificationChannel = struct {
        recipients: []const []const u8,
        @"type": []const u8 = "email",
        subject_prefix: ?[]const u8 = null,
    };
};

/// Confirmation payload returned after deleting an organization hard spend limit.
pub const OrganizationSpendLimitDeleted = struct {
    /// Whether the hard spend limit was deleted.
    deleted: bool,
    /// The object type, which is always `organization.spend_limit.deleted`.
    object: []const u8 = "organization.spend_limit.deleted",
};

pub const SpendLimitUpdateParams = struct {
    /// The currency for the threshold amount. Currently, only `USD` is supported.
    currency: []const u8 = "USD",
    /// The time interval for evaluating spend against the threshold. Currently, only
    /// `month` is supported.
    interval: []const u8 = "month",
    /// The hard spend limit amount, in cents.
    threshold_amount: f64,
    /// Configure email notifications when the spend limit is reached. Leave this out to
    /// keep the current settings, or send null to reset to owner-only notifications.
    notification_channel: ?Root.SpendLimitUpdateParams.NotificationChannel = null,

    /// Configure email notifications when the spend limit is reached. Leave this out to
    /// keep the current settings, or send null to reset to owner-only notifications.
    pub const NotificationChannel = struct {
        @"type": []const u8 = "email",
        /// Additional email recipients. Omit to keep them unchanged; send [] to clear them.
        recipients: ?[]const []const u8 = null,
        /// Email subject prefix. Omit to keep it unchanged; send null or an empty string to
        /// clear it.
        subject_prefix: ?[]const u8 = null,
    };
};
