# Guide

Short recipes for common tasks. Auth is in [auth.md](auth.md).

## Streaming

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

## Files and media

Uploads are sent as multipart/form-data. Binary downloads return owned bytes, or a raw response (the `*Response` variants) to read large bodies as they arrive.

```zig
const files = client.files();
const f = try files.create(.{
    .file = .{ .filename = "batch.jsonl", .data = jsonl_bytes },
    .purpose = .batch,
}, .{});
defer f.deinit();

const audio = client.audio();
const t = try audio.transcriptions().create(.{
    .file = .{ .filename = "talk.mp3", .data = mp3_bytes, .content_type = "audio/mpeg" },
    .model = "gpt-4o-transcribe",
}, .{});
defer t.deinit();
std.debug.print("{s}\n", .{t.value.text});
```

## Errors

```zig
var info: zigai.ErrorInfo = .{};
defer info.deinit();
const res = client.models().retrieve("nope", .{ .error_info = &info }) catch |err| {
    // err == error.NotFound, info.message, info.code, info.request_id are set
    return err;
};
```

## Pagination

```zig
var it = client.list(MyItem, "/things", zigai.pagination.CursorParams{ .limit = 100 }, .{});
defer it.deinit();
while (try it.next()) |item| {
    // `item` is valid until the next page is fetched.
}
```

## File uploads

```zig
const file = try zigai.multipart.File.fromPath(gpa, io, "data.jsonl", .limited(512 << 20));
defer file.deinit(gpa);
const res = try client.postMultipart(MyFile, "/files", .{ .file = file, .purpose = "batch" }, .{});
defer res.deinit();
```

## Timeouts, logging and raw responses

```zig
var client = try zigai.Client.init(gpa, io, .{ .api_key = key, .timeout_ms = 30_000, .log_level = .info });
var info: zigai.ResponseInfo = .{};
defer info.deinit();
const models = try client.models().list(.{ .timeout_ms = 5_000, .response_info = &info });
// info.status, info.request_id, info.header("openai-processing-ms")
```

Non-streaming responses are parsed straight from the socket, so large bodies are not buffered twice.

## Webhooks

```zig
const event = try client.unwrapWebhook(zigai.webhooks.Event, body, request_headers, null, .{});
defer event.deinit();
// event.value.type, e.g. "response.completed"
```

## Admin API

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

## Testing your code

`transport.MockTransport` lets you queue canned responses and inspect the requests the client sent. Pass it as `.transport` in the client options.

## Not yet ported

Assistant streams give typed events (use `appendText` to rebuild message text) but not openai-node's snapshot helpers like `finalRun()` and `finalMessages()`. Container file uploads from raw bytes and vector store `upload` helpers are not wired to `multipart.zig` yet; today they take a `file_id` from the Files API.
