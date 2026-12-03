//! Generated from openai-node `src/resources/admin/organization/projects/service-tier-settings.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const ServiceTierSettings = struct {
    client: *Client,

    /// Retrieve the configured default and enabled service tiers for a project.
    pub fn retrieve(self: ServiceTierSettings, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectServiceTierSettings) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/service_tier_settings", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectServiceTierSettings, .GET, path, null, o);
    }

    /// Update the default or enabled service tiers atomically. Supply at least one
    /// field. Omitted fields keep their current values.
    pub fn update(self: ServiceTierSettings, project_id: []const u8, params: Root.ServiceTierSettingUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectServiceTierSettings) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/service_tier_settings", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectServiceTierSettings, path, params, o);
    }
};

pub const ProjectOptionalServiceTier = []const u8;

pub const ProjectServiceTierSettings = struct {
    /// Default tier for requests that omit service_tier or use auto.
    default: []const u8,
    /// Additional service tiers enabled for this project. "all" includes future tiers.
    /// An empty array allows only Standard. Organization policy and eligibility still
    /// apply.
    enabled_tiers: std.json.Value,
    object: []const u8 = "project.service_tier_settings",
};

pub const ServiceTierSettingUpdateParams = struct {
    /// Default tier for requests that omit service_tier or use auto.
    default: ?[]const u8 = null,
    /// Additional service tiers enabled for this project. "all" includes future tiers.
    /// An empty array allows only Standard. Organization policy and eligibility still
    /// apply.
    enabled_tiers: ?std.json.Value = null,
};
