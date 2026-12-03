//! zig build run-embeddings
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();

    const res = try client.embeddings().create(.{
        .model = "text-embedding-3-small",
        .input = .{ .texts = &.{ "The cat sat on the mat.", "Zig is a systems language." } },
    }, .{});
    defer res.deinit();

    for (res.value.data) |e| {
        std.debug.print("#{d}: {d} dims, first = {d:.5}\n", .{ e.index, e.embedding.len, e.embedding[0] });
    }
}
