//! Generated from openai-node `src/resources/admin/organization/certificates.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const Certificates = struct {
    client: *Client,

    /// Upload a certificate to the organization. This does **not** automatically
    /// activate the certificate.
    ///
    /// Organizations can upload up to 50 certificates.
    pub fn create(self: Certificates, params: Root.CertificateCreateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Certificate) {
        const path = try self.client.gpa.dupe(u8, "/organization/certificates");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.Certificate, path, params, o);
    }

    pub fn retrieve(self: Certificates, certificate_id: []const u8, params: Root.CertificateRetrieveParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Certificate) {
        const path = try common.buildPath(self.client.gpa, "/organization/certificates/{}", .{ certificate_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.Certificate, .GET, full, null, o);
    }

    /// Modify a certificate. Note that only the name can be modified.
    pub fn update(self: Certificates, certificate_id: []const u8, params: Root.CertificateUpdateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.Certificate) {
        const path = try common.buildPath(self.client.gpa, "/organization/certificates/{}", .{ certificate_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(Root.Certificate, path, params, o);
    }

    pub fn list(self: Certificates, params: Root.CertificateListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.CertificateListResponse)) {
        const path = try self.client.gpa.dupe(u8, "/organization/certificates");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.CertificateListResponse), .GET, full, null, o);
    }

    /// Delete a certificate from the organization.
    ///
    /// The certificate must be inactive for the organization and all projects.
    pub fn delete(self: Certificates, certificate_id: []const u8, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.CertificateDeleteResponse) {
        const path = try common.buildPath(self.client.gpa, "/organization/certificates/{}", .{ certificate_id });
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.request(Root.CertificateDeleteResponse, .DELETE, path, null, o);
    }

    /// Activate certificates at the organization level.
    ///
    /// You can atomically and idempotently activate up to 10 certificates at a time.
    pub fn activate(self: Certificates, params: Root.CertificateActivateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.CertificateActivateResponse)) {
        const path = try self.client.gpa.dupe(u8, "/organization/certificates/activate");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(common.List(Root.CertificateActivateResponse), path, params, o);
    }

    /// Deactivate certificates at the organization level.
    ///
    /// You can atomically and idempotently deactivate up to 10 certificates at a time.
    pub fn deactivate(self: Certificates, params: Root.CertificateDeactivateParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.CertificateDeactivateResponse)) {
        const path = try self.client.gpa.dupe(u8, "/organization/certificates/deactivate");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        return self.client.post(common.List(Root.CertificateDeactivateResponse), path, params, o);
    }
};

pub const CertificateListResponsesPage = common.List(Root.CertificateListResponse);

pub const CertificateActivateResponsesPage = common.List(Root.CertificateActivateResponse);

pub const CertificateDeactivateResponsesPage = common.List(Root.CertificateDeactivateResponse);

/// Represents an individual `certificate` uploaded to the organization.
pub const Certificate = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    certificate_details: Root.Certificate.CertificateDetails,
    /// The Unix timestamp (in seconds) of when the certificate was uploaded.
    created_at: i64,
    /// The name of the certificate.
    name: ?[]const u8 = null,
    /// The object type.
    ///
    /// - If creating, updating, or getting a specific certificate, the object type is
    ///   `certificate`.
    /// - If listing, activating, or deactivating certificates for the organization, the
    ///   object type is `organization.certificate`.
    /// - If listing, activating, or deactivating certificates for a project, the object
    ///   type is `organization.project.certificate`.
    object: []const u8,
    /// Whether the certificate is currently active at the specified scope. Not returned
    /// when getting details for a specific certificate.
    active: ?bool = null,

    pub const CertificateDetails = struct {
        /// The content of the certificate in PEM format.
        content: ?[]const u8 = null,
        /// The Unix timestamp (in seconds) of when the certificate expires.
        expires_at: ?i64 = null,
        /// The Unix timestamp (in seconds) of when the certificate becomes valid.
        valid_at: ?i64 = null,
    };
};

/// Represents an individual certificate configured at the organization level.
pub const CertificateListResponse = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// Whether the certificate is currently active at the organization level.
    active: bool,
    certificate_details: Root.CertificateListResponse.CertificateDetails,
    /// The Unix timestamp (in seconds) of when the certificate was uploaded.
    created_at: i64,
    /// The name of the certificate.
    name: ?[]const u8 = null,
    /// The object type, which is always `organization.certificate`.
    object: []const u8 = "organization.certificate",

    pub const CertificateDetails = struct {
        /// The Unix timestamp (in seconds) of when the certificate expires.
        expires_at: ?i64 = null,
        /// The Unix timestamp (in seconds) of when the certificate becomes valid.
        valid_at: ?i64 = null,
    };
};

pub const CertificateDeleteResponse = struct {
    /// The ID of the certificate that was deleted.
    id: []const u8,
    /// The object type, must be `certificate.deleted`.
    object: []const u8 = "certificate.deleted",
};

/// Represents an individual certificate configured at the organization level.
pub const CertificateActivateResponse = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// Whether the certificate is currently active at the organization level.
    active: bool,
    certificate_details: Root.CertificateActivateResponse.CertificateDetails,
    /// The Unix timestamp (in seconds) of when the certificate was uploaded.
    created_at: i64,
    /// The name of the certificate.
    name: ?[]const u8 = null,
    /// The object type, which is always `organization.certificate`.
    object: []const u8 = "organization.certificate",

    pub const CertificateDetails = struct {
        /// The Unix timestamp (in seconds) of when the certificate expires.
        expires_at: ?i64 = null,
        /// The Unix timestamp (in seconds) of when the certificate becomes valid.
        valid_at: ?i64 = null,
    };
};

/// Represents an individual certificate configured at the organization level.
pub const CertificateDeactivateResponse = struct {
    /// The identifier, which can be referenced in API endpoints
    id: []const u8,
    /// Whether the certificate is currently active at the organization level.
    active: bool,
    certificate_details: Root.CertificateDeactivateResponse.CertificateDetails,
    /// The Unix timestamp (in seconds) of when the certificate was uploaded.
    created_at: i64,
    /// The name of the certificate.
    name: ?[]const u8 = null,
    /// The object type, which is always `organization.certificate`.
    object: []const u8 = "organization.certificate",

    pub const CertificateDetails = struct {
        /// The Unix timestamp (in seconds) of when the certificate expires.
        expires_at: ?i64 = null,
        /// The Unix timestamp (in seconds) of when the certificate becomes valid.
        valid_at: ?i64 = null,
    };
};

pub const CertificateCreateParams = struct {
    /// The certificate content in PEM format
    certificate: []const u8,
    /// An optional name for the certificate
    name: ?[]const u8 = null,
};

pub const CertificateRetrieveParams = struct {
    /// A list of additional fields to include in the response. Currently the only
    /// supported value is `content` to fetch the PEM content of the certificate.
    include: ?[]const []const u8 = null,
};

pub const CertificateUpdateParams = struct {
    /// The updated name for the certificate
    name: ?[]const u8 = null,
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
