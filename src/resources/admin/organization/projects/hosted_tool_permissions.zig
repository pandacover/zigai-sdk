//! Generated from openai-node `src/resources/admin/organization/projects/hosted-tool-permissions.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const HostedToolPermissions = struct {
    client: *Client,

    /// Returns hosted tool permissions for a project.
    pub fn retrieve(self: HostedToolPermissions, project_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectHostedToolPermissions) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/hosted_tool_permissions", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ProjectHostedToolPermissions, .GET, path, null, o);
    }

    /// Updates hosted tool permissions for a project.
    pub fn update(self: HostedToolPermissions, project_id: []const u8, params: Root.HostedToolPermissionUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectHostedToolPermissions) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/hosted_tool_permissions", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectHostedToolPermissions, path, params, o);
    }
};

/// Represents hosted tool permissions for a project.
pub const ProjectHostedToolPermissions = struct {
    /// Permission state for a single hosted tool on a project.
    code_interpreter: Root.ProjectHostedToolPermissions.CodeInterpreter,
    /// Permission state for a single hosted tool on a project.
    file_search: Root.ProjectHostedToolPermissions.FileSearch,
    /// Permission state for a single hosted tool on a project.
    image_generation: Root.ProjectHostedToolPermissions.ImageGeneration,
    /// Permission state for a single hosted tool on a project.
    mcp: Root.ProjectHostedToolPermissions.Mcp,
    /// Permission state for a single hosted tool on a project.
    web_search: Root.ProjectHostedToolPermissions.WebSearch,

    /// Permission state for a single hosted tool on a project.
    pub const CodeInterpreter = struct {
        /// Whether the hosted tool is enabled for the project.
        enabled: bool,
    };

    /// Permission state for a single hosted tool on a project.
    pub const FileSearch = struct {
        /// Whether the hosted tool is enabled for the project.
        enabled: bool,
    };

    /// Permission state for a single hosted tool on a project.
    pub const ImageGeneration = struct {
        /// Whether the hosted tool is enabled for the project.
        enabled: bool,
    };

    /// Permission state for a single hosted tool on a project.
    pub const Mcp = struct {
        /// Whether the hosted tool is enabled for the project.
        enabled: bool,
    };

    /// Permission state for a single hosted tool on a project.
    pub const WebSearch = struct {
        /// Whether the hosted tool is enabled for the project.
        enabled: bool,
    };
};

pub const HostedToolPermissionUpdateParams = struct {
    /// The code interpreter permission update.
    code_interpreter: ?common.Nullable(Root.HostedToolPermissionUpdateParams.CodeInterpreter) = null,
    /// The file search permission update.
    file_search: ?common.Nullable(Root.HostedToolPermissionUpdateParams.FileSearch) = null,
    /// The image generation permission update.
    image_generation: ?common.Nullable(Root.HostedToolPermissionUpdateParams.ImageGeneration) = null,
    /// The MCP permission update.
    mcp: ?common.Nullable(Root.HostedToolPermissionUpdateParams.Mcp) = null,
    /// The web search permission update.
    web_search: ?common.Nullable(Root.HostedToolPermissionUpdateParams.WebSearch) = null,

    /// The code interpreter permission update.
    pub const CodeInterpreter = struct {
        /// Whether to enable the hosted tool for the project.
        enabled: bool,
    };

    /// The file search permission update.
    pub const FileSearch = struct {
        /// Whether to enable the hosted tool for the project.
        enabled: bool,
    };

    /// The image generation permission update.
    pub const ImageGeneration = struct {
        /// Whether to enable the hosted tool for the project.
        enabled: bool,
    };

    /// The MCP permission update.
    pub const Mcp = struct {
        /// Whether to enable the hosted tool for the project.
        enabled: bool,
    };

    /// The web search permission update.
    pub const WebSearch = struct {
        /// Whether to enable the hosted tool for the project.
        enabled: bool,
    };
};
