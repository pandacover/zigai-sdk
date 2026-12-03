//! Logging, like openai-node's `logLevel` and `logger` client options.
//!
//! Defaults to `warn`, like openai-node, which logs nothing for normal
//! requests. Set `Client.Options.log_level` or the `OPENAI_LOG`
//! environment variable (`off`, `error`, `warn`, `info`, `debug`). Messages
//! go to `std.log` under the `.zigai` scope unless you pass a `Logger`.
//! API keys and auth headers are never logged.

const std = @import("std");

pub const Level = enum(u3) {
    off,
    @"error",
    warn,
    info,
    debug,

    /// Parses an `OPENAI_LOG` value. Returns null for unknown values.
    pub fn parse(s: []const u8) ?Level {
        inline for (@typeInfo(Level).@"enum".field_names) |name| {
            if (std.ascii.eqlIgnoreCase(s, name)) return @field(Level, name);
        }
        return null;
    }

    /// Whether a message at `msg` passes a filter set to `self`.
    pub fn enabled(self: Level, msg: Level) bool {
        return msg != .off and @intFromEnum(msg) <= @intFromEnum(self);
    }
};

/// A custom log sink.
pub const Logger = struct {
    context: ?*anyopaque = null,
    log_fn: *const fn (context: ?*anyopaque, level: Level, message: []const u8) void,

    /// Writes to `std.log.scoped(.zigai)`.
    pub const default: Logger = .{ .log_fn = stdLog };

    pub fn log(self: Logger, level: Level, message: []const u8) void {
        self.log_fn(self.context, level, message);
    }

    fn stdLog(_: ?*anyopaque, level: Level, message: []const u8) void {
        const l = std.log.scoped(.zigai);
        switch (level) {
            .off => {},
            .@"error" => l.err("{s}", .{message}),
            .warn => l.warn("{s}", .{message}),
            .info => l.info("{s}", .{message}),
            .debug => l.debug("{s}", .{message}),
        }
    }
};

test "Level.parse and enabled" {
    try std.testing.expectEqual(Level.debug, Level.parse("DEBUG").?);
    try std.testing.expectEqual(Level.@"error", Level.parse("error").?);
    try std.testing.expectEqual(@as(?Level, null), Level.parse("verbose"));
    try std.testing.expect(Level.info.enabled(.warn));
    try std.testing.expect(!Level.info.enabled(.debug));
    try std.testing.expect(!Level.off.enabled(.@"error"));
}
