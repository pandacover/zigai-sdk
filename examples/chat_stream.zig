//! zig build run-chat_stream -- "your prompt"
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const prompt = if (args.len > 1) args[1] else "Count from 1 to 5.";

    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();

    var stream = try client.chat().completions().createStream(.{
        .model = "gpt-4o-mini",
        .messages = &.{.user(prompt)},
    }, .{});
    defer stream.deinit();

    var buf: [256]u8 = undefined;
    var stdout: std.Io.File.Writer = .init(.stdout(), init.io, &buf);
    const out = &stdout.interface;
    while (try stream.next()) |chunk| {
        defer chunk.deinit();
        if (chunk.value.text()) |t| {
            try out.writeAll(t);
            try out.flush();
        }
    }
    try out.writeAll("\n");
    try out.flush();
}
