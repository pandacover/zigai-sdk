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
| `client.files.create / retrieve / list / delete / content / waitForProcessing` | `zigai.files.Files` |
| `client.uploads.create / cancel / complete`, `uploads.parts.create` | `zigai.uploads.Uploads` |
| `client.images.generate / edit / createVariation` (with `stream: true`) | `zigai.images.Images`, plus `.generateStream()` / `.editStream()` |
| `client.audio.speech / transcriptions / translations / voices / voiceConsents` | `zigai.audio.Audio` |
| `client.videos.*` (create, retrieve, list, delete, downloadContent, edit, extend, remix, characters) | `zigai.videos.Videos` |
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

Request timeouts, pagination helpers, file uploads (files, audio, images), and the other API resources (batches, fine-tuning, vector stores, assistants, realtime, webhooks).
