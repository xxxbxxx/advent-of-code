const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day10.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const trimed_input = std.mem.trim(u8, input, "\n\r");
    const stride: isize = @intCast(std.mem.indexOfScalar(u8, trimed_input, '\n').? + 1);

    const ans1 = ans: {
        var tmp = try allocator.alloc(u256, trimed_input.len);
        defer allocator.free(tmp);
        var paths = try allocator.alloc(u256, trimed_input.len);
        defer allocator.free(paths);
        @memset(paths, 0);
        var bit: u256 = 1;
        for (trimed_input, 0..) |c, i| {
            if (c != '9') continue;
            paths[i] = bit;
            bit <<= 1;
        }
        for ("876543210") |level| {
            @memset(tmp, 0);
            for (trimed_input, 0..) |c, i| {
                if (c != level) continue;
                const dirs: []const isize = &.{ -1, 1, -stride, stride };
                for (dirs) |d| {
                    const n: isize = @as(isize, @intCast(i)) + d;
                    if (n < 0 or n >= trimed_input.len or trimed_input[@intCast(n)] < '0' or trimed_input[@intCast(n)] > '9') continue;
                    tmp[i] |= paths[@intCast(n)];
                }
            }
            @memcpy(paths, tmp);
        }
        var total: u32 = 0;
        for (paths) |path| {
            total += @popCount(path);
        }
        break :ans total;
    };

    const ans2 = ans: {
        var tmp = try allocator.alloc(u32, trimed_input.len);
        defer allocator.free(tmp);
        var paths = try allocator.alloc(u32, trimed_input.len);
        defer allocator.free(paths);
        @memset(paths, 0);
        for (trimed_input, 0..) |c, i| {
            if (c != '9') continue;
            paths[i] = 1;
        }
        for ("876543210") |level| {
            @memset(tmp, 0);
            for (trimed_input, 0..) |c, i| {
                if (c != level) continue;
                const dirs: []const isize = &.{ -1, 1, -stride, stride };
                for (dirs) |d| {
                    const n: isize = @as(isize, @intCast(i)) + d;
                    if (n < 0 or n >= trimed_input.len or trimed_input[@intCast(n)] < '0' or trimed_input[@intCast(n)] > '9') continue;
                    tmp[i] += paths[@intCast(n)];
                }
            }
            @memcpy(paths, tmp);
        }
        var total: u32 = 0;
        for (paths) |path| {
            total += path;
        }
        break :ans total;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_b = try run(
        \\..90..9
        \\...1.98
        \\...2..7
        \\6543456
        \\765.987
        \\876....
        \\987....
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("4", res_b[0]);
    try std.testing.expectEqualStrings("13", res_b[1]);

    const res_c = try run(
        \\10..9..
        \\2...8..
        \\3...7..
        \\4567654
        \\...8..3
        \\...9..2
        \\.....01
    , std.testing.allocator);
    defer std.testing.allocator.free(res_c[0]);
    defer std.testing.allocator.free(res_c[1]);
    try std.testing.expectEqualStrings("3", res_c[0]);
    try std.testing.expectEqualStrings("3", res_c[1]);

    const res_a = try run(
        \\0123
        \\1234
        \\8765
        \\9876
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("1", res_a[0]);
    try std.testing.expectEqualStrings("16", res_a[1]);

    const res_d = try run(
        \\89010123
        \\78121874
        \\87430965
        \\96549874
        \\45678903
        \\32019012
        \\01329801
        \\10456732
    , std.testing.allocator);
    defer std.testing.allocator.free(res_d[0]);
    defer std.testing.allocator.free(res_d[1]);
    try std.testing.expectEqualStrings("36", res_d[0]);
    try std.testing.expectEqualStrings("81", res_d[1]);
}
