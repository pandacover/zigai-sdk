//! Generated from openai-node `src/resources/admin/organization/projects/health/alerts.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../../Client.zig");
const common = @import("../../../../resource_util.zig");
const Root = @This();
const M_admin_organization_health_alerts = @import("../../health/alerts.zig");

pub const Alerts = struct {
    client: *Client,

    /// Retrieve a retained notification owned by this project using an organization
    /// Admin API key.
    pub fn retrieve(self: Alerts, project_id: []const u8, alert_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(M_admin_organization_health_alerts.HealthAlert) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/health/alerts/{}", .{ project_id, alert_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(M_admin_organization_health_alerts.HealthAlert, .GET, path, null, o);
    }
};

pub const AlertRetrieveParams = struct {
};
