//! Generated from openai-node `src/resources/admin/organization/usage.ts`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("../../../Client.zig");
const common = @import("../../resource_util.zig");
const Root = @This();

pub const Usage = struct {
    client: *Client,

    /// Get audio speeches usage details for the organization.
    pub fn audioSpeeches(self: Usage, params: Root.UsageAudioSpeechesParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageAudioSpeechesResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/audio_speeches");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageAudioSpeechesResponse, .GET, full, null, o);
    }

    /// Get audio transcriptions usage details for the organization.
    pub fn audioTranscriptions(self: Usage, params: Root.UsageAudioTranscriptionsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageAudioTranscriptionsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/audio_transcriptions");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageAudioTranscriptionsResponse, .GET, full, null, o);
    }

    /// Get code interpreter sessions usage details for the organization.
    pub fn codeInterpreterSessions(self: Usage, params: Root.UsageCodeInterpreterSessionsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageCodeInterpreterSessionsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/code_interpreter_sessions");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageCodeInterpreterSessionsResponse, .GET, full, null, o);
    }

    /// Get completions usage details for the organization.
    pub fn completions(self: Usage, params: Root.UsageCompletionsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageCompletionsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/completions");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageCompletionsResponse, .GET, full, null, o);
    }

    /// Get costs details for the organization.
    pub fn costs(self: Usage, params: Root.UsageCostsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageCostsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/costs");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageCostsResponse, .GET, full, null, o);
    }

    /// Get Decisions API usage details for the organization.
    pub fn decisions(self: Usage, params: Root.UsageDecisionsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageDecisionsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/decisions");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageDecisionsResponse, .GET, full, null, o);
    }

    /// Get embeddings usage details for the organization.
    pub fn embeddings(self: Usage, params: Root.UsageEmbeddingsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageEmbeddingsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/embeddings");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageEmbeddingsResponse, .GET, full, null, o);
    }

    /// Get file search calls usage details for the organization.
    pub fn fileSearchCalls(self: Usage, params: Root.UsageFileSearchCallsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageFileSearchCallsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/file_search_calls");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageFileSearchCallsResponse, .GET, full, null, o);
    }

    /// Get images usage details for the organization.
    pub fn images(self: Usage, params: Root.UsageImagesParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageImagesResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/images");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageImagesResponse, .GET, full, null, o);
    }

    /// Get moderations usage details for the organization.
    pub fn moderations(self: Usage, params: Root.UsageModerationsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageModerationsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/moderations");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageModerationsResponse, .GET, full, null, o);
    }

    /// Get vector stores usage details for the organization.
    pub fn vectorStores(self: Usage, params: Root.UsageVectorStoresParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageVectorStoresResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/vector_stores");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageVectorStoresResponse, .GET, full, null, o);
    }

    /// Get web search calls usage details for the organization.
    pub fn webSearchCalls(self: Usage, params: Root.UsageWebSearchCallsParams, opts: Client.RequestOptions) Client.Error!std.json.Parsed(Root.UsageWebSearchCallsResponse) {
        const path = try self.client.gpa.dupe(u8, "/organization/usage/web_search_calls");
        defer self.client.gpa.free(path);
        const o = common.adminAuth(opts);
        const full = try common.withQuery(self.client.gpa, path, params);
        defer self.client.gpa.free(full);
        return self.client.request(Root.UsageWebSearchCallsResponse, .GET, full, null, o);
    }
};

/// The unit of the `quantity` value. If no single supported unit applies to the
/// result, this field is `null`.
pub const CostQuantityUnit = std.json.Value;

pub const UsageAudioSpeechesResponse = struct {
    data: []const Root.UsageAudioSpeechesResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageAudioSpeechesResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageAudioSpeechesResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageAudioSpeechesResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageAudioTranscriptionsResponse = struct {
    data: []const Root.UsageAudioTranscriptionsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageAudioTranscriptionsResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageAudioTranscriptionsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageAudioTranscriptionsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageCodeInterpreterSessionsResponse = struct {
    data: []const Root.UsageCodeInterpreterSessionsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageCodeInterpreterSessionsResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageCodeInterpreterSessionsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageCodeInterpreterSessionsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageCompletionsResponse = struct {
    data: []const Root.UsageCompletionsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageCompletionsResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageCompletionsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageCompletionsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageCostsResponse = struct {
    data: []const Root.UsageCostsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageCostsResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageCostsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageCostsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageDecisionsResponse = struct {
    data: []const Root.UsageDecisionsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageDecisionsResponse.Data.Result,
        start_time: i64,

        /// The aggregated Decisions API usage details of the specific time bucket.
        pub const Result = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.decisions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };
    };
};

pub const UsageEmbeddingsResponse = struct {
    data: []const Root.UsageEmbeddingsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageEmbeddingsResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageEmbeddingsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageEmbeddingsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageFileSearchCallsResponse = struct {
    data: []const Root.UsageFileSearchCallsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageFileSearchCallsResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageFileSearchCallsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageFileSearchCallsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageImagesResponse = struct {
    data: []const Root.UsageImagesResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageImagesResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageImagesResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageImagesResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageModerationsResponse = struct {
    data: []const Root.UsageModerationsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageModerationsResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageModerationsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageModerationsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageVectorStoresResponse = struct {
    data: []const Root.UsageVectorStoresResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageVectorStoresResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageVectorStoresResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageVectorStoresResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageWebSearchCallsResponse = struct {
    data: []const Root.UsageWebSearchCallsResponse.Data,
    has_more: bool,
    next_page: ?[]const u8 = null,
    object: []const u8 = "page",

    pub const Data = struct {
        end_time: i64,
        object: []const u8 = "bucket",
        results: []const Root.UsageWebSearchCallsResponse.Data.Result,
        start_time: i64,

        pub const Result = struct {
            input_tokens: ?i64 = null,
            num_model_requests: ?i64 = null,
            object: ?[]const u8 = null,
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: ?i64 = null,
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            user_id: ?[]const u8 = null,
            /// The number of images processed.
            images: ?i64 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// The number of characters processed.
            characters: ?i64 = null,
            /// The number of seconds processed.
            seconds: ?f64 = null,
            /// The vector stores usage in bytes.
            usage_bytes: ?f64 = null,
            /// The number of code interpreter sessions.
            num_sessions: ?i64 = null,
            num_requests: ?i64 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// The monetary value in its associated currency.
            amount: ?Root.UsageWebSearchCallsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
        };

        /// The aggregated completions usage details of the specific time bucket.
        pub const OrganizationUsageCompletionsResult = struct {
            /// The aggregated number of input tokens used, including cached and cache-write
            /// tokens. This includes text, audio, and image tokens. For customers subscribed to
            /// Scale Tier, this includes Scale Tier tokens.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.completions.result",
            /// The aggregated number of output tokens used across text, audio, and image
            /// outputs. For customers subscribed to Scale Tier, this includes Scale Tier
            /// tokens.
            output_tokens: i64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=batch`, this field tells whether the grouped usage result is
            /// batch or not.
            batch: ?bool = null,
            /// The aggregated number of uncached audio input tokens used.
            input_audio_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 12-hour
            /// retention period.
            input_cache_write_12h_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache with a 30-minute
            /// retention period. May be absent or null for older responses.
            input_cache_write_30m_tokens: ?i64 = null,
            /// The aggregated number of input tokens written to the cache across 30-minute and
            /// 12-hour retention periods.
            input_cache_write_tokens: ?i64 = null,
            /// The aggregated number of cached audio input tokens used.
            input_cached_audio_tokens: ?i64 = null,
            /// The aggregated number of cached image input tokens used.
            input_cached_image_tokens: ?i64 = null,
            /// The aggregated number of cached text input tokens used.
            input_cached_text_tokens: ?i64 = null,
            /// The aggregated number of cached input tokens used across text, audio, and image
            /// inputs. For customers subscribed to Scale Tier, this includes Scale Tier tokens.
            input_cached_tokens: ?i64 = null,
            /// The aggregated number of uncached image input tokens used.
            input_image_tokens: ?i64 = null,
            /// The aggregated number of uncached text input tokens used, excluding cache-write
            /// tokens.
            input_text_tokens: ?i64 = null,
            /// The aggregated number of uncached input tokens used across text, audio, and
            /// image inputs, excluding cache-write tokens.
            input_uncached_tokens: ?i64 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// The aggregated number of audio output tokens used.
            output_audio_tokens: ?i64 = null,
            /// The aggregated number of image output tokens used.
            output_image_tokens: ?i64 = null,
            /// The aggregated number of text output tokens used.
            output_text_tokens: ?i64 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=service_tier`, this field provides the service tier of the
            /// grouped usage result.
            service_tier: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated embeddings usage details of the specific time bucket.
        pub const OrganizationUsageEmbeddingsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.embeddings.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated moderations usage details of the specific time bucket.
        pub const OrganizationUsageModerationsResult = struct {
            /// The aggregated number of input tokens used.
            input_tokens: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.moderations.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated images usage details of the specific time bucket.
        pub const OrganizationUsageImagesResult = struct {
            /// The number of images processed.
            images: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.images.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=size`, this field provides the image size of the grouped usage
            /// result.
            size: ?[]const u8 = null,
            /// When `group_by=source`, this field provides the source of the grouped usage
            /// result, possible values are `image.generation`, `image.edit`, `image.variation`.
            source: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio speeches usage details of the specific time bucket.
        pub const OrganizationUsageAudioSpeechesResult = struct {
            /// The number of characters processed.
            characters: i64,
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_speeches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated audio transcriptions usage details of the specific time bucket.
        pub const OrganizationUsageAudioTranscriptionsResult = struct {
            /// The count of requests made to the model.
            num_model_requests: i64,
            object: []const u8 = "organization.usage.audio_transcriptions.result",
            /// The number of seconds processed.
            seconds: f64,
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated vector stores usage details of the specific time bucket.
        pub const OrganizationUsageVectorStoresResult = struct {
            object: []const u8 = "organization.usage.vector_stores.result",
            /// The vector stores usage in bytes.
            usage_bytes: f64,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated code interpreter sessions usage details of the specific time
        /// bucket.
        pub const OrganizationUsageCodeInterpreterSessionsResult = struct {
            /// The number of code interpreter sessions.
            num_sessions: i64,
            object: []const u8 = "organization.usage.code_interpreter_sessions.result",
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
        };

        /// The aggregated file search calls usage details of the specific time bucket.
        pub const OrganizationUsageFileSearchesResult = struct {
            /// The count of file search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.file_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
            /// When `group_by=vector_store_id`, this field provides the vector store ID of the
            /// grouped usage result.
            vector_store_id: ?[]const u8 = null,
        };

        /// The aggregated web search calls usage details of the specific time bucket.
        pub const OrganizationUsageWebSearchesResult = struct {
            /// The count of model requests.
            num_model_requests: i64,
            /// The count of web search calls.
            num_requests: i64,
            object: []const u8 = "organization.usage.web_searches.result",
            /// When `group_by=api_key_id`, this field provides the API key ID of the grouped
            /// usage result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=context_level`, this field provides the search context size of
            /// the grouped usage result.
            context_level: ?[]const u8 = null,
            /// When `group_by=model`, this field provides the model name of the grouped usage
            /// result.
            model: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// usage result.
            project_id: ?[]const u8 = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped usage
            /// result.
            user_id: ?[]const u8 = null,
        };

        /// The aggregated costs details of the specific time bucket.
        pub const OrganizationCostsResult = struct {
            object: []const u8 = "organization.costs.result",
            /// The monetary value in its associated currency.
            amount: ?Root.UsageWebSearchCallsResponse.Data.OrganizationCostsResult.Amount = null,
            /// When `group_by=api_key_id`, this field provides the API Key ID of the grouped
            /// costs result.
            api_key_id: ?[]const u8 = null,
            /// When grouped by `api_source`, `agents_api` identifies attributed Agents API
            /// activity and `unlabeled` includes all records without published source
            /// attribution, including historical and unknown origins. Unlabeled does not imply
            /// direct API usage. Without source grouping, this field is null.
            api_source: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the line item of the grouped
            /// costs result.
            line_item: ?[]const u8 = null,
            /// When `group_by=project_id`, this field provides the project ID of the grouped
            /// costs result.
            project_id: ?[]const u8 = null,
            /// When `group_by=line_item`, this field provides the quantity of the grouped costs
            /// result.
            quantity: ?f64 = null,
            /// The unit of the `quantity` value. If no single supported unit applies to the
            /// result, this field is `null`.
            quantity_unit: ?Root.CostQuantityUnit = null,
            /// When `group_by=user_id`, this field provides the user ID of the grouped costs
            /// result.
            user_id: ?[]const u8 = null,

            /// The monetary value in its associated currency.
            pub const Amount = struct {
                /// Lowercase ISO-4217 currency e.g. "usd"
                currency: ?[]const u8 = null,
                /// The numeric value of the cost.
                value: ?f64 = null,
            };
        };
    };
};

pub const UsageAudioSpeechesParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `model` or any combination of them.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// Return only usage for these models.
    models: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
};

pub const UsageAudioTranscriptionsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `model` or any combination of them.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// Return only usage for these models.
    models: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
};

pub const UsageCodeInterpreterSessionsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
};

pub const UsageCompletionsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// If `true`, return batch jobs only. If `false`, return non-batch jobs only. By
    /// default, return both.
    batch: ?bool = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `model`, `batch`, `service_tier`,
    /// `api_source` or any combination of them. When grouped by `api_source`, results
    /// use `agents_api` for attributed Agents API activity and `unlabeled` for all
    /// other activity. Without source grouping, `api_source` is null.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// Return only usage for these models.
    models: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
};

pub const UsageCostsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only costs for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// Width of each time bucket in response. Currently only `1d` is supported, default
    /// to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the costs by the specified fields. Supported fields include `project_id`,
    /// `user_id`, `line_item`, `api_key_id`, and `api_source`. Support for combining
    /// `user_id` with `project_id` grouping or the `project_ids` filter depends on the
    /// organization and requested time range. Unsupported combinations return HTTP 400.
    /// When grouped by `api_source`, results use `agents_api` for attributed Agents API
    /// activity and `unlabeled` for all other activity. Without source grouping,
    /// `api_source` is null.
    group_by: ?[]const []const u8 = null,
    /// A limit on the number of buckets to be returned. Limit can range between 1 and
    /// 180, and the default is 7.
    limit: ?i64 = null,
    /// Return only costs for these exact line item names. Each value must match the
    /// complete `line_item` value, for example `gpt-6.2-astra, input_tokens`.
    line_items: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only costs for these projects.
    project_ids: ?[]const []const u8 = null,
};

pub const UsageDecisionsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// If `true`, return batch jobs only. If `false`, return non-batch jobs only. By
    /// default, return both.
    batch: ?bool = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `model`, `batch`, `service_tier`,
    /// `api_source` or any combination of them. When grouped by `api_source`, results
    /// use `agents_api` for attributed Agents API activity and `unlabeled` for all
    /// other activity. Without source grouping, `api_source` is null.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// Return only usage for these models.
    models: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
};

pub const UsageEmbeddingsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `model` or any combination of them.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// Return only usage for these models.
    models: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
};

pub const UsageFileSearchCallsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `vector_store_id` or any combination of
    /// them.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
    /// Return only usage for these vector stores.
    vector_store_ids: ?[]const []const u8 = null,
};

pub const UsageImagesParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `model`, `size`, `source` or any
    /// combination of them.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// Return only usage for these models.
    models: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usages for these image sizes. Possible values are `256x256`,
    /// `512x512`, `1024x1024`, `1792x1792`, `1024x1792` or any combination of them.
    sizes: ?[]const []const u8 = null,
    /// Return only usages for these sources. Possible values are `image.generation`,
    /// `image.edit`, `image.variation` or any combination of them.
    sources: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
};

pub const UsageModerationsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `model` or any combination of them.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// Return only usage for these models.
    models: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
};

pub const UsageVectorStoresParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
};

pub const UsageWebSearchCallsParams = struct {
    /// Start time (Unix seconds) of the query time range, inclusive.
    start_time: i64,
    /// Return only usage for these API keys.
    api_key_ids: ?[]const []const u8 = null,
    /// Width of each time bucket in response. Currently `1m`, `1h` and `1d` are
    /// supported, default to `1d`.
    bucket_width: ?[]const u8 = null,
    /// Return only web search usage for these context levels.
    context_levels: ?[]const []const u8 = null,
    /// End time (Unix seconds) of the query time range, exclusive.
    end_time: ?i64 = null,
    /// Group the usage data by the specified fields. Support fields include
    /// `project_id`, `user_id`, `api_key_id`, `model`, `context_level`, `api_source` or
    /// any combination of them. When grouped by `api_source`, results use `agents_api`
    /// for attributed Agents API activity and `unlabeled` for all other activity.
    /// Without source grouping, `api_source` is null.
    group_by: ?[]const []const u8 = null,
    /// Specifies the number of buckets to return.
    ///
    /// - `bucket_width=1d`: default: 7, max: 31
    /// - `bucket_width=1h`: default: 24, max: 168
    /// - `bucket_width=1m`: default: 60, max: 1440
    limit: ?i64 = null,
    /// Return only usage for these models.
    models: ?[]const []const u8 = null,
    /// A cursor for use in pagination. Corresponding to the `next_page` field from the
    /// previous response.
    page: ?[]const u8 = null,
    /// Return only usage for these projects.
    project_ids: ?[]const []const u8 = null,
    /// Return only usage for these users.
    user_ids: ?[]const []const u8 = null,
};
