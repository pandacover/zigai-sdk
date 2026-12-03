//! Generated from openai-node `src/resources/skills/content.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../Client.zig");
const common = @import("../resource_util.zig");
const Root = @This();

pub const Content = struct {
    client: *Client,

    /// Download a skill zip bundle by its ID.
    pub fn retrieve(self: Content, skill_id: []const u8, opts: Client.RequestOptions) common.DownloadError![]u8 {
        const path = try common.buildPath(self.client.gpa, "/skills/{}/content", .{ skill_id });
        defer self.client.gpa.free(path);
        return common.getBytes(self.client, path, opts);
    }
};
