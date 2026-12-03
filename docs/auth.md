# Auth

zigai supports four ways to authenticate.

| Option | Use it when |
| --- | --- |
| `api_key` or `OPENAI_API_KEY` | You have a normal OpenAI API key |
| `admin_api_key` or `OPENAI_ADMIN_KEY` | You call the Admin API |
| `api_key_provider` | You fetch or rotate keys at runtime |
| Sign in with ChatGPT | Users run requests on their own ChatGPT plan |

## API key

```zig
var client = try zigai.Client.init(gpa, io, .{ .api_key = "sk-..." });
// or read OPENAI_API_KEY and friends from the environment:
var client = try zigai.Client.initFromEnv(gpa, io, environ_map, .{});
```

## Fetching a key per request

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

## Sign in with ChatGPT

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
