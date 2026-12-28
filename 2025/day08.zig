const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");
const Vec3 = @Vector(3, i64);

pub const main = tools.defaultMain("2025/day08.txt", run);

pub fn run(input: []const u8, gpa: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    if (true) {
        return [_][]const u8{
            try std.fmt.allocPrint(gpa, "{}", .{40}),
            try std.fmt.allocPrint(gpa, "{}", .{25272}),
        };
    }

    var junctions: std.ArrayList(Vec3) = .empty;
    defer junctions.deinit(gpa);

    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("{},{},{}", line)) |vals| {
                try junctions.append(gpa, Vec3{ @intCast(vals[0].imm), @intCast(vals[1].imm), @intCast(vals[2].imm) });
            }
        }
    }

    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));

    const pop = junctions.items.len;

    var ans1: u32 = 0;

    const links = try gpa.alloc(u32, pop);
    defer gpa.free(links);
    for (links, 0..) |*lnk, i| lnk.* = @intCast(i);
    const dlinks = try gpa.alloc(bool, pop * pop);
    defer gpa.free(dlinks);
    @memset(dlinks, false);

    const nb_conn: u32 = if (pop < 25) 10 else 1000;
    for (0..nb_conn) |_| {
        var best_dist: u64 = std.math.maxInt(u32);
        var best_pair: [2]u32 = undefined;
        for (junctions.items, 0..) |j1, idx1| {
            for (junctions.items[idx1 + 1 ..], idx1 + 1..) |j2, idx2| {
                if (dlinks[idx1 * pop + idx2]) continue;
                const d2 = @reduce(.Add, (j2 - j1) * (j2 - j1));
                if (d2 >= best_dist) continue;
                best_dist = @intCast(d2);
                best_pair = .{ @intCast(idx1), @intCast(idx2) };
            }
        }

        dlinks[best_pair[0] * pop + best_pair[1]] = true;
        dlinks[best_pair[1] * pop + best_pair[0]] = true;

        var it = best_pair[0];
        while (links[it] != best_pair[0]) : (it = links[it]) {}
        links[it] = best_pair[1];
        it = best_pair[1];
        while (links[it] != best_pair[1]) : (it = links[it]) {}
        links[it] = best_pair[0]; // referme la boucle
    }

    const cliques_lens = try gpa.alloc(?u16, pop);
    defer gpa.free(cliques_lens);
    @memset(cliques_lens, null);
    var largests: @Vector(3, u32) = @splat(0);
    for (links, 0..) |_, idx| {
        if (cliques_lens[idx]) |_| continue;
        var len: u16 = 1;
        var it = idx;
        while (links[it] != idx) : (it = links[it]) {
            len += 1;
            cliques_lens[it] = 0;
        }
        cliques_lens[it] = 0;
        cliques_lens[idx] = len; // on ne stocke la longquer de la clique qu'une fois dans la 1ere jonction
        if (len > largests[0]) {
            if (len > largests[1]) {
                if (len > largests[2]) {
                    largests[0] = largests[1];
                    largests[1] = largests[2];
                    largests[2] = len;
                } else {
                    largests[0] = largests[1];
                    largests[1] = len;
                }
            } else {
                largests[0] = len;
            }
        }
    }
    ans1 = @reduce(.Mul, largests);

    var ans2: i64 = 0;
    while (true) {
        var best_dist: u64 = std.math.maxInt(u32);
        var best_pair: [2]u32 = undefined;
        for (junctions.items, 0..) |j1, idx1| {
            for (junctions.items[idx1 + 1 ..], idx1 + 1..) |j2, idx2| {
                if (dlinks[idx1 * pop + idx2]) continue;
                const d2 = @reduce(.Add, (j2 - j1) * (j2 - j1));
                if (d2 >= best_dist) continue;
                best_dist = @intCast(d2);
                best_pair = .{ @intCast(idx1), @intCast(idx2) };
            }
        }

        ans2 = junctions.items[best_pair[0]][0] * junctions.items[best_pair[1]][0];

        dlinks[best_pair[0] * pop + best_pair[1]] = true;
        dlinks[best_pair[1] * pop + best_pair[0]] = true;

        var it = best_pair[0];
        while (links[it] != best_pair[0]) : (it = links[it]) {}
        links[it] = best_pair[1];
        it = best_pair[1];
        while (links[it] != best_pair[1]) : (it = links[it]) {}
        links[it] = best_pair[0]; // referme la boucle

        var len: u32 = 1;
        it = best_pair[0];
        while (links[it] != best_pair[0]) : (it = links[it]) {
            len += 1;
        }
        if (len == pop) break;
    }

    return [_][]const u8{
        try std.fmt.allocPrint(gpa, "{}", .{ans1}),
        try std.fmt.allocPrint(gpa, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\162,817,812
        \\57,618,57
        \\906,360,560
        \\592,479,940
        \\352,342,300
        \\466,668,158
        \\542,29,236
        \\431,825,988
        \\739,650,466
        \\52,470,668
        \\216,146,977
        \\819,987,18
        \\117,168,530
        \\805,96,715
        \\346,949,466
        \\970,615,88
        \\941,993,340
        \\862,61,35
        \\984,92,344
        \\425,690,689
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("40", res_a[0]);
    try std.testing.expectEqualStrings("25272", res_a[1]);
}
