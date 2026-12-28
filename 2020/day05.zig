const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var occupied_seats: [1024]bool = @splat(false);
    var max_seatid: u32 = 0;

    //var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    //defer arena.deinit();
    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            // BFFFBBFRRR
            var row_min: u32 = 0;
            var row_max: u32 = 127;
            for (line[0..7]) |r| {
                const mid = (row_min + row_max) / 2;
                switch (r) {
                    'B' => row_min = mid,
                    'F' => row_max = mid,
                    else => unreachable,
                }
            }

            var col_min: u32 = 0;
            var col_max: u32 = 7;
            for (line[7..10]) |c| {
                const mid = (col_min + col_max) / 2;
                switch (c) {
                    'R' => col_min = mid,
                    'L' => col_max = mid,
                    else => unreachable,
                }
            }
            // std.debug.print("seat {} = {}x{}\n", .{ line, row_max, col_max });

            const seatid = row_max * 8 + col_max;
            assert(!occupied_seats[seatid]);
            occupied_seats[seatid] = true;
            if (seatid > max_seatid)
                max_seatid = seatid;
        }
    }

    // === part 1 ==============
    const ans1 = max_seatid;

    // === part 2 ==============
    const ans2 = for (occupied_seats, 0..) |occ, i| {
        if (!occ and i > 1 and occupied_seats[i - 1] and occupied_seats[i + 1])
            break i;
    } else 0;

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test "day05 AoC examples part1" {
    // Exemples AoC officiels : BFFFBBFRRR=567, FFFBBBFRRR=119, BBFFBBFRLL=820
    const res = try run(
        \\BFFFBBFRRR
        \\FFFBBBFRRR
        \\BBFFBBFRLL
    , std.testing.allocator);
    defer std.testing.allocator.free(res[0]);
    defer std.testing.allocator.free(res[1]);
    try std.testing.expectEqualStrings("820", res[0]);
}

test "day05 part2 gap" {
    // seats 10, 11, 13 -> max=13, gap à 12
    const res = try run(
        \\FFFFFFBLRL
        \\FFFFFFBLRR
        \\FFFFFFBRLR
    , std.testing.allocator);
    defer std.testing.allocator.free(res[0]);
    defer std.testing.allocator.free(res[1]);
    try std.testing.expectEqualStrings("13", res[0]);
    try std.testing.expectEqualStrings("12", res[1]);
}

pub const main = tools.defaultMain("2020/input_day05.txt", run);
