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

## Tests

```sh
zig build test
```

## Not yet ported

The other API resources (files, audio, images, batches, fine-tuning, vector stores, assistants, realtime, webhook endpoints).
