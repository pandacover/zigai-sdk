//! Makes the compiler check every generated type and method.

const std = @import("std");

fn refAll(comptime T: type) void {
    inline for (comptime std.meta.declarations(T)) |name| {
        const d = @field(T, name);
        if (@TypeOf(d) == type) {
            switch (@typeInfo(d)) {
                .@"struct" => {
                    _ = @sizeOf(d);
                    refAll(d);
                },
                else => {},
            }
        } else {
            _ = &d;
        }
    }
}

test {
    refAll(@import("../admin/admin.zig"));
    refAll(@import("../skills/skills.zig"));
    refAll(@import("../safety/safety.zig"));
    refAll(@import("../decisions.zig"));
    refAll(@import("../content_provenance_checks.zig"));
}
