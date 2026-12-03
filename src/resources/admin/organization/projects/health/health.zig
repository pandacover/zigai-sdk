//! Generated from openai-node `src/resources/admin/organization/projects/health/health.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../../Client.zig");
const common = @import("../../../../resource_util.zig");
const Root = @This();
const M_admin_organization_projects_health_alert_rules = @import("alert_rules.zig");
const M_admin_organization_projects_health_alerts = @import("alerts.zig");

pub const Health = struct {
    client: *Client,

    pub fn alerts(self: Health) M_admin_organization_projects_health_alerts.Alerts {
        return .{ .client = self.client };
    }

    pub fn alertRules(self: Health) M_admin_organization_projects_health_alert_rules.AlertRules {
        return .{ .client = self.client };
    }
};
