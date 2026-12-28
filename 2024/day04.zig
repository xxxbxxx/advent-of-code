const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day04.txt", run);

fn countXmas(map: []const u8, stride: i32, pos: usize) u32 {
    assert(map[pos] == 'X');
    var n: u32 = 0;
    const dirs = [_]i32{ 1, -1, stride, -stride, stride - 1, stride + 1, -stride - 1, -stride + 1 };
    for (dirs) |d| {
        const found = for ("MAS", 1..) |l, i| {
            const p: i32 = @as(i32, @intCast(pos)) + @as(i32, @intCast(i)) * d;
            if (p < 0 or p >= map.len or map[@intCast(p)] != l)
                break false;
        } else true;
        n += @intFromBool(found);
    }
    return n;
}

fn countDoubleMas(map: []const u8, stride: i32, pos: usize) u32 {
    assert(map[pos] == 'A');
    const dirs = [_]i32{ stride - 1, stride + 1, -stride - 1, -stride + 1 };
    var chars: [4]u8 = undefined;
    for (dirs, 0..) |d, i| {
        const p: i32 = @as(i32, @intCast(pos)) + d;
        if (p < 0 or p >= map.len)
            return 0;
        chars[i] = map[@intCast(p)];
    }
    const diag1 = (chars[0] == 'M' and chars[3] == 'S') or (chars[0] == 'S' and chars[3] == 'M');
    const diag2 = (chars[1] == 'M' and chars[2] == 'S') or (chars[1] == 'S' and chars[2] == 'M');
    return @intFromBool(diag1 and diag2);
}

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const map = std.mem.trim(u8, input, "\n\r");
    const stride: i32 = @intCast(std.mem.indexOfScalar(u8, map, '\n').? + 1);

    const ans1 = ans: {
        var ans: u32 = 0;
        var prev: usize = 0;
        while (prev < map.len) {
            const i = prev + (std.mem.indexOfScalar(u8, map[prev..], 'X') orelse break);
            ans += countXmas(map, stride, i);
            prev = i + 1;
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u32 = 0;
        var prev: usize = 0;
        while (prev < map.len) {
            const i = prev + (std.mem.indexOfScalar(u8, map[prev..], 'A') orelse break);
            ans += countDoubleMas(map, stride, i);
            prev = i + 1;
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
        \\MMMSXXMASM
        \\MSAMXMSMSA
        \\AMXSXMAAMM
        \\MSAMASMSMX
        \\XMASAMXAMM
        \\XXAMMXXAMA
        \\SMSMSASXSS
        \\SAXAMASAAA
        \\MAMMMXMMMM
        \\MXMXAXMASX
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("18", res_a[0]);
    try std.testing.expectEqualStrings("9", res_a[1]);
}
