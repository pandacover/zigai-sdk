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
| Auto retries (2 by default) on 408, 409, 429, 5xx and connection errors, with `retry-after`, `retry-after-ms`, `x-should-retry` and exponential backoff with jitter | Same, in `retry.zig` |
| `BadRequestError`, `AuthenticationError`, `RateLimitError`... | `error.BadRequest`, `error.Authentication`, `error.RateLimit`... plus `ErrorInfo` for message, type, code, param and request id |
| `Stream<T>` over server-sent events | `sse.Stream(T)` |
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

Request timeouts, pagination helpers, file uploads (files, audio, images), and the other API resources (batches, fine-tuning, vector stores, assistants, realtime, webhooks).
