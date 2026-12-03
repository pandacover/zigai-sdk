//! zig build run-assistants -- "your question"
//!
//! Creates an assistant, streams a run on a new thread, then cleans up.
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const question = if (args.len > 1) args[1] else "What is 12 * 34? Use code to check.";

    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();
    const beta: zigai.beta.Beta = .{ .client = &client };

    const assistant = try beta.assistants().create(.{
        .model = "gpt-4o-mini",
        .instructions = "You are a math tutor. Answer briefly.",
        .tools = &.{.codeInterpreter()},
    }, .{});
    defer assistant.deinit();
    defer if (beta.assistants().delete(assistant.value.id, .{})) |d| d.deinit() else |_| {};

    var stream = try beta.threads().createAndRunStream(.{
        .assistant_id = assistant.value.id,
        .thread = .{ .messages = &.{.user(question)} },
    }, .{});
    defer stream.deinit();

    while (try stream.next()) |ev| {
        defer ev.deinit();
        if (ev.value.textDelta()) |t| std.debug.print("{s}", .{t});
        if (ev.value.data == .run and std.mem.eql(u8, ev.value.event, "thread.run.completed")) {
            std.debug.print("\n[run {s} completed]\n", .{ev.value.data.run.id});
        }
    }
}
