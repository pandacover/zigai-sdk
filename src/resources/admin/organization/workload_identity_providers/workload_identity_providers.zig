//! Generated from openai-node `src/resources/admin/organization/workload-identity-providers/workload-identity-providers.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();
const M_admin_organization_workload_identity_providers_federation_rules = @import("federation_rules.zig");

pub const WorkloadIdentityProviders = struct {
    client: *Client,

    pub fn federationRules(self: WorkloadIdentityProviders) M_admin_organization_workload_identity_providers_federation_rules.FederationRules {
        return .{ .client = self.client };
    }

    /// Register an OIDC provider for keyless project service-account authentication.
    pub fn create(self: WorkloadIdentityProviders, params: Root.WorkloadIdentityProviderCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.WorkloadIdentityProvider) {
        const path = "/organization/workload_identity_providers";
        const o = common.adminAuth(opts);
        return self.client.post(Root.WorkloadIdentityProvider, path, params, o);
    }

    /// Retrieve an OIDC provider in the authenticated organization.
    pub fn retrieve(self: WorkloadIdentityProviders, workload_identity_provider_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.WorkloadIdentityProvider) {
        const path = try common.buildPath(self.client.gpa, "/organization/workload_identity_providers/{}", .{ workload_identity_provider_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.WorkloadIdentityProvider, .GET, path, null, o);
    }

    /// Update supplied provider fields, preserving omitted fields.
    pub fn update(self: WorkloadIdentityProviders, workload_identity_provider_id: []const u8, params: Root.WorkloadIdentityProviderUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.WorkloadIdentityProvider) {
        const path = try common.buildPath(self.client.gpa, "/organization/workload_identity_providers/{}", .{ workload_identity_provider_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.WorkloadIdentityProvider, path, params, o);
    }

    pub fn list(self: WorkloadIdentityProviders, params: Root.WorkloadIdentityProviderListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.WorkloadIdentityProvider)) {
        const path = "/organization/workload_identity_providers";
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.WorkloadIdentityProvider), .GET, full, null, o);
    }

    /// Delete a provider after deleting all its federation rules.
    pub fn delete(self: WorkloadIdentityProviders, workload_identity_provider_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.WorkloadIdentityProviderDeleted) {
        const path = try common.buildPath(self.client.gpa, "/organization/workload_identity_providers/{}", .{ workload_identity_provider_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.WorkloadIdentityProviderDeleted, .DELETE, path, null, o);
    }
};

pub const WorkloadIdentityProvidersPage = common.List(Root.WorkloadIdentityProvider);

pub const WorkloadIdentityProvider = struct {
    id: []const u8,
    attribute_transformations: []const Root.WorkloadIdentityProvider.AttributeTransformation,
    audience: []const u8,
    created_at: i64,
    description: ?[]const u8 = null,
    enabled: bool,
    issuer: []const u8,
    name: []const u8,
    object: []const u8 = "organization.workload_identity_provider",
    @"type": []const u8 = "oidc",
    updated_at: i64,
    verification: Root.WorkloadIdentityProvider.Verification,

    pub const Verification = struct {
        discovery_url: ?[]const u8 = null,
        @"type": ?[]const u8 = null,
        jwks: ?std.json.Value = null,
    };

    pub const AttributeTransformation = struct {
        attribute: []const u8,
        expression: []const u8,
    };

    pub const Discovery = struct {
        discovery_url: ?[]const u8 = null,
        @"type": []const u8 = "discovery",
    };

    pub const UploadedJwks = struct {
        jwks: std.json.Value,
        @"type": []const u8 = "uploaded_jwks",
    };
};

pub const WorkloadIdentityProviderDeleted = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "organization.workload_identity_provider.deleted",
};

pub const WorkloadIdentityProviderCreateParams = struct {
    audience: []const u8,
    issuer: []const u8,
    name: []const u8,
    @"type": []const u8 = "oidc",
    attribute_transformations: ?[]const Root.WorkloadIdentityProviderCreateParams.AttributeTransformation = null,
    description: ?[]const u8 = null,
    enabled: ?bool = null,
    verification: ?Root.WorkloadIdentityProviderCreateParams.Verification = null,

    pub const Verification = union(enum) {
        discovery: Root.WorkloadIdentityProviderCreateParams.Discovery,
        uploaded_jwks: Root.WorkloadIdentityProviderCreateParams.UploadedJwks,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                inline else => |v| try jw.write(v),
            }
        }
    };

    pub const AttributeTransformation = struct {
        attribute: []const u8,
        expression: []const u8,
    };

    pub const Discovery = struct {
        discovery_url: common.Nullable([]const u8),
        @"type": []const u8 = "discovery",
    };

    pub const UploadedJwks = struct {
        jwks: std.json.Value,
        @"type": []const u8 = "uploaded_jwks",
    };
};

pub const WorkloadIdentityProviderUpdateParams = struct {
    attribute_transformations: ?[]const Root.WorkloadIdentityProviderUpdateParams.AttributeTransformation = null,
    audience: ?[]const u8 = null,
    description: ?common.Nullable([]const u8) = null,
    enabled: ?bool = null,
    issuer: ?[]const u8 = null,
    name: ?[]const u8 = null,
    verification: ?Root.WorkloadIdentityProviderUpdateParams.Verification = null,

    pub const Verification = union(enum) {
        discovery_verification_param: Root.WorkloadIdentityProviderUpdateParams.DiscoveryVerificationParam,
        uploaded_jwks_verification_param: Root.WorkloadIdentityProviderUpdateParams.UploadedJwksVerificationParam,

        pub fn jsonStringify(self: @This(), jw: anytype) !void {
            switch (self) {
                inline else => |v| try jw.write(v),
            }
        }
    };

    pub const AttributeTransformation = struct {
        attribute: []const u8,
        expression: []const u8,
    };

    pub const DiscoveryVerificationParam = struct {
        discovery_url: common.Nullable([]const u8),
        @"type": []const u8 = "discovery",
    };

    pub const UploadedJwksVerificationParam = struct {
        jwks: std.json.Value,
        @"type": []const u8 = "uploaded_jwks",
    };
};

pub const WorkloadIdentityProviderListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    order: ?[]const u8 = null,
};
