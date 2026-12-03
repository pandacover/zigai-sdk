//! zig build run-models
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();

    const list = try client.models().list(.{});
    defer list.deinit();
    for (list.value.data) |m| std.debug.print("{s}\t{s}\n", .{ m.id, m.owned_by });
}
