//! Generated from openai-node `src/resources/admin/organization/audit-logs.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

/// List user actions and configuration changes within this organization.
pub const AuditLogs = struct {
    client: *Client,

    pub fn list(self: AuditLogs, params: Root.AuditLogListParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(common.List(Root.AuditLogListResponse)) {
        const path = try self.client.gpa.dupe(u8, "/organization/audit_logs");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(common.List(Root.AuditLogListResponse), .GET, full, null, o);
    }
};

pub const AuditLogListResponsesPage = common.List(Root.AuditLogListResponse);

/// A log of a user action or configuration change within this organization.
pub const AuditLogListResponse = struct {
    /// The ID of this log.
    id: []const u8,
    /// The Unix timestamp (in seconds) of the event.
    effective_at: i64,
    /// The event type.
    @"type": []const u8,
    /// The actor who performed the audit logged action.
    actor: ?Root.AuditLogListResponse.Actor = null,
    /// The details for events with this `type`.
    @"api_key.created": ?Root.AuditLogListResponse.APIKeyCreated = null,
    /// The details for events with this `type`.
    @"api_key.deleted": ?Root.AuditLogListResponse.APIKeyDeleted = null,
    /// The details for events with this `type`.
    @"api_key.updated": ?Root.AuditLogListResponse.APIKeyUpdated = null,
    /// The details for events with this `type`.
    @"certificate.created": ?Root.AuditLogListResponse.CertificateCreated = null,
    /// The details for events with this `type`.
    @"certificate.deleted": ?Root.AuditLogListResponse.CertificateDeleted = null,
    /// The details for events with this `type`.
    @"certificate.updated": ?Root.AuditLogListResponse.CertificateUpdated = null,
    /// The details for events with this `type`.
    @"certificates.activated": ?Root.AuditLogListResponse.CertificatesActivated = null,
    /// The details for events with this `type`.
    @"certificates.deactivated": ?Root.AuditLogListResponse.CertificatesDeactivated = null,
    /// The project and fine-tuned model checkpoint that the checkpoint permission was
    /// created for.
    @"checkpoint.permission.created": ?Root.AuditLogListResponse.CheckpointPermissionCreated = null,
    /// The details for events with this `type`.
    @"checkpoint.permission.deleted": ?Root.AuditLogListResponse.CheckpointPermissionDeleted = null,
    /// The details for events with this `type`.
    @"external_key.registered": ?Root.AuditLogListResponse.ExternalKeyRegistered = null,
    /// The details for events with this `type`.
    @"external_key.removed": ?Root.AuditLogListResponse.ExternalKeyRemoved = null,
    /// The details for events with this `type`.
    @"external_storage.registered": ?Root.AuditLogListResponse.ExternalStorageRegistered = null,
    /// The details for events with this `type`.
    @"external_storage.removed": ?Root.AuditLogListResponse.ExternalStorageRemoved = null,
    /// The details for events with this `type`.
    @"group.created": ?Root.AuditLogListResponse.GroupCreated = null,
    /// The details for events with this `type`.
    @"group.deleted": ?Root.AuditLogListResponse.GroupDeleted = null,
    /// The details for events with this `type`.
    @"group.updated": ?Root.AuditLogListResponse.GroupUpdated = null,
    /// The details for events with this `type`.
    @"invite.accepted": ?Root.AuditLogListResponse.InviteAccepted = null,
    /// The details for events with this `type`.
    @"invite.deleted": ?Root.AuditLogListResponse.InviteDeleted = null,
    /// The details for events with this `type`.
    @"invite.sent": ?Root.AuditLogListResponse.InviteSent = null,
    /// The details for events with this `type`.
    @"ip_allowlist.config.activated": ?Root.AuditLogListResponse.IPAllowlistConfigActivated = null,
    /// The details for events with this `type`.
    @"ip_allowlist.config.deactivated": ?Root.AuditLogListResponse.IPAllowlistConfigDeactivated = null,
    /// The details for events with this `type`.
    @"ip_allowlist.created": ?Root.AuditLogListResponse.IPAllowlistCreated = null,
    /// The details for events with this `type`.
    @"ip_allowlist.deleted": ?Root.AuditLogListResponse.IPAllowlistDeleted = null,
    /// The details for events with this `type`.
    @"ip_allowlist.updated": ?Root.AuditLogListResponse.IPAllowlistUpdated = null,
    /// The details for events with this `type`.
    @"login.failed": ?Root.AuditLogListResponse.LoginFailed = null,
    /// This event has no additional fields beyond the standard audit log attributes.
    @"login.succeeded": ?std.json.Value = null,
    /// The details for events with this `type`.
    @"logout.failed": ?Root.AuditLogListResponse.LogoutFailed = null,
    /// This event has no additional fields beyond the standard audit log attributes.
    @"logout.succeeded": ?std.json.Value = null,
    /// The details for events with this `type`.
    @"organization.updated": ?Root.AuditLogListResponse.OrganizationUpdated = null,
    /// The project that the action was scoped to. Absent for actions not scoped to
    /// projects. Note that any admin actions taken via Admin API keys are associated
    /// with the default project.
    project: ?Root.AuditLogListResponse.Project = null,
    /// The details for events with this `type`.
    @"project.archived": ?Root.AuditLogListResponse.ProjectArchived = null,
    /// The details for events with this `type`.
    @"project.created": ?Root.AuditLogListResponse.ProjectCreated = null,
    /// The details for events with this `type`.
    @"project.deleted": ?Root.AuditLogListResponse.ProjectDeleted = null,
    /// The details for events with this `type`.
    @"project.updated": ?Root.AuditLogListResponse.ProjectUpdated = null,
    /// The details for events with this `type`.
    @"rate_limit.deleted": ?Root.AuditLogListResponse.RateLimitDeleted = null,
    /// The details for events with this `type`.
    @"rate_limit.updated": ?Root.AuditLogListResponse.RateLimitUpdated = null,
    /// The details for events with this `type`.
    @"role.assignment.created": ?Root.AuditLogListResponse.RoleAssignmentCreated = null,
    /// The details for events with this `type`.
    @"role.assignment.deleted": ?Root.AuditLogListResponse.RoleAssignmentDeleted = null,
    /// The details for events with this `type`.
    @"role.bound_to_resource": ?Root.AuditLogListResponse.RoleBoundToResource = null,
    /// The details for events with this `type`.
    @"role.created": ?Root.AuditLogListResponse.RoleCreated = null,
    /// The details for events with this `type`.
    @"role.deleted": ?Root.AuditLogListResponse.RoleDeleted = null,
    /// The details for events with this `type`.
    @"role.unbound_from_resource": ?Root.AuditLogListResponse.RoleUnboundFromResource = null,
    /// The details for events with this `type`.
    @"role.updated": ?Root.AuditLogListResponse.RoleUpdated = null,
    /// The details for events with this `type`.
    @"scim.disabled": ?Root.AuditLogListResponse.ScimDisabled = null,
    /// The details for events with this `type`.
    @"scim.enabled": ?Root.AuditLogListResponse.ScimEnabled = null,
    /// The details for events with this `type`.
    @"service_account.created": ?Root.AuditLogListResponse.ServiceAccountCreated = null,
    /// The details for events with this `type`.
    @"service_account.deleted": ?Root.AuditLogListResponse.ServiceAccountDeleted = null,
    /// The details for events with this `type`.
    @"service_account.updated": ?Root.AuditLogListResponse.ServiceAccountUpdated = null,
    /// The details for events with this `type`.
    @"user.added": ?Root.AuditLogListResponse.UserAdded = null,
    /// The details for events with this `type`.
    @"user.deleted": ?Root.AuditLogListResponse.UserDeleted = null,
    /// The details for events with this `type`.
    @"user.updated": ?Root.AuditLogListResponse.UserUpdated = null,
    /// The details for events with this `type`.
    @"workload_identity_provider_mapping.created": ?Root.AuditLogListResponse.WorkloadIdentityProviderMappingCreated = null,
    /// The details for events with this `type`.
    @"workload_identity_provider_mapping.deleted": ?Root.AuditLogListResponse.WorkloadIdentityProviderMappingDeleted = null,
    /// The details for events with this `type`.
    @"workload_identity_provider_mapping.updated": ?Root.AuditLogListResponse.WorkloadIdentityProviderMappingUpdated = null,
    /// The details for events with this `type`.
    @"workload_identity_provider.created": ?Root.AuditLogListResponse.WorkloadIdentityProviderCreated = null,
    /// The details for events with this `type`.
    @"workload_identity_provider.deleted": ?Root.AuditLogListResponse.WorkloadIdentityProviderDeleted = null,
    /// The details for events with this `type`.
    @"workload_identity_provider.updated": ?Root.AuditLogListResponse.WorkloadIdentityProviderUpdated = null,

    /// The actor who performed the audit logged action.
    pub const Actor = struct {
        /// The API Key used to perform the audit logged action.
        api_key: ?Root.AuditLogListResponse.Actor.APIKey = null,
        /// The session in which the audit logged action was performed.
        session: ?Root.AuditLogListResponse.Actor.Session = null,
        /// The type of actor. Is either `session` or `api_key`.
        @"type": ?[]const u8 = null,

        /// The API Key used to perform the audit logged action.
        pub const APIKey = struct {
            /// The tracking id of the API key.
            id: ?[]const u8 = null,
            /// The service account that performed the audit logged action.
            service_account: ?Root.AuditLogListResponse.Actor.APIKey.ServiceAccount = null,
            /// The type of API key. Can be either `user` or `service_account`.
            @"type": ?[]const u8 = null,
            /// The user who performed the audit logged action.
            user: ?Root.AuditLogListResponse.Actor.APIKey.User = null,

            /// The service account that performed the audit logged action.
            pub const ServiceAccount = struct {
                /// The service account id.
                id: ?[]const u8 = null,
            };

            /// The user who performed the audit logged action.
            pub const User = struct {
                /// The user id.
                id: ?[]const u8 = null,
                /// The user email.
                email: ?[]const u8 = null,
            };
        };

        /// The session in which the audit logged action was performed.
        pub const Session = struct {
            /// The IP address from which the action was performed.
            ip_address: ?[]const u8 = null,
            /// The user who performed the audit logged action.
            user: ?Root.AuditLogListResponse.Actor.Session.User = null,

            /// The user who performed the audit logged action.
            pub const User = struct {
                /// The user id.
                id: ?[]const u8 = null,
                /// The user email.
                email: ?[]const u8 = null,
            };
        };
    };

    /// The details for events with this `type`.
    pub const APIKeyCreated = struct {
        /// The tracking ID of the API key.
        id: ?[]const u8 = null,
        /// The payload used to create the API key.
        data: ?Root.AuditLogListResponse.APIKeyCreated.Data = null,

        /// The payload used to create the API key.
        pub const Data = struct {
            /// A list of scopes allowed for the API key, e.g. `["api.model.request"]`
            scopes: ?[]const []const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const APIKeyDeleted = struct {
        /// The tracking ID of the API key.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const APIKeyUpdated = struct {
        /// The tracking ID of the API key.
        id: ?[]const u8 = null,
        /// The payload used to update the API key.
        changes_requested: ?Root.AuditLogListResponse.APIKeyUpdated.ChangesRequested = null,

        /// The payload used to update the API key.
        pub const ChangesRequested = struct {
            /// Number of seconds from the update request until the API key expires.
            expires_in_seconds: ?i64 = null,
            /// A list of scopes allowed for the API key, e.g. `["api.model.request"]`
            scopes: ?[]const []const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const CertificateCreated = struct {
        /// The certificate ID.
        id: ?[]const u8 = null,
        /// The name of the certificate.
        name: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const CertificateDeleted = struct {
        /// The certificate ID.
        id: ?[]const u8 = null,
        /// The certificate content in PEM format.
        certificate: ?[]const u8 = null,
        /// The name of the certificate.
        name: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const CertificateUpdated = struct {
        /// The certificate ID.
        id: ?[]const u8 = null,
        /// The name of the certificate.
        name: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const CertificatesActivated = struct {
        certificates: ?[]const Root.AuditLogListResponse.CertificatesActivated.Certificate = null,

        pub const Certificate = struct {
            /// The certificate ID.
            id: ?[]const u8 = null,
            /// The name of the certificate.
            name: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const CertificatesDeactivated = struct {
        certificates: ?[]const Root.AuditLogListResponse.CertificatesDeactivated.Certificate = null,

        pub const Certificate = struct {
            /// The certificate ID.
            id: ?[]const u8 = null,
            /// The name of the certificate.
            name: ?[]const u8 = null,
        };
    };

    /// The project and fine-tuned model checkpoint that the checkpoint permission was
    /// created for.
    pub const CheckpointPermissionCreated = struct {
        /// The ID of the checkpoint permission.
        id: ?[]const u8 = null,
        /// The payload used to create the checkpoint permission.
        data: ?Root.AuditLogListResponse.CheckpointPermissionCreated.Data = null,

        /// The payload used to create the checkpoint permission.
        pub const Data = struct {
            /// The ID of the fine-tuned model checkpoint.
            fine_tuned_model_checkpoint: ?[]const u8 = null,
            /// The ID of the project that the checkpoint permission was created for.
            project_id: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const CheckpointPermissionDeleted = struct {
        /// The ID of the checkpoint permission.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const ExternalKeyRegistered = struct {
        /// The ID of the external key configuration.
        id: ?[]const u8 = null,
        /// The configuration for the external key.
        data: ?std.json.Value = null,
    };

    /// The details for events with this `type`.
    pub const ExternalKeyRemoved = struct {
        /// The ID of the external key configuration.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const ExternalStorageRegistered = struct {
        /// The ID of the external storage configuration.
        id: ?[]const u8 = null,
        /// The configuration for the external storage.
        data: ?Root.AuditLogListResponse.ExternalStorageRegistered.Data = null,

        /// The configuration for the external storage.
        pub const Data = struct {
            /// The OpenAI geography derived from the storage region.
            geography: ?[]const u8 = null,
            /// The external storage provider configuration.
            provider: ?Root.AuditLogListResponse.ExternalStorageRegistered.Data.Provider = null,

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
    };

    /// The details for events with this `type`.
    pub const ExternalStorageRemoved = struct {
        /// The ID of the external storage configuration.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const GroupCreated = struct {
        /// The ID of the group.
        id: ?[]const u8 = null,
        /// Information about the created group.
        data: ?Root.AuditLogListResponse.GroupCreated.Data = null,

        /// Information about the created group.
        pub const Data = struct {
            /// The group name.
            group_name: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const GroupDeleted = struct {
        /// The ID of the group.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const GroupUpdated = struct {
        /// The ID of the group.
        id: ?[]const u8 = null,
        /// The payload used to update the group.
        changes_requested: ?Root.AuditLogListResponse.GroupUpdated.ChangesRequested = null,

        /// The payload used to update the group.
        pub const ChangesRequested = struct {
            /// The updated group name.
            group_name: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const InviteAccepted = struct {
        /// The ID of the invite.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const InviteDeleted = struct {
        /// The ID of the invite.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const InviteSent = struct {
        /// The ID of the invite.
        id: ?[]const u8 = null,
        /// The payload used to create the invite.
        data: ?Root.AuditLogListResponse.InviteSent.Data = null,

        /// The payload used to create the invite.
        pub const Data = struct {
            /// The email invited to the organization.
            email: ?[]const u8 = null,
            /// The role the email was invited to be. Is either `owner` or `member`.
            role: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const IPAllowlistConfigActivated = struct {
        /// The configurations that were activated.
        configs: ?[]const Root.AuditLogListResponse.IPAllowlistConfigActivated.Config = null,

        pub const Config = struct {
            /// The ID of the IP allowlist configuration.
            id: ?[]const u8 = null,
            /// The name of the IP allowlist configuration.
            name: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const IPAllowlistConfigDeactivated = struct {
        /// The configurations that were deactivated.
        configs: ?[]const Root.AuditLogListResponse.IPAllowlistConfigDeactivated.Config = null,

        pub const Config = struct {
            /// The ID of the IP allowlist configuration.
            id: ?[]const u8 = null,
            /// The name of the IP allowlist configuration.
            name: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const IPAllowlistCreated = struct {
        /// The ID of the IP allowlist configuration.
        id: ?[]const u8 = null,
        /// The IP addresses or CIDR ranges included in the configuration.
        allowed_ips: ?[]const []const u8 = null,
        /// The name of the IP allowlist configuration.
        name: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const IPAllowlistDeleted = struct {
        /// The ID of the IP allowlist configuration.
        id: ?[]const u8 = null,
        /// The IP addresses or CIDR ranges that were in the configuration.
        allowed_ips: ?[]const []const u8 = null,
        /// The name of the IP allowlist configuration.
        name: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const IPAllowlistUpdated = struct {
        /// The ID of the IP allowlist configuration.
        id: ?[]const u8 = null,
        /// The updated set of IP addresses or CIDR ranges in the configuration.
        allowed_ips: ?[]const []const u8 = null,
    };

    /// The details for events with this `type`.
    pub const LoginFailed = struct {
        /// The error code of the failure.
        error_code: ?[]const u8 = null,
        /// The error message of the failure.
        error_message: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const LogoutFailed = struct {
        /// The error code of the failure.
        error_code: ?[]const u8 = null,
        /// The error message of the failure.
        error_message: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const OrganizationUpdated = struct {
        /// The organization ID.
        id: ?[]const u8 = null,
        /// The payload used to update the organization settings.
        changes_requested: ?Root.AuditLogListResponse.OrganizationUpdated.ChangesRequested = null,

        /// The payload used to update the organization settings.
        pub const ChangesRequested = struct {
            /// How your organization logs data from supported API calls. One of `disabled`,
            /// `enabled_per_call`, `enabled_for_all_projects`, or
            /// `enabled_for_selected_projects`
            api_call_logging: ?[]const u8 = null,
            /// The list of project ids if api_call_logging is set to
            /// `enabled_for_selected_projects`
            api_call_logging_project_ids: ?[]const u8 = null,
            /// The organization description.
            description: ?[]const u8 = null,
            /// The organization name.
            name: ?[]const u8 = null,
            /// Visibility of the threads page which shows messages created with the Assistants
            /// API and Playground. One of `ANY_ROLE`, `OWNERS`, or `NONE`.
            threads_ui_visibility: ?[]const u8 = null,
            /// The organization title.
            title: ?[]const u8 = null,
            /// Visibility of the usage dashboard which shows activity and costs for your
            /// organization. One of `ANY_ROLE` or `OWNERS`.
            usage_dashboard_visibility: ?[]const u8 = null,
        };
    };

    /// The project that the action was scoped to. Absent for actions not scoped to
    /// projects. Note that any admin actions taken via Admin API keys are associated
    /// with the default project.
    pub const Project = struct {
        /// The project ID.
        id: ?[]const u8 = null,
        /// The project title.
        name: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const ProjectArchived = struct {
        /// The project ID.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const ProjectCreated = struct {
        /// The project ID.
        id: ?[]const u8 = null,
        /// The payload used to create the project.
        data: ?Root.AuditLogListResponse.ProjectCreated.Data = null,

        /// The payload used to create the project.
        pub const Data = struct {
            /// The project name.
            name: ?[]const u8 = null,
            /// The title of the project as seen on the dashboard.
            title: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const ProjectDeleted = struct {
        /// The project ID.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const ProjectUpdated = struct {
        /// The project ID.
        id: ?[]const u8 = null,
        /// The payload used to update the project.
        changes_requested: ?Root.AuditLogListResponse.ProjectUpdated.ChangesRequested = null,

        /// The payload used to update the project.
        pub const ChangesRequested = struct {
            /// The title of the project as seen on the dashboard.
            title: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const RateLimitDeleted = struct {
        /// The rate limit ID
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const RateLimitUpdated = struct {
        /// The rate limit ID
        id: ?[]const u8 = null,
        /// The payload used to update the rate limits.
        changes_requested: ?Root.AuditLogListResponse.RateLimitUpdated.ChangesRequested = null,

        /// The payload used to update the rate limits.
        pub const ChangesRequested = struct {
            /// The maximum batch input tokens per day. Only relevant for certain models.
            batch_1_day_max_input_tokens: ?i64 = null,
            /// The maximum audio megabytes per minute. Only relevant for certain models.
            max_audio_megabytes_per_1_minute: ?i64 = null,
            /// The maximum images per minute. Only relevant for certain models.
            max_images_per_1_minute: ?i64 = null,
            /// The maximum requests per day. Only relevant for certain models.
            max_requests_per_1_day: ?i64 = null,
            /// The maximum requests per minute.
            max_requests_per_1_minute: ?i64 = null,
            /// The maximum tokens per minute.
            max_tokens_per_1_minute: ?i64 = null,
        };
    };

    /// The details for events with this `type`.
    pub const RoleAssignmentCreated = struct {
        /// The identifier of the role assignment.
        id: ?[]const u8 = null,
        /// The principal (user or group) that received the role.
        principal_id: ?[]const u8 = null,
        /// The type of principal (user or group) that received the role.
        principal_type: ?[]const u8 = null,
        /// The resource the role assignment is scoped to.
        resource_id: ?[]const u8 = null,
        /// The type of resource the role assignment is scoped to.
        resource_type: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const RoleAssignmentDeleted = struct {
        /// The identifier of the role assignment.
        id: ?[]const u8 = null,
        /// The principal (user or group) that had the role removed.
        principal_id: ?[]const u8 = null,
        /// The type of principal (user or group) that had the role removed.
        principal_type: ?[]const u8 = null,
        /// The resource the role assignment was scoped to.
        resource_id: ?[]const u8 = null,
        /// The type of resource the role assignment was scoped to.
        resource_type: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const RoleBoundToResource = struct {
        /// The ID of the resource the role was bound to. ChatGPT workspace connector
        /// resources use `<workspace_id>__<connector_id>`.
        id: ?[]const u8 = null,
        /// The connector ID for a ChatGPT workspace connector resource.
        connector_id: ?[]const u8 = null,
        /// The connector display name for a ChatGPT workspace connector resource, or the
        /// connector ID when the display name could not be resolved.
        connector_name: ?[]const u8 = null,
        /// Whether the connector is enabled for the role.
        enabled: ?bool = null,
        /// The permissions granted to the role for the resource.
        permissions: ?[]const []const u8 = null,
        /// The ID of the resource the role was bound to.
        resource_id: ?[]const u8 = null,
        /// The type of resource the role was bound to.
        resource_type: ?[]const u8 = null,
        /// The ID of the role that was bound to the resource.
        role_id: ?[]const u8 = null,
        /// The connector role mutation path that produced the event.
        source: ?[]const u8 = null,
        /// The workspace ID for a ChatGPT workspace connector resource.
        workspace_id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const RoleCreated = struct {
        /// The role ID.
        id: ?[]const u8 = null,
        /// The permissions granted by the role.
        permissions: ?[]const []const u8 = null,
        /// The resource the role is scoped to.
        resource_id: ?[]const u8 = null,
        /// The type of resource the role belongs to.
        resource_type: ?[]const u8 = null,
        /// The name of the role.
        role_name: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const RoleDeleted = struct {
        /// The role ID.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const RoleUnboundFromResource = struct {
        /// The ID of the resource the role was unbound from. ChatGPT workspace connector
        /// resources use `<workspace_id>__<connector_id>`.
        id: ?[]const u8 = null,
        /// The connector ID for a ChatGPT workspace connector resource.
        connector_id: ?[]const u8 = null,
        /// The connector display name for a ChatGPT workspace connector resource, or the
        /// connector ID when the display name could not be resolved.
        connector_name: ?[]const u8 = null,
        /// Whether the connector is enabled for the role.
        enabled: ?bool = null,
        /// The permissions remaining for the role after the change.
        permissions: ?[]const []const u8 = null,
        /// The ID of the resource the role was unbound from.
        resource_id: ?[]const u8 = null,
        /// The type of resource the role was unbound from.
        resource_type: ?[]const u8 = null,
        /// The ID of the role that was unbound from the resource.
        role_id: ?[]const u8 = null,
        /// The connector role mutation path that produced the event.
        source: ?[]const u8 = null,
        /// The workspace ID for a ChatGPT workspace connector resource.
        workspace_id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const RoleUpdated = struct {
        /// The role ID.
        id: ?[]const u8 = null,
        /// The payload used to update the role.
        changes_requested: ?Root.AuditLogListResponse.RoleUpdated.ChangesRequested = null,

        /// The payload used to update the role.
        pub const ChangesRequested = struct {
            /// The updated role description, when provided.
            description: ?[]const u8 = null,
            /// Additional metadata stored on the role.
            metadata: ?std.json.Value = null,
            /// The permissions added to the role.
            permissions_added: ?[]const []const u8 = null,
            /// The permissions removed from the role.
            permissions_removed: ?[]const []const u8 = null,
            /// The resource the role is scoped to.
            resource_id: ?[]const u8 = null,
            /// The type of resource the role belongs to.
            resource_type: ?[]const u8 = null,
            /// The updated role name, when provided.
            role_name: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const ScimDisabled = struct {
        /// The ID of the SCIM was disabled for.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const ScimEnabled = struct {
        /// The ID of the SCIM was enabled for.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const ServiceAccountCreated = struct {
        /// The service account ID.
        id: ?[]const u8 = null,
        /// The payload used to create the service account.
        data: ?Root.AuditLogListResponse.ServiceAccountCreated.Data = null,

        /// The payload used to create the service account.
        pub const Data = struct {
            /// The role of the service account. Is either `owner` or `member`.
            role: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const ServiceAccountDeleted = struct {
        /// The service account ID.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const ServiceAccountUpdated = struct {
        /// The service account ID.
        id: ?[]const u8 = null,
        /// The payload used to updated the service account.
        changes_requested: ?Root.AuditLogListResponse.ServiceAccountUpdated.ChangesRequested = null,

        /// The payload used to updated the service account.
        pub const ChangesRequested = struct {
            /// The role of the service account. Is either `owner` or `member`.
            role: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const UserAdded = struct {
        /// The user ID.
        id: ?[]const u8 = null,
        /// The payload used to add the user to the project.
        data: ?Root.AuditLogListResponse.UserAdded.Data = null,

        /// The payload used to add the user to the project.
        pub const Data = struct {
            /// The role of the user. Is either `owner` or `member`.
            role: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const UserDeleted = struct {
        /// The user ID.
        id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const UserUpdated = struct {
        /// The project ID.
        id: ?[]const u8 = null,
        /// The payload used to update the user.
        changes_requested: ?Root.AuditLogListResponse.UserUpdated.ChangesRequested = null,

        /// The payload used to update the user.
        pub const ChangesRequested = struct {
            /// The role of the user. Is either `owner` or `member`.
            role: ?[]const u8 = null,
        };
    };

    /// The details for events with this `type`.
    pub const WorkloadIdentityProviderMappingCreated = struct {
        /// The workload identity provider mapping ID.
        id: ?[]const u8 = null,
        /// The payload used to create the workload identity provider mapping.
        data: ?std.json.Value = null,
        /// The workload identity provider ID.
        identity_provider_id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const WorkloadIdentityProviderMappingDeleted = struct {
        /// The workload identity provider mapping ID.
        id: ?[]const u8 = null,
        /// The workload identity provider ID.
        identity_provider_id: ?[]const u8 = null,
        /// The project ID.
        project_id: ?[]const u8 = null,
        /// The mapped service account ID.
        service_account_id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const WorkloadIdentityProviderMappingUpdated = struct {
        /// The workload identity provider mapping ID.
        id: ?[]const u8 = null,
        /// The payload used to update the workload identity provider mapping.
        changes_requested: ?std.json.Value = null,
        /// The workload identity provider ID.
        identity_provider_id: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const WorkloadIdentityProviderCreated = struct {
        /// The workload identity provider ID.
        id: ?[]const u8 = null,
        /// The payload used to create the workload identity provider.
        data: ?std.json.Value = null,
    };

    /// The details for events with this `type`.
    pub const WorkloadIdentityProviderDeleted = struct {
        /// The workload identity provider ID.
        id: ?[]const u8 = null,
        /// The workload identity provider name.
        name: ?[]const u8 = null,
    };

    /// The details for events with this `type`.
    pub const WorkloadIdentityProviderUpdated = struct {
        /// The workload identity provider ID.
        id: ?[]const u8 = null,
        /// The payload used to update the workload identity provider.
        changes_requested: ?std.json.Value = null,
    };
};

pub const AuditLogListParams = struct {
    after: ?[]const u8 = null,
    limit: ?i64 = null,
    /// Return only events performed by users with these emails.
    actor_emails: ?[]const []const u8 = null,
    /// Return only events performed by these actors. Can be a user ID, a service
    /// account ID, or an api key tracking ID.
    actor_ids: ?[]const []const u8 = null,
    /// A cursor for use in pagination. `before` is an object ID that defines your place
    /// in the list. For instance, if you make a list request and receive 100 objects,
    /// starting with obj_foo, your subsequent call can include before=obj_foo in order
    /// to fetch the previous page of the list.
    before: ?[]const u8 = null,
    /// Return only events whose `effective_at` (Unix seconds) is in this range.
    effective_at: ?Root.AuditLogListParams.EffectiveAt = null,
    /// Return only events with a `type` in one of these values. For example,
    /// `project.created`. For all options, see the documentation for the
    /// [audit log object](https://developers.openai.com/api/reference/resources/admin/subresources/organization/subresources/audit_logs).
    event_types: ?[]const []const u8 = null,
    /// Return only events for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only events performed on these targets. For example, a project ID
    /// updated. For ChatGPT connector role events, use the workspace connector resource
    /// ID shown in `details.id`, such as `<workspace_id>__<connector_id>`.
    resource_ids: ?[]const []const u8 = null,
    /// Return only tenant-scoped events associated with this organization. Required for
    /// tenant-scoped events such as `role.bound_to_resource` and
    /// `role.unbound_from_resource`. When `true`, all supplied event types must be
    /// tenant-scoped.
    tenant_only: ?bool = null,

    /// Return only events whose `effective_at` (Unix seconds) is in this range.
    pub const EffectiveAt = struct {
        /// Return only events whose `effective_at` (Unix seconds) is greater than this
        /// value.
        gt: ?f64 = null,
        /// Return only events whose `effective_at` (Unix seconds) is greater than or equal
        /// to this value.
        gte: ?f64 = null,
        /// Return only events whose `effective_at` (Unix seconds) is less than this value.
        lt: ?f64 = null,
        /// Return only events whose `effective_at` (Unix seconds) is less than or equal to
        /// this value.
        lte: ?f64 = null,
    };
};
