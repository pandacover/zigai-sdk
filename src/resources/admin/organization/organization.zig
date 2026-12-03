//! Generated from openai-node `src/resources/admin/organization/organization.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();
const M_admin_organization_admin_api_keys = @import("admin_api_keys.zig");
const M_admin_organization_audit_logs = @import("audit_logs.zig");
const M_admin_organization_certificates = @import("certificates.zig");
const M_admin_organization_data_retention = @import("data_retention.zig");
const M_admin_organization_external_keys = @import("external_keys.zig");
const M_admin_organization_external_storage = @import("external_storage.zig");
const M_admin_organization_groups_groups = @import("groups/groups.zig");
const M_admin_organization_health_health = @import("health/health.zig");
const M_admin_organization_invites = @import("invites.zig");
const M_admin_organization_projects_projects = @import("projects/projects.zig");
const M_admin_organization_roles = @import("roles.zig");
const M_admin_organization_spend_alerts = @import("spend_alerts.zig");
const M_admin_organization_spend_limit = @import("spend_limit.zig");
const M_admin_organization_usage = @import("usage.zig");
const M_admin_organization_users_users = @import("users/users.zig");

pub const Organization = struct {
    client: *Client,

    pub fn auditLogs(self: Organization) M_admin_organization_audit_logs.AuditLogs {
        return .{ .client = self.client };
    }

    pub fn adminAPIKeys(self: Organization) M_admin_organization_admin_api_keys.AdminAPIKeys {
        return .{ .client = self.client };
    }

    pub fn usage(self: Organization) M_admin_organization_usage.Usage {
        return .{ .client = self.client };
    }

    pub fn invites(self: Organization) M_admin_organization_invites.Invites {
        return .{ .client = self.client };
    }

    pub fn users(self: Organization) M_admin_organization_users_users.Users {
        return .{ .client = self.client };
    }

    pub fn groups(self: Organization) M_admin_organization_groups_groups.Groups {
        return .{ .client = self.client };
    }

    pub fn roles(self: Organization) M_admin_organization_roles.Roles {
        return .{ .client = self.client };
    }

    pub fn dataRetention(self: Organization) M_admin_organization_data_retention.DataRetention {
        return .{ .client = self.client };
    }

    pub fn externalKeys(self: Organization) M_admin_organization_external_keys.ExternalKeys {
        return .{ .client = self.client };
    }

    pub fn externalStorage(self: Organization) M_admin_organization_external_storage.ExternalStorage {
        return .{ .client = self.client };
    }

    pub fn spendLimit(self: Organization) M_admin_organization_spend_limit.SpendLimit {
        return .{ .client = self.client };
    }

    pub fn spendAlerts(self: Organization) M_admin_organization_spend_alerts.SpendAlerts {
        return .{ .client = self.client };
    }

    pub fn certificates(self: Organization) M_admin_organization_certificates.Certificates {
        return .{ .client = self.client };
    }

    pub fn projects(self: Organization) M_admin_organization_projects_projects.Projects {
        return .{ .client = self.client };
    }

    pub fn health(self: Organization) M_admin_organization_health_health.Health {
        return .{ .client = self.client };
    }
};
