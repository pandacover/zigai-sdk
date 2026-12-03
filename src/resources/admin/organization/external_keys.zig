//! Generated from openai-node `src/resources/admin/organization/external-keys.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const ExternalKeys = struct {
    client: *Client,

    /// Add an external key config for an organization
    pub fn create(self: ExternalKeys, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ExternalKey) {
        const path = try self.client.gpa.dupe(u8, "/organization/external_keys");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ExternalKey, .POST, path, null, o);
    }

    /// Retrieve a stored external key registration for the user's organization.
    pub fn retrieve(self: ExternalKeys, external_key_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ExternalKey) {
        const path = try common.buildPath(self.client.gpa, "/organization/external_keys/{}", .{ external_key_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ExternalKey, .GET, path, null, o);
    }

    pub fn list(self: ExternalKeys, params: Root.ExternalKeyListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.ExternalKey)) {
        const path = try self.client.gpa.dupe(u8, "/organization/external_keys");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.ExternalKey), .GET, full, null, o);
    }

    /// Delete an external key config for the user's organization
    pub fn delete(self: ExternalKeys, external_key_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ExternalKey) {
        const path = try common.buildPath(self.client.gpa, "/organization/external_keys/{}", .{ external_key_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ExternalKey, .DELETE, path, null, o);
    }

    /// Validate an external key config for the user's organization
    pub fn validate(self: ExternalKeys, external_key_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ExternalKeyValidateResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/external_keys/{}/validate", .{ external_key_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ExternalKeyValidateResponse, .POST, path, null, o);
    }
};

pub const ExternalKeysPage = common.List(Root.ExternalKey);

pub const ExternalKey = struct {
    id: []const u8,
    api_project_ids: []const []const u8,
    created_at: i64,
    name: []const u8,
    object: []const u8,
    @"type": []const u8,
    workspace_id: []const u8,
    audience: ?[]const u8 = null,
    external_id: ?[]const u8 = null,
    key_name: ?[]const u8 = null,
    key_ocid: ?[]const u8 = null,
    key_version: ?[]const u8 = null,
    key_version_ocid: ?[]const u8 = null,
    kms_arn: ?[]const u8 = null,
    kms_key_location: ?[]const u8 = null,
    kms_key_name: ?[]const u8 = null,
    kms_key_ring_name: ?[]const u8 = null,
    kms_key_version: ?[]const u8 = null,
    kms_project_id: ?[]const u8 = null,
    purpose: ?[]const u8 = null,
    region: ?[]const u8 = null,
    role_arn: ?[]const u8 = null,
    tenant_id: ?[]const u8 = null,
    vault_ocid: ?[]const u8 = null,
    vault_uri: ?[]const u8 = null,
    workload_identity_pool_id: ?[]const u8 = null,
    workload_identity_project_number: ?[]const u8 = null,
    workload_identity_provider_id: ?[]const u8 = null,
};

pub const ExternalKeyValidateResponse = struct {
    status: []const u8,
};

pub const ExternalKeyCreateParams = std.json.Value;

pub const ExternalKeyListParams = struct {
    after: ?[]const u8 = null,
    order: ?[]const u8 = null,
    /// Filter by key purpose. When omitted, returns keys of all purposes.
    purpose: ?[]const u8 = null,
};
