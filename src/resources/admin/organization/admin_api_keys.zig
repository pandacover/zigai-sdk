//! Generated from openai-node `src/resources/admin/organization/admin-api-keys.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const AdminAPIKeys = struct {
    client: *Client,

    /// Create an organization admin API key
    pub fn create(self: AdminAPIKeys, params: Root.AdminAPIKeyCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.AdminAPIKeyCreateResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/admin_api_keys");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.AdminAPIKeyCreateResponse, path, params, o);
    }

    /// Retrieve a single organization API key
    pub fn retrieve(self: AdminAPIKeys, key_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.AdminAPIKey) {
        const path = try common.buildPath(self.client.gpa, "/organization/admin_api_keys/{}", .{ key_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.AdminAPIKey, .GET, path, null, o);
    }

    pub fn list(self: AdminAPIKeys, params: Root.AdminAPIKeyListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.AdminAPIKey)) {
        const path = try self.client.gpa.dupe(u8, "/organization/admin_api_keys");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.AdminAPIKey), .GET, full, null, o);
    }

    /// Delete an organization admin API key
    pub fn delete(self: AdminAPIKeys, key_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.AdminAPIKeyDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/admin_api_keys/{}", .{ key_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.AdminAPIKeyDeleteResponse, .DELETE, path, null, o);
    }
};

pub const AdminAPIKeysPage = common.List(Root.AdminAPIKey);

/// Represents an individual Admin API key in an org.
pub const AdminAPIKey = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The Unix timestamp (in seconds) of when the API key was created
    created_at: i64,
    /// The Unix timestamp (in seconds) of when the API key expires
    expires_at: ?i64 = null,
    /// The object type, which is always `organization.admin_api_key`
    object: []const u8 = "organization.admin_api_key",
    owner: Root.AdminAPIKey.Owner,
    /// The redacted value of the API key
    redacted_value: []const u8,
    /// The Unix timestamp (in seconds) of when the API key was last used
    last_used_at: ?i64 = null,
    /// The name of the API key
    name: ?[]const u8 = null,

    pub const Owner = struct {
        /// The identifier, which can be referenced in API endpoints
        id: ?[]const u8 = null,
        /// The Unix timestamp (in seconds) of when the user was created
        created_at: ?i64 = null,
        /// The name of the user
        name: ?[]const u8 = null,
        /// The object type, which is always organization.user
        object: ?[]const u8 = null,
        /// Always `owner`
        role: ?[]const u8 = null,
        /// Always `user`
        @"type": ?[]const u8 = null,
    };
};

/// Represents an individual Admin API key in an org.
pub const AdminAPIKeyCreateResponse = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// The Unix timestamp (in seconds) of when the API key was created
    created_at: i64,
    /// The Unix timestamp (in seconds) of when the API key expires
    expires_at: ?i64 = null,
    /// The object type, which is always `organization.admin_api_key`
    object: []const u8 = "organization.admin_api_key",
    owner: Root.AdminAPIKey.Owner,
    /// The redacted value of the API key
    redacted_value: []const u8,
    /// The Unix timestamp (in seconds) of when the API key was last used
    last_used_at: ?i64 = null,
    /// The name of the API key
    name: ?[]const u8 = null,
    /// The value of the API key. Only shown on create.
    value: []const u8,
};

pub const AdminAPIKeyDeleteResponse = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "organization.admin_api_key.deleted",
};

pub const AdminAPIKeyCreateParams = struct {
    name: []const u8,
    /// The number of seconds until the API key expires. Omit this field for a key that
    /// does not expire.
    expires_in_seconds: ?i64 = null,
};

pub const AdminAPIKeyListParams = struct {
    /// Return keys with IDs that come after this ID in the pagination order.
    after: ?[]const u8 = null,
    /// Order results by creation time, ascending or descending.
    order: ?[]const u8 = null,
};
