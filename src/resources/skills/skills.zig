//! Generated from openai-node `src/resources/skills/skills.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../Client.zig");
const common = @import("../resource_util.zig");
const Root = @This();
const M_skills_content = @import("content.zig");
const M_skills_versions_versions = @import("versions/versions.zig");

pub const Skills = struct {
    client: *Client,

    pub fn content(self: Skills) M_skills_content.Content {
        return .{ .client = self.client };
    }

    pub fn versions(self: Skills) M_skills_versions_versions.Versions {
        return .{ .client = self.client };
    }

    /// Create a new skill.
    pub fn create(self: Skills, params: Root.SkillCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Skill) {
        const path = try self.client.gpa.dupe(u8, "/skills");
        defer self.client.gpa.free(path);
        return common.postMultipart(Root.Skill, self.client, path, params, opts);
    }

    /// Get a skill by its ID.
    pub fn retrieve(self: Skills, skill_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Skill) {
        const path = try common.buildPath(self.client.gpa, "/skills/{}", .{ skill_id });
        defer self.client.gpa.free(path);
        return self.client.request(Root.Skill, .GET, path, null, opts);
    }

    /// Update the default version pointer for a skill.
    pub fn update(self: Skills, skill_id: []const u8, params: Root.SkillUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Skill) {
        const path = try common.buildPath(self.client.gpa, "/skills/{}", .{ skill_id });
        defer self.client.gpa.free(path);
        return self.client.post(Root.Skill, path, params, opts);
    }

    pub fn list(self: Skills, params: Root.SkillListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.Skill)) {
        const path = try self.client.gpa.dupe(u8, "/skills");
        defer self.client.gpa.free(path);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.Skill), .GET, full, null, opts);
    }

    /// Delete a skill by its ID.
    pub fn delete(self: Skills, skill_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.DeletedSkill) {
        const path = try common.buildPath(self.client.gpa, "/skills/{}", .{ skill_id });
        defer self.client.gpa.free(path);
        return self.client.request(Root.DeletedSkill, .DELETE, path, null, opts);
    }
};

pub const SkillsPage = common.List(Root.Skill);

pub const DeletedSkill = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "skill.deleted",
};

pub const Skill = struct {
    /// Unique identifier for the skill.
    id: []const u8,
    /// Unix timestamp (seconds) for when the skill was created.
    created_at: i64,
    /// Default version for the skill.
    default_version: []const u8,
    /// Description of the skill.
    description: []const u8,
    /// Latest version for the skill.
    latest_version: []const u8,
    /// Name of the skill.
    name: []const u8,
    /// The object type, which is `skill`.
    object: []const u8 = "skill",
};

pub const SkillList = struct {
    /// A list of items
    data: []const Root.Skill,
    /// The ID of the first item in the list.
    first_id: ?[]const u8 = null,
    /// Whether there are more items available.
    has_more: bool,
    /// The ID of the last item in the list.
    last_id: ?[]const u8 = null,
    /// The type of object returned, must be `list`.
    object: []const u8 = "list",
};

pub const SkillCreateParams = struct {
    /// Skill files to upload (directory upload) or a single zip file.
    files: ?[]const common.File = null,
};

pub const SkillUpdateParams = struct {
    /// The skill version number to set as default.
    default_version: []const u8,
};

pub const SkillListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Sort order of results by timestamp. Use `asc` for ascending order or `desc` for
    /// descending order.
    order: ?[]const u8 = null,
};
