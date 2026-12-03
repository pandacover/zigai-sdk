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
| Auto retries (2 by default) on 408, 409, 429, 5xx and connection errors, with `retry-after`, `retry-after-ms`, `x-should-retry` and exponential backoff with jitter | Same, in `retry.zig` |
| `BadRequestError`, `AuthenticationError`, `RateLimitError`... | `error.BadRequest`, `error.Authentication`, `error.RateLimit`... plus `ErrorInfo` for message, type, code, param and request id |
| `Stream<T>` over server-sent events | `sse.Stream(T)` |
| `apiKey: async () => fetchKey()` (called before each request) | `.api_key_provider = .{ .ctx = ..., .getFn = ... }` |
| Sign in with ChatGPT (OpenAI's open-source token sharing flow) | `chatgpt_auth.SignIn`, `.CallbackServer`, `.Session` |
| Per-request options | `RequestOptions{ .max_retries, .extra_headers, .error_info }` |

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

### Errors

```zig
var info: zigai.ErrorInfo = .{};
defer info.deinit();
const res = client.models().retrieve("nope", .{ .error_info = &info }) catch |err| {
    // err == error.NotFound, info.message, info.code, info.request_id are set
    return err;
};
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
```

## Tests

```sh
zig build test
```

## Not yet ported

Request timeouts, pagination helpers, file uploads (files, audio, images), and the other API resources (batches, fine-tuning, vector stores, assistants, realtime, webhooks).
