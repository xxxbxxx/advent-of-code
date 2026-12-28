const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day06.txt", run);

fn detectLoop(map: []u8, stride: i32, start_pos: i32) bool {
    const dirs = [4]i32{ -stride, 1, stride, -1 };
    var d: u8 = 0;
    var p: i32 = start_pos;
    while (true) {
        const tile = if (map[@intCast(p)] >= 128) map[@intCast(p)] else 128; // utilise le bit de poid fort pour distinguer des bits de  '\n' '#' etc
        const mask = (@as(u8, 1) << @intCast(d + 1));
        if (tile & mask != 0) return true;
        map[@intCast(p)] = tile | mask;

        const next = p + dirs[d];
        if (next < 0 or next >= map.len or map[@intCast(next)] == '\n') return false;
        if (map[@intCast(next)] == '#') {
            d = (d + 1) % 4;
            continue;
        }

        p = next;
    }
    unreachable;
}

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    const trimed_input = std.mem.trim(u8, input, "\n\r");
    const stride: i32 = @intCast(std.mem.indexOfScalar(u8, trimed_input, '\n').? + 1);
    const start_pos: i32 = @intCast(std.mem.indexOfScalar(u8, trimed_input, '^').?);

    const map = try allocator.dupe(u8, trimed_input);
    defer allocator.free(map);

    const ans1 = ans: {
        const dirs = [4]i32{ -stride, 1, stride, -1 };
        var d: u8 = 0;
        var p: i32 = start_pos;
        while (true) {
            map[@intCast(p)] = 'X';
            const next = p + dirs[d];
            if (next < 0 or next >= map.len or map[@intCast(next)] == '\n') break;
            if (map[@intCast(next)] == '#') {
                d = (d + 1) % 4;
                continue;
            }
            p = next;
        }
        break :ans std.mem.count(u8, map, "X");
    };

    const ans2 = ans: {
        var ans: u32 = 0;
        for (map, 0..) |sq, obstacle_pos| {
            if (sq != 'X') continue; // n'essaye que les endroits visités, les autres seront pas vu lors du parcours du garde.
            if (obstacle_pos == start_pos) continue;

            const map1 = try allocator.dupe(u8, trimed_input);
            defer allocator.free(map1);
            map1[obstacle_pos] = '#';

            ans += @intFromBool(detectLoop(map1, stride, start_pos));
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
        \\....#.....
        \\.........#
        \\..........
        \\..#.......
        \\.......#..
        \\..........
        \\.#..^.....
        \\........#.
        \\#.........
        \\......#...
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("41", res_a[0]);
    try std.testing.expectEqualStrings("6", res_a[1]);

    const res_b = try run(
        \\##..
        \\...#
        \\....
        \\^.#.
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("7", res_b[0]);
    try std.testing.expectEqualStrings("0", res_b[1]);

    const res_c = try run(
        \\.#...
        \\....#
        \\.....
        \\.^.#.
        \\#....
        \\..#..
    , std.testing.allocator);
    defer std.testing.allocator.free(res_c[0]);
    defer std.testing.allocator.free(res_c[1]);
    try std.testing.expectEqualStrings("8", res_c[0]);
    try std.testing.expectEqualStrings("3", res_c[1]);

    const res_d = try run(
        \\#.....
        \\.....#
        \\^.#..#
        \\....#.
    , std.testing.allocator);
    defer std.testing.allocator.free(res_d[0]);
    defer std.testing.allocator.free(res_d[1]);
    try std.testing.expectEqualStrings("9", res_d[0]);
    try std.testing.expectEqualStrings("1", res_d[1]);
}
