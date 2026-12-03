# openai-node to zigai

How each openai-node feature maps to zigai. Realtime and Live are in [realtime.md](realtime.md).

| openai-node | zigai |
| --- | --- |
| `new OpenAI({ apiKey, organization, project, baseURL, maxRetries, defaultHeaders })` | `Client.init(gpa, io, .{ ... })` |
| Reads `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `OPENAI_ORG_ID`, `OPENAI_PROJECT_ID` | `Client.initFromEnv(gpa, io, environ_map, .{})` |
| `client.chat.completions.create()` (with `stream: true`) | `client.chat().completions().create()` / `.createStream()` |
| `client.responses.create / retrieve / cancel / delete` | `client.responses().create()` / `.createStream()` / `.retrieve()` / `.cancel()` / `.delete()` |
| `client.embeddings.create()` (base64 by default, decoded to floats) | `client.embeddings().create()` |
| `client.models.list / retrieve / delete` | `client.models().list()` / `.retrieve()` / `.delete()` |
| `client.admin.organization.*` (projects, users, groups, roles, invites, API keys, certificates, usage, costs, audit logs, spend limits and alerts, health alerts, data retention, external keys and storage, workload identity) | `client.admin().organization().*()`, authenticated with `admin_api_key` / `OPENAI_ADMIN_KEY` |
| `client.skills` (with `content` and `versions`) | `client.skills()` |
| `client.safety.alerts / cases` | `client.safety().alerts()` / `.cases()` |
| `client.decisions.create()` | `client.decisions().create()` |
| `client.contentProvenanceChecks.create()` | `client.contentProvenanceChecks().create()` |
| `client.files.create / retrieve / list / delete / content / waitForProcessing` | `client.files()` |
| `client.uploads.create / cancel / complete`, `uploads.parts.create` | `client.uploads()` |
| `client.images.generate / edit / createVariation` (with `stream: true`) | `client.images()`, plus `.generateStream()` / `.editStream()` |
| `client.audio.speech / transcriptions / translations / voices / voiceConsents` | `client.audio()` |
| `client.videos.*` (create, retrieve, list, delete, downloadContent, edit, extend, remix, characters) | `client.videos()` |
| `client.vectorStores` (+ `.files`, `.fileBatches`, `.search`, poll helpers) | `client.vectorStores()` |
| `client.containers` (+ `.files`, `.files.content`) | `client.containers()` |
| `client.conversations` (+ `.items`) | `client.conversations()` |
| `client.beta.assistants`, `client.beta.threads` (+ `.messages`, `.runs`, `.runs.steps`, streaming and poll helpers) | `client.beta()` |
| Auto retries (2 by default) on 408, 409, 429, 5xx and connection errors, with `retry-after`, `retry-after-ms`, `x-should-retry` and exponential backoff with jitter | Same, in `retry.zig` |
| `BadRequestError`, `AuthenticationError`, `RateLimitError`... | `error.BadRequest`, `error.Authentication`, `error.RateLimit`... plus `ErrorInfo` for message, type, code, param and request id |
| `Stream<T>` over server-sent events | `sse.Stream(T)` |
| `apiKey: async () => fetchKey()` (called before each request) | `.api_key_provider = .{ .ctx = ..., .getFn = ... }` |
| Sign in with ChatGPT (OpenAI's open-source token sharing flow) | `chatgpt_auth.SignIn`, `.CallbackServer`, `.Session` |
| Per-request options | `RequestOptions{ .max_retries, .extra_headers, .error_info, .timeout_ms, .response_info }` |
| `timeout` (10 minutes by default), retried on timeout | `Options.timeout_ms` / `RequestOptions.timeout_ms`, `error.Timeout` |
| Auto-paginating `for await (const x of client.x.list())`, `CursorPage` | `client.list(T, path, params, opts)` iterator, `client.getList()`, `pagination.CursorPage(T)` |
| `toFile()` and multipart uploads | `multipart.File`, `client.postMultipart(T, path, params, opts)` |
| `logLevel`, `logger`, `OPENAI_LOG` | `Options.log_level`, `Options.logger`, `OPENAI_LOG` |
| `.withResponse()` / `.asResponse()` | `RequestOptions.response_info`, or `client.send()` for the raw body |
| `client.webhooks.unwrap / verifySignature`, `OPENAI_WEBHOOK_SECRET` | `client.unwrapWebhook()` / `client.verifyWebhook()`, `webhooks.zig` |
