# zigai-sdk

An OpenAI API client for Zig, ported from the official [openai-node](https://github.com/openai/openai-node) SDK.

Requires Zig 0.17.1 or newer.

## What is included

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
| `client.files.create / retrieve / list / delete / content / waitForProcessing` | `zigai.files.Files` |
| `client.uploads.create / cancel / complete`, `uploads.parts.create` | `zigai.uploads.Uploads` |
| `client.images.generate / edit / createVariation` (with `stream: true`) | `zigai.images.Images`, plus `.generateStream()` / `.editStream()` |
| `client.audio.speech / transcriptions / translations / voices / voiceConsents` | `zigai.audio.Audio` |
| `client.videos.*` (create, retrieve, list, delete, downloadContent, edit, extend, remix, characters) | `zigai.videos.Videos` |
| `client.vectorStores` (+ `.files`, `.fileBatches`, `.search`, poll helpers) | `zigai.vector_stores.VectorStores{ .client = &client }` |
| `client.containers` (+ `.files`, `.files.content`) | `zigai.containers.Containers{ .client = &client }` |
| `client.conversations` (+ `.items`) | `zigai.conversations.Conversations{ .client = &client }` |
| `client.beta.assistants`, `client.beta.threads` (+ `.messages`, `.runs`, `.runs.steps`, streaming and poll helpers) | `zigai.beta.Beta{ .client = &client }` |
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

## Install

```sh
zig fetch --save git+https://github.com/pandacover/zigai-sdk
```

```zig
// build.zig
const zigai = b.dependency("zigai", .{ .target = target, .optimize = optimize });
exe.root_module.addImport("zigai", zigai.module("zigai"));
```

## Usage

```zig
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();

    const completion = try client.chat().completions().create(.{
        .model = "gpt-4o-mini",
        .messages = &.{ .system("Be brief."), .user("Hello!") },
    }, .{});
    defer completion.deinit();

    std.debug.print("{s}\n", .{completion.value.text() orelse ""});
}
```

### Streaming

```zig
var stream = try client.chat().completions().createStream(.{
    .model = "gpt-4o-mini",
    .messages = &.{.user("Count to 5")},
}, .{});
defer stream.deinit();

while (try stream.next()) |chunk| {
    defer chunk.deinit();
    if (chunk.value.text()) |t| std.debug.print("{s}", .{t});
}
```

### Files and media

Uploads are sent as multipart/form-data. Binary downloads return owned bytes, or a raw response (the `*Response` variants) to read large bodies as they arrive.

```zig
const files: zigai.files.Files = .{ .client = &client };
const f = try files.create(.{
    .file = .{ .filename = "batch.jsonl", .data = jsonl_bytes },
    .purpose = .batch,
}, .{});
defer f.deinit();

const audio: zigai.audio.Audio = .{ .client = &client };
const t = try audio.transcriptions().create(.{
    .file = .{ .filename = "talk.mp3", .data = mp3_bytes, .content_type = "audio/mpeg" },
    .model = "gpt-4o-transcribe",
}, .{});
defer t.deinit();
std.debug.print("{s}\n", .{t.value.text});
```

### Errors

```zig
var info: zigai.ErrorInfo = .{};
defer info.deinit();
const res = client.models().retrieve("nope", .{ .error_info = &info }) catch |err| {
    // err == error.NotFound, info.message, info.code, info.request_id are set
    return err;
};
```

### Pagination

```zig
var it = client.list(MyItem, "/things", zigai.pagination.CursorParams{ .limit = 100 }, .{});
defer it.deinit();
while (try it.next()) |item| {
    // `item` is valid until the next page is fetched.
}
```

### File uploads

```zig
const file = try zigai.multipart.File.fromPath(gpa, io, "data.jsonl", .limited(512 << 20));
defer file.deinit(gpa);
const res = try client.postMultipart(MyFile, "/files", .{ .file = file, .purpose = "batch" }, .{});
defer res.deinit();
```

### Timeouts, logging and raw responses

```zig
var client = try zigai.Client.init(gpa, io, .{ .api_key = key, .timeout_ms = 30_000, .log_level = .info });
var info: zigai.ResponseInfo = .{};
defer info.deinit();
const models = try client.models().list(.{ .timeout_ms = 5_000, .response_info = &info });
// info.status, info.request_id, info.header("openai-processing-ms")
```

Non-streaming responses are parsed straight from the socket, so large bodies are not buffered twice.

### Webhooks

```zig
const event = try client.unwrapWebhook(zigai.webhooks.Event, body, request_headers, null, .{});
defer event.deinit();
// event.value.type, e.g. "response.completed"
```

### Fetching a key per request

Pass `api_key_provider` instead of `api_key`. It runs before every attempt, retries included, so it can hand back a freshly rotated key or token.

```zig
const Vault = struct {
    fn get(ctx: ?*anyopaque, gpa: std.mem.Allocator) zigai.ApiKeyProvider.GetError![]u8 {
        _ = ctx;
        return gpa.dupe(u8, "sk-from-my-vault");
    }
};
var client = try zigai.Client.init(gpa, io, .{ .api_key_provider = .{ .getFn = Vault.get } });
```

Return `error.ApiKeyUnavailable` if no key can be produced. The request then fails with that error.

### Sign in with ChatGPT

Lets users run requests on their own ChatGPT plan, using [OpenAI's open-source sign-in flow](https://developers.openai.com/siwc/token-sharing-open-source/sign-in). The first sign-in on a host uses `client_id=dynamic_agent_client`, and OpenAI issues your app its own `oaiapp_` client id. Keep that id, even when tokens are cleared, and pass it as `.client_id` for every later sign-in. Never reuse another app's client id.

```zig
const siwc = zigai.chatgpt_auth;

// 1. Listen first, then show the URL.
var server = try siwc.CallbackServer.listen(io, siwc.default_port);
defer server.deinit(io);
var sign_in = try siwc.SignIn.init(gpa, io, .{ .app_name = "My App", .host_id = host_id });
defer sign_in.deinit();
std.debug.print("Open: {s}\n", .{sign_in.url});

// 2. Wait for the redirect and exchange the code.
var cb = try server.wait(io, &sign_in, .{}); // 5 minute timeout by default
defer cb.deinit(gpa);
const creds = try sign_in.exchange(io, http.transport(), &cb, .{});
try creds.save(gpa, io, dir, "auth.json"); // atomic, 0600

// 3. Use it. The session refreshes the token before it expires and saves
//    the rotated tokens, locking the file against other processes.
var session = try siwc.Session.init(gpa, io, creds, .{ .store = .{ .dir = dir, .sub_path = "auth.json" } });
defer session.deinit();
var client = try zigai.Client.init(gpa, io, .{ .api_key_provider = session.apiKeyProvider() });
```

- `host_id` comes from `siwc.newHostId(io)`. Create it once per machine and keep it.
- `exchange` verifies the ID token's RS256 signature against OpenAI's JWKS, plus `iss`, `aud`, `exp` and `nonce`. When reauthorizing, pass `.expected_subject` so a different account is refused.
- `exchange` fails with `error.PlanUsageNotGranted` unless the user granted `chatgpt.tokens.use.direct`.
- `server.wait` ignores requests with the wrong `state` and drops clients that stall, so other pages cannot cancel the sign-in.
- If a refresh fails on a network or server error, the session keeps using the current token while it is valid and backs off. Terminal errors (`siwc.isTerminal`, such as `error.ReauthRequired`) stop all refreshes until `session.replaceCredentials` is called after a new sign-in. `session.lastError()` tells you why a request had no key.
- OpenAI limits plan usage to open-source and local personal projects, plus approved apps. Check their terms before you ship.

See `examples/chatgpt_sign_in.zig` for a full program.

### Testing your code

`transport.MockTransport` lets you queue canned responses and inspect the requests the client sent. Pass it as `.transport` in the client options.

## Examples

```sh
export OPENAI_API_KEY=sk-...
zig build run-chat -- "Tell me a joke"
zig build run-chat_stream
zig build run-responses
zig build run-embeddings
zig build run-models
zig build run-chatgpt_sign_in   # no API key needed
zig build run-assistants
zig build run-vector_stores -- file_abc123 "query"
```

### Admin API

Admin endpoints use a separate admin key. A client can hold both keys, or only the admin key.

```zig
var client = try zigai.Client.init(gpa, io, .{ .admin_api_key = "sk-admin-..." });
const projects = try client.admin().organization().projects().list(.{ .limit = 20 }, .{});
defer projects.deinit();
for (projects.value.data) |p| std.debug.print("{s}\n", .{p.id});
// Pass `projects.value.nextCursor()` as `.after` to get the next page.
```

In request params, a field that openai-node lets you set to `null` is a `?Nullable(T)`: leave it out, send `.null` to reset it, or send `.{ .value = x }`. A field that takes one of several object shapes is a tagged union, such as `.condition = .{ .error_rate = .{ .threshold = 0.1, .window_seconds = 300 } }`, and its `type` is filled in for you.

The admin, skills, safety, decisions and content provenance modules are generated from openai-node's TypeScript sources by `tools/gen_resources.py`:

```sh
python3 tools/gen_resources.py path/to/openai-node/src/resources src/resources
```

## Tests

```sh
zig build test
```

## Not yet ported

Assistant streams give typed events (use `appendText` to rebuild message text) but not openai-node's snapshot helpers like `finalRun()` and `finalMessages()`. Container file uploads from raw bytes and vector store `upload` helpers are not wired to `multipart.zig` yet; today they take a `file_id` from the Files API.
