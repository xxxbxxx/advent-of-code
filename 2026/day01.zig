const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day01.txt", run);

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    _ = gpa;

    var pop: [1000]u16 = @splat(0);
    var it = std.mem.tokenizeAny(u8, input, " \t\n\r");
    while (it.next()) |line| {
        const num = try std.fmt.parseInt(u16, line, 10);
        pop[num] += 1;
    }

    var best1: [3]u32 = @splat(0);
    var bestpop1: [3]u16 = @splat(0);
    var best2: [3]u32 = @splat(0);
    var bestpop2: [3]u16 = @splat(65535);
    for (pop, 0..) |p, val| {
        if (p == 0) continue;

        inline for (bestpop1, 0..) |candidate, idx| {
            if (candidate < p) {
                @memmove(bestpop1[idx + 1 ..], bestpop1[idx..][0 .. bestpop1.len - idx - 1]);
                @memmove(best1[idx + 1 ..], best1[idx..][0 .. best1.len - idx - 1]);
                bestpop1[idx] = p;
                best1[idx] = @intCast(val);
                break;
            }
        }

        inline for (bestpop2, 0..) |candidate, idx| {
            if (candidate > p) {
                @memmove(bestpop2[idx + 1 ..], bestpop2[idx..][0 .. bestpop2.len - idx - 1]);
                @memmove(best2[idx + 1 ..], best2[idx..][0 .. best2.len - idx - 1]);
                bestpop2[idx] = p;
                best2[idx] = @intCast(val);
                break;
            }
        }
    }
    const ans1 = best1[0] * best1[1] * best1[2];
    const ans2 = best2[0] * best2[1] * best2[2];

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{}", .{ans2}),
    };
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_a = try run(
        \\57
        \\57
        \\55
        \\57
        \\76
        \\78
        \\57
        \\45
        \\43
        \\78
        \\43
        \\76
        \\43
        \\78
        \\57
        \\45
        \\57
        \\76
        \\43
        \\43
        \\76
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("186276", res_a[0]);
    try std.testing.expectEqualStrings("193050", res_a[1]);
}
