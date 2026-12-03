//! zig build run-chatgpt_sign_in
//!
//! Signs in with ChatGPT, then lists models on the user's plan.
//!
//! Files kept in the current directory:
//! - `.zigai-host-id`: this machine's `ext_agent_host_id`, made once.
//! - `.zigai-client-id`: the `oaiapp_` id OpenAI issued to this app. Kept
//!   even when tokens are cleared, so later sign-ins reuse it instead of
//!   registering a new app.
//! - `.zigai-chatgpt-auth.json`: the tokens (0600). Deleted when they stop
//!   working.
const std = @import("std");
const zigai = @import("zigai");
const siwc = zigai.chatgpt_auth;

const host_id_file = ".zigai-host-id";
const client_id_file = ".zigai-client-id";
const creds_file = ".zigai-chatgpt-auth.json";

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;
    const cwd = std.Io.Dir.cwd();

    const creds = siwc.Credentials.load(gpa, io, cwd, creds_file) catch |err| switch (err) {
        // No tokens yet, or they were cleared: sign in.
        error.FileNotFound => try signIn(gpa, io, cwd),
        // A broken file is a bug to look at, not a reason to register again.
        else => return err,
    };

    // The session saves rotated tokens to the file and locks it while
    // refreshing, so two copies of this program cannot race each other.
    var session = try siwc.Session.init(gpa, io, creds, .{
        .store = .{ .dir = cwd, .sub_path = creds_file },
    });
    defer session.deinit();

    var client = try zigai.Client.init(gpa, io, .{ .api_key_provider = session.apiKeyProvider() });
    defer client.deinit();

    const list = client.models().list(.{}) catch |err| {
        if (session.lastError()) |e| if (siwc.isTerminal(e)) {
            // The tokens are dead. Drop them but keep the client id, then
            // run again to sign in with the same app registration.
            cwd.deleteFile(io, creds_file) catch {};
            std.debug.print("Sign-in expired ({t}). Run again to sign in.\n", .{e});
            return;
        };
        return err;
    };
    defer list.deinit();
    for (list.value.data) |m| std.debug.print("{s}\n", .{m.id});
}

fn signIn(gpa: std.mem.Allocator, io: std.Io, cwd: std.Io.Dir) !siwc.Credentials {
    var host_buf: [64]u8 = undefined;
    const host_id = cwd.readFile(io, host_id_file, &host_buf) catch |err| switch (err) {
        error.FileNotFound => blk: {
            const id = siwc.newHostId(io);
            try cwd.writeFile(io, .{ .sub_path = host_id_file, .data = &id });
            @memcpy(host_buf[0..id.len], &id);
            break :blk host_buf[0..id.len];
        },
        else => return err,
    };

    // Reuse the issued client id when we have one; register only once.
    var id_buf: [256]u8 = undefined;
    const client_id: ?[]const u8 = cwd.readFile(io, client_id_file, &id_buf) catch |err| switch (err) {
        error.FileNotFound => null,
        else => return err,
    };

    // Listen before opening the browser.
    var server = try siwc.CallbackServer.listen(io, siwc.default_port);
    defer server.deinit(io);
    var sign_in = try siwc.SignIn.init(gpa, io, .{
        .client_id = client_id,
        .app_name = "zigai example",
        .host_id = host_id,
    });
    defer sign_in.deinit();
    std.debug.print("Open this URL to continue with ChatGPT:\n{s}\n", .{sign_in.url});

    var cb = try server.wait(io, &sign_in, .{});
    defer cb.deinit(gpa);
    if (client_id == null) try cwd.writeFile(io, .{ .sub_path = client_id_file, .data = cb.client_id });

    var http: zigai.transport.StdTransport = .init(gpa, io);
    defer http.deinit();
    var creds = try sign_in.exchange(io, http.transport(), &cb, .{});
    errdefer creds.deinit(gpa);
    try creds.save(gpa, io, cwd, creds_file);
    return creds;
}
