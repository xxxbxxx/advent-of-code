const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day12.txt", run);

fn floodCapture(map: []u8, i: usize, stride: usize, fences: []u8) u32 {
    const t = map[i];
    assert(t >= 'A' and t <= 'Z');

    map[i] = 0;
    var area: u32 = 1;
    fences[i] ^= 0b11_1111;
    fences[i + 1] ^= 0b01_0000;
    fences[i + stride] ^= 0b10_0000;

    const neib = [_]isize{ 1, -1, @intCast(stride), -@as(isize, @intCast(stride)) };
    for (neib) |d| {
        const j = @as(isize, @intCast(i)) + d;
        if (j < 0 or j >= map.len) continue;
        const o = map[@intCast(j)];
        if (o != t) continue;

        area += floodCapture(map, @intCast(j), stride, fences);
    }

    return area;
}

fn printFences(fences: []const u8, stride: usize) void {
    for (fences, 0..) |f, i| {
        std.debug.print("{b} ", .{f});
        if (i % stride == stride - 1) std.debug.print("\n", .{});
    }
}

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const map = try allocator.dupe(u8, std.mem.trim(u8, input, "\n\r"));
    defer allocator.free(map);
    const stride: usize = @intCast(std.mem.indexOfScalar(u8, map, '\n').? + 1);
    const width: i32 = @intCast(stride - 1);
    const height: i32 = @intCast(@divExact(map.len + 1, stride));

    const fences = try allocator.alloc(u8, @intCast((width + 1) * (height + 1)));
    defer allocator.free(fences);

    var ans1: u32 = 0;
    var ans2: u32 = 0;

    for (map, 0..) |t, i| {
        if (t < 'A' or t > 'Z') continue;

        @memset(fences, 0);
        const area = floodCapture(map, i, stride, fences);

        var nb_fences: u32 = 0;
        for (fences) |f| nb_fences += @popCount(f & 0b11_0000);
        ans1 += area * nb_fences;

        //std.debug.print("--- examine {c}: ---\n", .{t});
        //printFences(fences, stride);

        for (fences, 0..) |*f, j| {
            const f0 = f.*;
            const f1 = if (j % stride < stride - 1) fences[j + 1] else 0;
            const f2 = if (j + stride < fences.len) fences[j + stride] else 0;
            var mask: u8 = 0;
            mask |= (0b00_1000 * @as(u8, @intFromBool(f0 & 0b10_0000 != 0)));
            mask |= (0b00_0100 * @as(u8, @intFromBool(f0 & 0b01_0000 != 0)));
            mask |= (0b00_0010 * @as(u8, @intFromBool(f2 & 0b10_0000 != 0)));
            mask |= (0b00_0001 * @as(u8, @intFromBool(f1 & 0b01_0000 != 0)));
            f.* &= mask;
        }

        // printFences(fences, stride);

        var nb_sides: u32 = 0;
        for (fences, 0..) |f, j| {
            var f1 = f;
            if ((j % stride) > 0) f1 &= ~(fences[j - 1]);
            if (j >= stride) f1 &= ~(fences[j - stride]);
            const cnt = @popCount(f1);
            //if (cnt > 0)
            //    std.debug.print("sides+{} ={}\n", .{ cnt, nb_sides });
            nb_sides += cnt;
        }
        ans2 += area * nb_sides;
    }

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_b = try run(
        \\AAAA
        \\BBCD
        \\BBCC
        \\EEEC
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("140", res_b[0]);
    try std.testing.expectEqualStrings("80", res_b[1]);

    const res_c = try run(
        \\OOOOO
        \\OXOXO
        \\OOOOO
        \\OXOXO
        \\OOOOO
    , std.testing.allocator);
    defer std.testing.allocator.free(res_c[0]);
    defer std.testing.allocator.free(res_c[1]);
    try std.testing.expectEqualStrings("772", res_c[0]);
    try std.testing.expectEqualStrings("436", res_c[1]);

    const res_d = try run(
        \\AAAAAA
        \\AAABBA
        \\AAABBA
        \\ABBAAA
        \\ABBAAA
        \\AAAAAA
    , std.testing.allocator);
    defer std.testing.allocator.free(res_d[0]);
    defer std.testing.allocator.free(res_d[1]);
    try std.testing.expectEqualStrings("1184", res_d[0]);
    try std.testing.expectEqualStrings("368", res_d[1]);

    const res_a = try run(
        \\RRRRIICCFF
        \\RRRRIICCCF
        \\VVRRRCCFFF
        \\VVRCCCJFFF
        \\VVVVCJJCFE
        \\VVIVCCJJEE
        \\VVIIICJJEE
        \\MIIIIIJJEE
        \\MIIISIJEEE
        \\MMMISSJEEE
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("1930", res_a[0]);
    try std.testing.expectEqualStrings("1206", res_a[1]);
}
