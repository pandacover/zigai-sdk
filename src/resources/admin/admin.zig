//! Generated from openai-node `src/resources/admin/admin.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../Client.zig");
const common = @import("../resource_util.zig");
const Root = @This();
const M_admin_organization_organization = @import("organization/organization.zig");

pub const Admin = struct {
    client: *Client,

    pub fn organization(self: Admin) M_admin_organization_organization.Organization {
        return .{ .client = self.client };
    }
};
