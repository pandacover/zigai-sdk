//! zig build run-vector_stores -- file_abc123 "search query"
//!
//! Puts an uploaded file in a new vector store, waits for indexing and
//! searches it.
const std = @import("std");
const zigai = @import("zigai");

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    if (args.len < 3) {
        std.debug.print("usage: vector_stores <file_id> <query>\n", .{});
        return;
    }

    var client = try zigai.Client.initFromEnv(init.gpa, init.io, init.environ_map, .{});
    defer client.deinit();
    const vs: zigai.vector_stores.VectorStores = .{ .client = &client };

    const store = try vs.create(.{ .name = "zigai example" }, .{});
    defer store.deinit();
    defer if (vs.delete(store.value.id, .{})) |d| d.deinit() else |_| {};

    const file = try vs.files().createAndPoll(store.value.id, .{ .file_id = args[1] }, .{ .interval_ms = 1000 }, .{});
    defer file.deinit();
    std.debug.print("file status: {s}\n", .{file.value.status});

    const results = try vs.search(store.value.id, .{ .query = .{ .text = args[2] }, .max_num_results = 3 }, .{});
    defer results.deinit();
    for (results.value.data) |r| {
        std.debug.print("{s} ({d:.2})\n", .{ r.filename, r.score });
        for (r.content) |c| std.debug.print("  {s}\n", .{c.text});
    }
}
