//! Generated from openai-node `src/resources/skills/versions/versions.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();
const M_skills_versions_content = @import("content.zig");

pub const Versions = struct {
    client: *Client,

    pub fn content(self: Versions) M_skills_versions_content.Content {
        return .{ .client = self.client };
    }

    /// Create a new immutable skill version.
    pub fn create(self: Versions, skill_id: []const u8, params: Root.VersionCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.SkillVersion) {
        const path = try common.buildPath(self.client.gpa, "/skills/{}/versions", .{ skill_id });
        defer self.client.gpa.free(path);
        return common.postMultipart(Root.SkillVersion, self.client, path, params, opts);
    }

    /// Get a specific skill version.
    pub fn retrieve(self: Versions, skill_id: []const u8, version: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.SkillVersion) {
        const path = try common.buildPath(self.client.gpa, "/skills/{}/versions/{}", .{ skill_id, version });
        defer self.client.gpa.free(path);
        return self.client.request(Root.SkillVersion, .GET, path, null, opts);
    }

    pub fn list(self: Versions, skill_id: []const u8, params: Root.VersionListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.SkillVersion)) {
        const path = try common.buildPath(self.client.gpa, "/skills/{}/versions", .{ skill_id });
        defer self.client.gpa.free(path);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.SkillVersion), .GET, full, null, opts);
    }

    /// Delete a skill version.
    pub fn delete(self: Versions, skill_id: []const u8, version: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.DeletedSkillVersion) {
        const path = try common.buildPath(self.client.gpa, "/skills/{}/versions/{}", .{ skill_id, version });
        defer self.client.gpa.free(path);
        return self.client.request(Root.DeletedSkillVersion, .DELETE, path, null, opts);
    }
};

pub const SkillVersionsPage = common.List(Root.SkillVersion);

pub const DeletedSkillVersion = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "skill.version.deleted",
    /// The deleted skill version.
    version: []const u8,
};

pub const SkillVersion = struct {
    /// Unique identifier for the skill version.
    id: []const u8,
    /// Unix timestamp (seconds) for when the version was created.
    created_at: i64,
    /// Description of the skill version.
    description: []const u8,
    /// Name of the skill version.
    name: []const u8,
    /// The object type, which is `skill.version`.
    object: []const u8 = "skill.version",
    /// Identifier of the skill for this version.
    skill_id: []const u8,
    /// Version number for this skill.
    version: []const u8,
};

pub const SkillVersionList = struct {
    /// A list of items
    data: []const Root.SkillVersion,
    /// The ID of the first item in the list.
    first_id: ?[]const u8 = null,
    /// Whether there are more items available.
    has_more: bool,
    /// The ID of the last item in the list.
    last_id: ?[]const u8 = null,
    /// The type of object returned, must be `list`.
    object: []const u8 = "list",
};

pub const VersionCreateParams = struct {
    /// Whether to set this version as the default.
    default: ?bool = null,
    /// Skill files to upload (directory upload) or a single zip file.
    files: ?[]const common.File = null,
};

pub const VersionRetrieveParams = struct {
};

pub const VersionListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Sort order of results by version number.
    order: ?[]const u8 = null,
};

pub const VersionDeleteParams = struct {
};
