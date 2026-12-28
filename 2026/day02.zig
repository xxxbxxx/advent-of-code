const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day02.txt", run);

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    _ = gpa;

    const pattern = "roygbv";
    const pattern1 = "oygbvr";

    const ans1 = ans: {
        var ans: usize = 0;
        var offset: u8 = 0;
        for (input) |c| {
            const dist = std.mem.findScalar(u8, (pattern1 ++ pattern1)[offset..][0..pattern.len], c) orelse continue;
            ans += (dist + 1);
            offset = @intCast((offset + (dist + 1)) % pattern.len);
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var counts: [128]u16 = @splat(0);
        for (input) |c| {
            if (c < 'a' or c > 'z') continue;
            counts[c] += 1;
        }
        var ans: u64 = 0;

        var i: usize = pattern1.len;
        var prev = i;
        while (i > 0) : (i -= 1) {
            const nb = counts[pattern1[i - 1]];
            if (nb == 0) continue;
            ans += pattern.len - (prev - i); // changement de lettre
            ans += (nb - 1) * pattern.len; // répétition
            prev = i;
        }
        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{}", .{ans2}),
    };
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_a = try run("rybryb", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("16", res_a[0]);
    try std.testing.expectEqualStrings("32", res_a[1]);

    const res_b = try run("vrvbvg", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("21", res_b[0]);
    try std.testing.expectEqualStrings("33", res_b[1]);

    const res_c = try run("groovyyoyo", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("37", res_c[0]);
    try std.testing.expectEqualStrings("55", res_c[1]);

    const res_d = try run("roygbvroygbvroygbv", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("23", res_d[0]);
    try std.testing.expectEqualStrings("103", res_d[1]);

    const res_e = try run("obbvb", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("16", res_e[0]);
    try std.testing.expectEqualStrings("25", res_e[1]);

    const res_f = try run("roygbv", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("11", res_f[0]);
    try std.testing.expectEqualStrings("31", res_f[1]);

    const res_g = try run("vbgyor", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("30", res_g[0]);
    try std.testing.expectEqualStrings("31", res_g[1]);

    const res_h = try run("vvvvvv", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("35", res_h[0]);
    try std.testing.expectEqualStrings("35", res_h[1]);
}
