# Realtime and Live

Ported from openai-node's `client.realtime`, `openai/realtime/ws` and `client.live`.

WebSocket connections use a small RFC 6455 client in `src/websocket.zig`. It sends the upgrade through `std.http.Client`, so `wss://` works over TLS with no extra dependencies.

## Mapping

| openai-node | zigai |
| --- | --- |
| `new OpenAIRealtimeWS({ model }, client)` | `realtime.connect(.{ .model = "gpt-realtime" }, .{})` |
| `{ intent: 'transcription' }` / `{ callID }` | `.{ .intent = .transcription }` / `.{ .call_id = "rtc_..." }` |
| `buildRealtimeURL` option | `SocketOptions{ .url = "wss://..." }` |
| `rt.send(event)` | `conn.send(rt.SessionUpdateEvent{ ... })` or `conn.sendRaw(json)` |
| `rt.on('event', ...)` | `while (try conn.next()) |ev| { ... }` with `ev.is("...")` and `ev.as(T)` |
| `client.realtime.clientSecrets.create()` | `realtime.clientSecrets().create()` |
| `client.realtime.calls.create / accept / hangup / refer / reject` | `realtime.calls().create()` / `.accept()` / `.hangup()` / `.refer()` / `.reject()` |
| `client.realtime.translations.clientSecrets.create()` | `realtime.translations().clientSecrets().create()` |
| Realtime translation WebSocket | `realtime.connectTranslation(model, .{})` |
| `client.live.create()` | `live.create()` |
| `client.live.sessions.accept / fork / hangup / refer / reject / downloadRecording` | `live.sessions().accept()` and so on |
| `new LiveWS(client)` | `live.connect(.{})` |
| Live sideband and fork sockets | `live.connectSideband(id, .{})` / `live.connectFork(id, .{})` |

Get the resources from a client like this:

```zig
var realtime: zigai.realtime.Realtime = .{ .client = &client };
var live: zigai.live.Live = .{ .client = &client };
```

## Realtime example

```zig
const rt = zigai.realtime;
var conn = try realtime.connect(.{ .model = "gpt-realtime" }, .{});
defer conn.deinit();

try conn.send(rt.SessionUpdateEvent{ .session = .{ .output_modalities = &.{"text"} } });
try conn.sendUserText("Hello!");
try conn.send(rt.ResponseCreateEvent{});

while (try conn.next()) |event| {
    var ev = event;
    defer ev.deinit();
    if (ev.is("response.output_text.delta")) {
        std.debug.print("{s}", .{(try ev.as(rt.ResponseDeltaEvent)).delta});
    } else if (ev.is("response.done")) break;
}
```

Send audio with `conn.appendInputAudio(pcm_bytes)`. It base64-encodes the bytes for you.

## Live example

```zig
const lv = zigai.live;
var conn = try live.connect(.{});
defer conn.deinit();
try conn.send(lv.SessionStartEvent{ .session = .{ .model = "gpt-live-1" } });

while (try conn.next()) |msg| switch (msg) {
    .event => |event| {
        var ev = event;
        defer ev.deinit();
        if (ev.is("session.output_transcript.delta")) { ... }
    },
    .raw => |r| { ... }, // binary frames or non-JSON text
};
```

## Errors

Server `error` events come back from `next()` like any other event. Parse them with `ev.as(rt.ErrorEvent)` or `ev.as(lv.ErrorEvent)`.

If the server refuses the upgrade, `connect` fails with the usual status errors (`error.Authentication`, `error.RateLimit`...). Pass `SocketOptions{ .error_info = &info }` to get the message.

Text frames that are not valid events do not end the session. Realtime `next()` skips them and counts them in `conn.socket.invalid_events`. Live `next()` returns them as `.raw`.

## Threads and timeouts

One thread can block in `next()` while other threads call `send()` (for example to stream microphone audio). All frames, including automatic pong and close replies, are written under one lock. Do not call `next()` from two threads at once.

`SocketOptions.handshake_timeout_ms` (default 30 s) bounds the upgrade, and `close_timeout_ms` (default 2 s) bounds how long `deinit` waits for the server's close reply. For your own read timeout, call `conn.interrupt()` from another thread to wake a blocked `next()`.

Sockets reuse the client's `std.http.Client`, so the CA bundle and proxy settings load once.

## Not yet ported

Automatic reconnects (openai-node's `reconnect` option), Azure deployment routing, and the browser-only WebRTC helpers. Events are pull-based (`next()`) rather than callback-based.
