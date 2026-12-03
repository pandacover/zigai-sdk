//! Generated from openai-node `src/resources/admin/organization/workload-identity-providers/federation-rules.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const FederationRules = struct {
    client: *Client,

    /// Bind verified token attributes to an existing project service account.
    pub fn create(self: FederationRules, workload_identity_provider_id: []const u8, params: Root.FederationRuleCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.FederationRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/workload_identity_providers/{}/federation_rules", .{ workload_identity_provider_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.FederationRule, path, params, o);
    }

    /// Retrieve a federation rule owned by the authenticated organization and provider.
    pub fn retrieve(self: FederationRules, workload_identity_provider_id: []const u8, workload_identity_federation_rule_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.FederationRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/workload_identity_providers/{}/federation_rules/{}", .{ workload_identity_provider_id, workload_identity_federation_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.FederationRule, .GET, path, null, o);
    }

    /// Update supplied matcher, permission, metadata, or enabled fields.
    pub fn update(self: FederationRules, workload_identity_provider_id: []const u8, workload_identity_federation_rule_id: []const u8, params: Root.FederationRuleUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.FederationRule) {
        const path = try common.buildPath(self.client.gpa, "/organization/workload_identity_providers/{}/federation_rules/{}", .{ workload_identity_provider_id, workload_identity_federation_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.FederationRule, path, params, o);
    }

    pub fn list(self: FederationRules, workload_identity_provider_id: []const u8, params: Root.FederationRuleListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.FederationRule)) {
        const path = try common.buildPath(self.client.gpa, "/organization/workload_identity_providers/{}/federation_rules", .{ workload_identity_provider_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.FederationRule), .GET, full, null, o);
    }

    /// Delete a federation rule to a project service account.
    pub fn delete(self: FederationRules, workload_identity_provider_id: []const u8, workload_identity_federation_rule_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.FederationRuleDeleted) {
        const path = try common.buildPath(self.client.gpa, "/organization/workload_identity_providers/{}/federation_rules/{}", .{ workload_identity_provider_id, workload_identity_federation_rule_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.FederationRuleDeleted, .DELETE, path, null, o);
    }
};

pub const FederationRulesPage = common.List(Root.FederationRule);

pub const FederationRule = struct {
    id: []const u8,
    attribute_matchers: std.json.Value,
    created_at: i64,
    description: ?[]const u8 = null,
    enabled: bool,
    name: ?[]const u8 = null,
    object: []const u8 = "organization.workload_identity_federation_rule",
    permissions: Root.FederationRule.Permissions,
    project_id: []const u8,
    service_account_id: []const u8,
    updated_at: i64,
    workload_identity_provider_id: []const u8,

    pub const Permissions = struct {
        @"type": ?[]const u8 = null,
        scopes: ?[]const []const u8 = null,
    };

    pub const ServiceAccountDefault = struct {
        @"type": []const u8 = "service_account_default",
    };

    pub const Restricted = struct {
        scopes: []const []const u8,
        @"type": []const u8 = "restricted",
    };
};

pub const FederationRuleDeleted = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "organization.workload_identity_federation_rule.deleted",
};

pub const FederationRuleCreateParams = struct {
    attribute_matchers: std.json.Value,
    project_id: []const u8,
    service_account_id: []const u8,
    description: ?[]const u8 = null,
    enabled: ?bool = null,
    name: ?[]const u8 = null,
    permissions: ?Root.FederationRuleCreateParams.Permissions = null,

    pub const Permissions = union(enum) {
        service_account_default: Root.FederationRuleCreateParams.ServiceAccountDefault,
        restricted: Root.FederationRuleCreateParams.Restricted,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                inline else => |v| try jw.write(v),
            }
        }
    };

    pub const ServiceAccountDefault = struct {
        @"type": []const u8 = "service_account_default",
    };

    pub const Restricted = struct {
        scopes: []const []const u8,
        @"type": []const u8 = "restricted",
    };
};

pub const FederationRuleRetrieveParams = struct {
};

pub const FederationRuleUpdateParams = struct {
    /// Body param
    attribute_matchers: ?std.json.Value = null,
    /// Body param
    description: ?common.Nullable([]const u8) = null,
    /// Body param
    enabled: ?bool = null,
    /// Body param
    name: ?common.Nullable([]const u8) = null,
    /// Body param
    permissions: ?Root.FederationRuleUpdateParams.Permissions = null,

    pub const Permissions = union(enum) {
        default_permissions_param: Root.FederationRuleUpdateParams.DefaultPermissionsParam,
        restricted_permissions_param: Root.FederationRuleUpdateParams.RestrictedPermissionsParam,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                inline else => |v| try jw.write(v),
            }
        }
    };

    pub const DefaultPermissionsParam = struct {
        @"type": []const u8 = "service_account_default",
    };

    pub const RestrictedPermissionsParam = struct {
        scopes: []const []const u8,
        @"type": []const u8 = "restricted",
    };
};

pub const FederationRuleListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    order: ?[]const u8 = null,
    service_account_id: ?[]const u8 = null,
};

pub const FederationRuleDeleteParams = struct {
};
