# Contributing

Thanks for helping out. Keep changes small and focused.

## Setup

1. Install [Zig 0.17.1](https://ziglang.org/download/).
2. Clone the repo:

```sh
git clone https://github.com/pandacover/zigai-sdk
cd zigai-sdk
```

## Run tests

```sh
zig build test
```

This runs the unit tests and also builds every example. Tests use `transport.MockTransport`, so no API key or network is needed.

To try an example against the real API:

```sh
export OPENAI_API_KEY=sk-...
zig build run-chat -- "Hello"
```

## Branches and pull requests

1. Branch off `main`.
2. Make your change and add tests for it.
3. Run `zig fmt` on the files you changed, then `zig build test`.
4. Open a pull request against `main`. Say what changed and why in a few lines.

## Style

- Format with `zig fmt`.
- Match openai-node names, converted to Zig style (`client.vectorStores()`, `snake_case` fields).
- Return errors, do not panic. Free what you allocate and add `deinit` where needed.
- Keep comments short. Explain why, not what.
- Update the README or `docs/` when you change public behavior.

## Generated code

The admin, skills, safety, decisions and content provenance modules come from openai-node's TypeScript sources. Regenerate them instead of editing by hand:

```sh
python3 tools/gen_resources.py path/to/openai-node/src/resources src/resources
```
