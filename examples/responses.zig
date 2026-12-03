//! zig build run-responses -- "your prompt"
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const prompt = if (args.len > 1) args[1] else "Write a haiku about Zig.";

    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();

    const response = try client.responses().create(.{
        .model = "gpt-4.1-mini",
        .instructions = "Answer briefly.",
        .input = .{ .text = prompt },
    }, .{});
    defer response.deinit();

    const text = try response.value.outputText(init.gpa);
    defer init.gpa.free(text);
    std.debug.print("{s}\n", .{text});
}
