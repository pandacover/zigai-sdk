//! Generated from openai-node `src/resources/admin/organization/projects/certificates.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../../Client.zig");
const common = @import("../../../resource_util.zig");
const Root = @This();

pub const Certificates = struct {
    client: *Client,

    pub fn list(self: Certificates, project_id: []const u8, params: Root.CertificateListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.CertificateListResponse)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/certificates", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.CertificateListResponse), .GET, full, null, o);
    }

    /// Activate certificates at the project level.
    ///
    /// You can atomically and idempotently activate up to 10 certificates at a time.
    pub fn activate(self: Certificates, project_id: []const u8, params: Root.CertificateActivateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.CertificateActivateResponse)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/certificates/activate", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(common.List(Root.CertificateActivateResponse), path, params, o);
    }

    /// Deactivate certificates at the project level. You can atomically and
    /// idempotently deactivate up to 10 certificates at a time.
    pub fn deactivate(self: Certificates, project_id: []const u8, params: Root.CertificateDeactivateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.CertificateDeactivateResponse)) {
        const path = try common.buildPath(self.client.gpa, "/organization/projects/{}/certificates/deactivate", .{ project_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(common.List(Root.CertificateDeactivateResponse), path, params, o);
    }
};

pub const CertificateListResponsesPage = common.List(Root.CertificateListResponse);

pub const CertificateActivateResponsesPage = common.List(Root.CertificateActivateResponse);

pub const CertificateDeactivateResponsesPage = common.List(Root.CertificateDeactivateResponse);

/// Represents an individual certificate configured at the project level.
pub const CertificateListResponse = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// Whether the certificate is currently active at the project level.
    active: bool,
    certificate_details: Root.CertificateListResponse.CertificateDetails,
    /// The Unix timestamp (in seconds) of when the certificate was uploaded.
    created_at: i64,
    /// The name of the certificate.
    name: ?[]const u8 = null,
    /// The object type, which is always `organization.project.certificate`.
    object: []const u8 = "organization.project.certificate",

    pub const CertificateDetails = struct {
        /// The Unix timestamp (in seconds) of when the certificate expires.
        expires_at: ?i64 = null,
        /// The Unix timestamp (in seconds) of when the certificate becomes valid.
        valid_at: ?i64 = null,
    };
};

/// Represents an individual certificate configured at the project level.
pub const CertificateActivateResponse = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// Whether the certificate is currently active at the project level.
    active: bool,
    certificate_details: Root.CertificateActivateResponse.CertificateDetails,
    /// The Unix timestamp (in seconds) of when the certificate was uploaded.
    created_at: i64,
    /// The name of the certificate.
    name: ?[]const u8 = null,
    /// The object type, which is always `organization.project.certificate`.
    object: []const u8 = "organization.project.certificate",

    pub const CertificateDetails = struct {
        /// The Unix timestamp (in seconds) of when the certificate expires.
        expires_at: ?i64 = null,
        /// The Unix timestamp (in seconds) of when the certificate becomes valid.
        valid_at: ?i64 = null,
    };
};

/// Represents an individual certificate configured at the project level.
pub const CertificateDeactivateResponse = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// Whether the certificate is currently active at the project level.
    active: bool,
    certificate_details: Root.CertificateDeactivateResponse.CertificateDetails,
    /// The Unix timestamp (in seconds) of when the certificate was uploaded.
    created_at: i64,
    /// The name of the certificate.
    name: ?[]const u8 = null,
    /// The object type, which is always `organization.project.certificate`.
    object: []const u8 = "organization.project.certificate",

    pub const CertificateDetails = struct {
        /// The Unix timestamp (in seconds) of when the certificate expires.
        expires_at: ?i64 = null,
        /// The Unix timestamp (in seconds) of when the certificate becomes valid.
        valid_at: ?i64 = null,
    };
};

pub const CertificateListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Sort order by the `created_at` timestamp of the objects. `asc` for ascending
    /// order and `desc` for descending order.
    order: ?[]const u8 = null,
};

pub const CertificateActivateParams = struct {
    certificate_ids: []const []const u8,
};

pub const CertificateDeactivateParams = struct {
    certificate_ids: []const []const u8,
};
