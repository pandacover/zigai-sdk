//! zig build run-realtime -- "your prompt"
//!
//! Opens a Realtime WebSocket, asks for a text-only reply and prints it as
//! it streams in.
const std = @import("std");
const zigai = @import("zigai");
const rt = zigai.realtime;

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const prompt = if (args.len > 1) args[1] else "Say hello in three languages.";

    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();
    const realtime: rt.Realtime = .{ .client = &client };

    var conn = try realtime.connect(.{ .model = "gpt-realtime" }, .{});
    defer conn.deinit();

    try conn.send(rt.SessionUpdateEvent{ .session = .{ .output_modalities = &.{"text"} } });
    try conn.sendUserText(prompt);
    try conn.send(rt.ResponseCreateEvent{});

    var buf: [256]u8 = undefined;
    var stdout: std.Io.File.Writer = .init(.stdout(), init.io, &buf);
    const out = &stdout.interface;

    while (try conn.next()) |event| {
        var ev = event;
        defer ev.deinit();
        if (ev.is("response.output_text.delta")) {
            try out.writeAll((try ev.as(rt.ResponseDeltaEvent)).delta);
            try out.flush();
        } else if (ev.is("error")) {
            const e = try ev.as(rt.ErrorEvent);
            std.log.err("realtime error: {s}", .{e.@"error".message});
            break;
        } else if (ev.is("response.done")) {
            break;
        }
    }
    try out.writeAll("\n");
    try out.flush();
}
