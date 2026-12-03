# zigai

An OpenAI API client for Zig. It is a port of the official [openai-node](https://github.com/openai/openai-node) SDK, with no extra dependencies.

Requires Zig 0.17.1 or newer.

## Install

```sh
zig fetch --save git+https://github.com/pandacover/zigai-sdk
```

Then in `build.zig`:

```zig
const zigai = b.dependency("zigai", .{ .target = target, .optimize = optimize });
exe.root_module.addImport("zigai", zigai.module("zigai"));
```

## Quick example

```zig
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    // Reads OPENAI_API_KEY from the environment.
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

## Features

- Chat completions and Responses, with streaming
- Embeddings, models and moderations
- Files, uploads, images, audio and video
- Batches, fine-tuning and evals
- Vector stores, assistants, threads and conversations
- Realtime and Live over WebSockets
- Admin API, safety and webhooks
- Automatic retries, timeouts, pagination and typed errors

## Auth

- API key: set `OPENAI_API_KEY` or pass `.api_key`.
- Admin key: set `OPENAI_ADMIN_KEY` or pass `.admin_api_key`.
- Key provider: pass `.api_key_provider` to fetch or rotate keys at runtime.
- Sign in with ChatGPT: let users run requests on their own ChatGPT plan.

Details and code are in [docs/auth.md](docs/auth.md).

## Examples

```sh
export OPENAI_API_KEY=sk-...
zig build run-chat -- "Tell me a joke"
```

Other examples: `chat_stream`, `responses`, `embeddings`, `models`, `assistants`, `vector_stores`, `realtime`, `chatgpt_sign_in`. See the [examples](examples) folder.

## Docs

- [Guide](docs/guide.md): streaming, files, errors, pagination, webhooks and more
- [Auth](docs/auth.md): every way to sign in
- [Realtime and Live](docs/realtime.md)
- [openai-node mapping](docs/openai-node-mapping.md): find the zigai name for an openai-node call

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
