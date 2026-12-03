//! Generated from openai-node `src/resources/safety/safety.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../Client.zig");
const common = @import("../resource_util.zig");
const Root = @This();
const M_safety_alerts = @import("alerts.zig");
const M_safety_cases = @import("cases.zig");

pub const Safety = struct {
    client: *Client,

    pub fn cases(self: Safety) M_safety_cases.Cases {
        return .{ .client = self.client };
    }

    pub fn alerts(self: Safety) M_safety_alerts.Alerts {
        return .{ .client = self.client };
    }
};
