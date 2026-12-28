const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");

pub const main = tools.defaultMain("2025/day03.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var ans1: u64 = 0;
    var ans2: u64 = 0;

    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            var max1: u8 = 0;
            var max2: u8 = 0;
            var maxs: [12]u8 = @splat(0);
            for (line, 0..) |char, idx| {
                const d = char - '0';
                if (d > max1 and idx < line.len - 1) {
                    max1 = d;
                    max2 = 0;
                } else if (d > max2) {
                    max2 = d;
                }

                for (&maxs, 0..) |*m, i| {
                    if (d > m.* and idx <= (line.len - (maxs.len - i))) {
                        m.* = d;
                        @memset(maxs[i + 1 ..], 0);
                        break;
                    }
                }
            }

            var joltage2: u64 = 0;
            for (maxs) |v| joltage2 = joltage2 * 10 + v;

            ans1 += max1 * 10 + max2;
            ans2 += joltage2;
        }
    }

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\987654321111111
        \\811111111111119
        \\234234234234278
        \\818181911112111
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("357", res_a[0]);
    try std.testing.expectEqualStrings("3121910778619", res_a[1]);
}
