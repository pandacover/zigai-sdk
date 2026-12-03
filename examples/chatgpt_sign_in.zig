//! zig build run-chatgpt_sign_in
//!
//! Signs in with ChatGPT (first run registers this app and opens a browser
//! sign-in), saves the credentials, then lists models on the user's plan.
const std = @import("std");
const zigai = @import("zigai");
const siwc = zigai.chatgpt_auth;

const host_id_file = ".zigai-host-id";
const creds_file = ".zigai-chatgpt-auth.json";

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;
    const cwd = std.Io.Dir.cwd();

    const creds = siwc.Credentials.load(gpa, io, cwd, creds_file) catch try signIn(gpa, io, cwd);

    var store: Store = .{ .gpa = gpa, .io = io, .dir = cwd };
    var session = try siwc.Session.init(gpa, io, creds, .{
        .on_update = .{ .ctx = &store, .func = Store.save },
    });
    defer session.deinit();

    var client = try zigai.Client.init(gpa, io, .{ .api_key_provider = session.apiKeyProvider() });
    defer client.deinit();

    const list = try client.models().list(.{});
    defer list.deinit();
    for (list.value.data) |m| std.debug.print("{s}\n", .{m.id});
}

fn signIn(gpa: std.mem.Allocator, io: std.Io, cwd: std.Io.Dir) !siwc.Credentials {
    // One stable host id per machine.
    var host_buf: [64]u8 = undefined;
    const host_id = cwd.readFile(io, host_id_file, &host_buf) catch blk: {
        const id = siwc.newHostId(io);
        try cwd.writeFile(io, .{ .sub_path = host_id_file, .data = &id });
        @memcpy(host_buf[0..id.len], &id);
        break :blk host_buf[0..id.len];
    };

    // Listen before opening the browser.
    var server = try siwc.CallbackServer.listen(io, siwc.default_port);
    defer server.deinit(io);
    var sign_in = try siwc.SignIn.init(gpa, io, .{ .app_name = "zigai example", .host_id = host_id });
    defer sign_in.deinit();
    std.debug.print("Open this URL to continue with ChatGPT:\n{s}\n", .{sign_in.url});

    var cb = try server.wait(io, &sign_in);
    defer cb.deinit(gpa);
    var http: zigai.transport.StdTransport = .init(gpa, io);
    defer http.deinit();
    var creds = try sign_in.exchange(io, http.transport(), &cb, .{});
    errdefer creds.deinit(gpa);
    try creds.save(gpa, io, cwd, creds_file);
    return creds;
}

/// Saves rotated tokens after every refresh.
const Store = struct {
    gpa: std.mem.Allocator,
    io: std.Io,
    dir: std.Io.Dir,

    fn save(ctx: ?*anyopaque, creds: *const siwc.Credentials) void {
        const self: *Store = @ptrCast(@alignCast(ctx.?));
        creds.save(self.gpa, self.io, self.dir, creds_file) catch |err|
            std.debug.print("could not save credentials: {t}\n", .{err});
    }
};
