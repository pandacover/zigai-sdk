//! Generated from openai-node `src/resources/admin/organization/external-storage.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const ExternalStorage = struct {
    client: *Client,

    /// Register one customer-managed external storage configuration.
    pub fn create(self: ExternalStorage, params: Root.ExternalStorageCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ExternalStorageConfiguration) {
        const path = try self.client.gpa.dupe(u8, "/organization/external_storage");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.ExternalStorageConfiguration, path, params, o);
    }

    /// Get one customer-managed external storage configuration.
    pub fn retrieve(self: ExternalStorage, external_storage_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ExternalStorageConfiguration) {
        const path = try common.buildPath(self.client.gpa, "/organization/external_storage/{}", .{ external_storage_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ExternalStorageConfiguration, .GET, path, null, o);
    }

    pub fn list(self: ExternalStorage, params: Root.ExternalStorageListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.ExternalStorageConfiguration)) {
        const path = try self.client.gpa.dupe(u8, "/organization/external_storage");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.ExternalStorageConfiguration), .GET, full, null, o);
    }

    /// Disconnect a customer-managed external storage configuration. Removing the
    /// project's last configuration restores organization-default retention if
    /// customer-managed retention was active. Repeating a deletion also completes any
    /// interrupted retention update. Cloud storage is unchanged.
    pub fn delete(self: ExternalStorage, external_storage_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ExternalStorageDeleted) {
        const path = try common.buildPath(self.client.gpa, "/organization/external_storage/{}", .{ external_storage_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ExternalStorageDeleted, .DELETE, path, null, o);
    }

    /// Validate one customer-managed external storage configuration.
    pub fn validate(self: ExternalStorage, external_storage_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.ExternalStorageConfiguration) {
        const path = try common.buildPath(self.client.gpa, "/organization/external_storage/{}/validate", .{ external_storage_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.ExternalStorageConfiguration, .POST, path, null, o);
    }
};

pub const ExternalStorageConfigurationsPage = common.List(Root.ExternalStorageConfiguration);

pub const AwsExternalStorageProvider = struct {
    account_id: []const u8,
    bucket: []const u8,
    external_id: []const u8,
    region: []const u8,
    role_arn: []const u8,
    @"type": []const u8 = "aws",
};

pub const AzureExternalStorageProvider = struct {
    account_name: []const u8,
    container: []const u8,
    region: []const u8,
    resource_group: []const u8,
    subscription_id: []const u8,
    tenant_id: []const u8,
    @"type": []const u8 = "azure",
};

pub const ExternalStorageConfiguration = struct {
    id: []const u8,
    created_at: i64,
    geography: []const u8,
    object: []const u8 = "organization.external_storage",
    project_id: []const u8,
    provider: Root.ExternalStorageConfiguration.Provider,
    status: []const u8,

    pub const Provider = struct {
        account_id: ?[]const u8 = null,
        bucket: ?[]const u8 = null,
        external_id: ?[]const u8 = null,
        region: ?[]const u8 = null,
        role_arn: ?[]const u8 = null,
        @"type": ?[]const u8 = null,
        account_name: ?[]const u8 = null,
        container: ?[]const u8 = null,
        resource_group: ?[]const u8 = null,
        subscription_id: ?[]const u8 = null,
        tenant_id: ?[]const u8 = null,
        audience: ?[]const u8 = null,
        workload_identity_pool_id: ?[]const u8 = null,
        workload_identity_project_number: ?[]const u8 = null,
        workload_identity_provider_id: ?[]const u8 = null,
        tenancy_ocid: ?[]const u8 = null,
    };
};

pub const ExternalStorageDeleted = struct {
    id: []const u8,
    deleted: bool,
    object: []const u8 = "organization.external_storage.deleted",
};

pub const GcpExternalStorageProvider = struct {
    audience: []const u8,
    bucket: []const u8,
    region: []const u8,
    @"type": []const u8 = "gcp",
    workload_identity_pool_id: []const u8,
    workload_identity_project_number: []const u8,
    workload_identity_provider_id: []const u8,
};

pub const OciExternalStorageProvider = struct {
    bucket: []const u8,
    region: []const u8,
    tenancy_ocid: []const u8,
    @"type": []const u8 = "oci",
};

pub const ExternalStorageCreateParams = struct {
    project_id: []const u8,
    provider: Root.ExternalStorageCreateParams.Provider,

    pub const Provider = struct {
        bucket: ?[]const u8 = null,
        role_arn: ?[]const u8 = null,
        @"type": ?[]const u8 = null,
        account_name: ?[]const u8 = null,
        container: ?[]const u8 = null,
        resource_group: ?[]const u8 = null,
        subscription_id: ?[]const u8 = null,
        tenant_id: ?[]const u8 = null,
        workload_identity_pool_id: ?[]const u8 = null,
        workload_identity_project_number: ?[]const u8 = null,
        workload_identity_provider_id: ?[]const u8 = null,
        region: ?[]const u8 = null,
        tenancy_ocid: ?[]const u8 = null,
    };

    pub const Aws = struct {
        bucket: []const u8,
        role_arn: []const u8,
        @"type": []const u8 = "aws",
    };

    pub const Azure = struct {
        account_name: []const u8,
        container: []const u8,
        resource_group: []const u8,
        subscription_id: []const u8,
        tenant_id: []const u8,
        @"type": []const u8 = "azure",
    };

    pub const Gcp = struct {
        bucket: []const u8,
        @"type": []const u8 = "gcp",
        workload_identity_pool_id: []const u8,
        workload_identity_project_number: []const u8,
        workload_identity_provider_id: []const u8,
    };

    pub const Oci = struct {
        bucket: []const u8,
        region: []const u8,
        tenancy_ocid: []const u8,
        @"type": []const u8 = "oci",
    };
};

pub const ExternalStorageListParams = struct {
    /// Return external storage configurations after this ID.
    after: ?[]const u8 = null,
    order: ?[]const u8 = null,
    project_id: ?[]const u8 = null,
};
