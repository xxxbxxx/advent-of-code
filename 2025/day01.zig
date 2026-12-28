const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2025/day01.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));

    const ans1 = ans: {
        var ans: u32 = 0;

        var dial: u32 = 50;
        var it = std.mem.tokenizeAny(u8, input, " \t\n\r");
        while (it.next()) |line| {
            //std.debug.print("line= '{s}'\n", .{line});
            assert(line[0] == 'R' or line[0] == 'L');
            const step: i32 = @as(i32, (if (line[0] == 'R') 1 else -1)) * try std.fmt.parseInt(i32, line[1..], 10);
            dial = (dial + @as(u32, @intCast(100 * 10 + step))) % 100;
            ans += @intFromBool(dial == 0);
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u32 = 0;
        var dial: i32 = 50;
        var it = std.mem.tokenizeAny(u8, input, " \t\n\r");
        while (it.next()) |line| {
            assert(line[0] == 'R' or line[0] == 'L');
            const sign: i32 = if (line[0] == 'R') 1 else -1;
            const step: i32 = try std.fmt.parseInt(i32, line[1..], 10);
            if (dial == 0 and sign == -1) ans -= 1;
            dial += sign * step;
            ans += @abs(@divFloor(dial, 100));
            dial = @mod(dial, 100);
            if (dial == 0 and sign == -1) ans += 1;
            if (dial < 0)
                dial += 100;
        }
        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\L68
        \\L30
        \\R48
        \\L5
        \\R60
        \\L55
        \\L1
        \\L99
        \\R14
        \\L82
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("3", res_a[0]);
    try std.testing.expectEqualStrings("6", res_a[1]);

    const res_b = try run(
        \\L49
        \\L1
        \\L1
        \\L99
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("2", res_b[0]);
    try std.testing.expectEqualStrings("2", res_b[1]);
}
