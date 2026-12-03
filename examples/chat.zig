//! zig build run-chat -- "your prompt"
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const prompt = if (args.len > 1) args[1] else "Say hello in one short sentence.";

    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();

    var info: zigai.ErrorInfo = .{};
    defer info.deinit();
    const completion = client.chat().completions().create(.{
        .model = "gpt-4o-mini",
        .messages = &.{
            .system("You are a helpful assistant."),
            .user(prompt),
        },
    }, .{ .error_info = &info }) catch |err| {
        std.debug.print("error: {s} ({?d}): {?s}\n", .{ @errorName(err), info.status, info.message });
        return err;
    };
    defer completion.deinit();

    std.debug.print("{s}\n", .{completion.value.text() orelse ""});
}
