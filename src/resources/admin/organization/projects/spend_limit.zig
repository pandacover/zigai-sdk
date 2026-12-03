//! Generated from openai-node `src/resources/admin/organization/projects/spend-limit.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const SpendLimit = struct {
    client: *Client,

    /// Get a project's hard spend limit.
    pub fn retrieve(self: SpendLimit, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectSpendLimit) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/spend_limit", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectSpendLimit, .GET, path, null, o);
    }

    /// Create or replace a project's hard spend limit.
    pub fn update(self: SpendLimit, project_id: []const u8, params: Root.SpendLimitUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectSpendLimit) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/spend_limit", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectSpendLimit, path, params, o);
    }

    /// Delete a project's hard spend limit.
    pub fn delete(self: SpendLimit, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectSpendLimitDeleted) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/spend_limit", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectSpendLimitDeleted, .DELETE, path, null, o);
    }
};

/// Represents a hard spend limit configured at the project level.
pub const ProjectSpendLimit = struct {
    /// The currency for the threshold amount. Currently, only `USD` is supported.
    currency: std.json.Value,
    /// The current enforcement state of the hard spend limit.
    enforcement: Root.ProjectSpendLimit.Enforcement,
    /// The time interval for evaluating spend against the threshold. Currently, only
    /// `month` is supported.
    interval: std.json.Value,
    /// The object type, which is always `project.spend_limit`.
    object: []const u8 = "project.spend_limit",
    /// The hard spend limit amount, in cents.
    threshold_amount: f64,
    /// Email notifications sent when the hard spend limit is reached.
    notification_channel: ?Root.ProjectSpendLimit.NotificationChannel = null,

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

/// Confirmation payload returned after deleting a project hard spend limit.
pub const ProjectSpendLimitDeleted = struct {
    /// Whether the hard spend limit was deleted.
    deleted: bool,
    /// The object type, which is always `project.spend_limit.deleted`.
    object: []const u8 = "project.spend_limit.deleted",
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
    notification_channel: ?common.Nullable(Root.SpendLimitUpdateParams.NotificationChannel) = null,

    /// Configure email notifications when the spend limit is reached. Leave this out to
    /// keep the current settings, or send null to reset to owner-only notifications.
    pub const NotificationChannel = struct {
        @"type": []const u8 = "email",
        /// Additional email recipients. Omit to keep them unchanged; send [] to clear them.
        recipients: ?[]const []const u8 = null,
        /// Email subject prefix. Omit to keep it unchanged; send null or an empty string to
        /// clear it.
        subject_prefix: ?common.Nullable([]const u8) = null,
    };
};
