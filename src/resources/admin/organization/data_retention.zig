//! Generated from openai-node `src/resources/admin/organization/data-retention.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const DataRetention = struct {
    client: *Client,

    /// Retrieves organization data retention controls.
    pub fn retrieve(self: DataRetention, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationDataRetention) {
        const path = try self.client.gpa.dupe(u8, "/organization/data_retention");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.OrganizationDataRetention, .GET, path, null, o);
    }

    /// Updates organization data retention controls.
    pub fn update(self: DataRetention, params: Root.DataRetentionUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.OrganizationDataRetention) {
        const path = try self.client.gpa.dupe(u8, "/organization/data_retention");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.OrganizationDataRetention, path, params, o);
    }
};

/// Represents the organization's data retention control setting.
pub const OrganizationDataRetention = struct {
    /// The object type, which is always `organization.data_retention`.
    object: []const u8 = "organization.data_retention",
    /// The configured organization data retention type.
    @"type": []const u8,
};

pub const DataRetentionUpdateParams = struct {
    /// The desired organization data retention type.
    retention_type: []const u8,
};
