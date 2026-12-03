//! Generated from openai-node `src/resources/admin/organization/projects/rate-limits.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const RateLimits = struct {
    client: *Client,

    pub fn listRateLimits(self: RateLimits, project_id: []const u8, params: Root.RateLimitListRateLimitsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.ProjectRateLimit)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/rate_limits", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.ProjectRateLimit), .GET, full, null, o);
    }

    /// Updates a project rate limit.
    pub fn updateRateLimit(self: RateLimits, project_id: []const u8, rate_limit_id: []const u8, params: Root.RateLimitUpdateRateLimitParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ProjectRateLimit) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/rate_limits/{}", .{ project_id, rate_limit_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ProjectRateLimit, path, params, o);
    }
};

pub const ProjectRateLimitsPage = common.List(Root.ProjectRateLimit);

/// Represents a project rate limit config.
pub const ProjectRateLimit = struct {
    /// The identifier, which can be referenced in API endpoints.
    id: []const u8,
    /// The maximum requests per minute.
    max_requests_per_1_minute: f64,
    /// The maximum tokens per minute.
    max_tokens_per_1_minute: f64,
    /// The model this rate limit applies to.
    model: []const u8,
    /// The object type, which is always `project.rate_limit`
    object: []const u8 = "project.rate_limit",
    /// The maximum batch input tokens per day. Only present for relevant models.
    batch_1_day_max_input_tokens: ?i64 = null,
    /// The maximum audio megabytes per minute. Only present for relevant models.
    max_audio_megabytes_per_1_minute: ?f64 = null,
    /// The maximum images per minute. Only present for relevant models.
    max_images_per_1_minute: ?f64 = null,
    /// The maximum requests per day. Only present for relevant models.
    max_requests_per_1_day: ?f64 = null,
};

pub const RateLimitListRateLimitsParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// A cursor for use in pagination. `before` is an object ID that defines your place
    /// in the list. For instance, if you make a list request and receive 100 objects,
    /// beginning with obj_foo, your subsequent call can include before=obj_foo in order
    /// to fetch the previous page of the list.
    before: ?[]const u8 = null,
};

pub const RateLimitUpdateRateLimitParams = struct {
    /// Body param: The maximum batch input tokens per day. Only relevant for certain
    /// models.
    batch_1_day_max_input_tokens: ?i64 = null,
    /// Body param: The maximum audio megabytes per minute. Only relevant for certain
    /// models.
    max_audio_megabytes_per_1_minute: ?f64 = null,
    /// Body param: The maximum images per minute. Only relevant for certain models.
    max_images_per_1_minute: ?f64 = null,
    /// Body param: The maximum requests per day. Only relevant for certain models.
    max_requests_per_1_day: ?f64 = null,
    /// Body param: The maximum requests per minute.
    max_requests_per_1_minute: ?f64 = null,
    /// Body param: The maximum tokens per minute.
    max_tokens_per_1_minute: ?f64 = null,
};
