const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");

pub const main = tools.defaultMain("2025/day07.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var ans1: u64 = 0;
    var ans2: u64 = 0;

    var tachyons: [512]u64 = @splat(0);
    var next: [512]u64 = undefined;
    var it = std.mem.tokenizeAny(u8, input, "\n\r");
    while (it.next()) |line| {
        @memset(&next, 0);
        for (line, tachyons[1 .. line.len + 1], 1..) |m, t, i| {
            switch (m) {
                'S' => next[i] += 1,
                '.' => next[i] += t,
                '^' => {
                    next[i - 1] += t;
                    next[i + 1] += t;
                    ans1 += @intFromBool(t > 0);
                },
                else => unreachable,
            }
        }
        @memcpy(&tachyons, &next);
    }
    for (tachyons) |t| ans2 += t;

    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\.......S.......
        \\...............
        \\.......^.......
        \\...............
        \\......^.^......
        \\...............
        \\.....^.^.^.....
        \\...............
        \\....^.^...^....
        \\...............
        \\...^.^...^.^...
        \\...............
        \\..^...^.....^..
        \\...............
        \\.^.^.^.^.^...^.
        \\...............
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("21", res_a[0]);
    try std.testing.expectEqualStrings("40", res_a[1]);
}
