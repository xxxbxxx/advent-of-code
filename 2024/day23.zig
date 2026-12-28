const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

fn lessThan(_: void, lhs: []const u8, rhs: []const u8) bool {
    return std.mem.lessThan(u8, lhs, rhs);
}

const Context = struct {
    links: std.AutoHashMap([2]u16, void),
    cliques: std.array_list.Managed([]const u16),
    arena: std.mem.Allocator,
};
fn bronKerbosch(ctx: *Context, vertexes: []u16, r_len: u32, p_len: u32) std.mem.Allocator.Error!void {
    {
        const r = vertexes[0..r_len];
        const p = vertexes[r_len..][0..p_len];
        const x = vertexes[r_len..][p_len..];

        //si P et X sont vides alors
        //    déclarer que R est une clique maximale
        if (p.len + x.len == 0) {
            try ctx.cliques.append(try ctx.arena.dupe(u16, r));
        }
    }

    //pour tout sommet v dans P faire
    //    BronKerbosch1(R ⋃ {v}, P ⋂ N(v), X ⋂ N(v))
    //    P := P \ {v}
    //    X := X ⋃ {v}
    var buf: [512]u16 = undefined;
    var newlen = p_len;
    while (newlen > 0) : (newlen -= 1) {
        const r = vertexes[0..r_len];
        const p = vertexes[r_len..][0..newlen];
        const x = vertexes[r_len..][newlen..];

        const v = p[newlen - 1];
        @memcpy(buf[0..r_len], r);
        buf[r_len] = v;
        var p1_len: u32 = 0;
        for (p) |v1| {
            const link: [2]u16 = .{ @min(v, v1), @max(v, v1) };
            if (ctx.links.contains(link)) {
                buf[r_len + 1 + p1_len] = v1;
                p1_len += 1;
            }
        }
        var x1_len: u32 = 0;
        for (x) |v1| {
            const link: [2]u16 = .{ @min(v, v1), @max(v, v1) };
            if (ctx.links.contains(link)) {
                buf[r_len + 1 + p1_len + x1_len] = v1;
                x1_len += 1;
            }
        }
        try bronKerbosch(ctx, buf[0 .. r_len + 1 + p1_len + x1_len], r_len + 1, p1_len);
    }

    // BronKerbosch1(∅, V, ∅) //appel initial
}

pub const main = tools.defaultMain("2024/day23.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    var names: std.array_hash_map.String(void) = .empty;
    defer names.deinit(allocator);
    try names.ensureTotalCapacity(allocator, 1000);

    var links: std.AutoHashMap([2]u16, void) = .empty;
    defer links.deinit(allocator);
    try links.ensureTotalCapacity(allocator, 4000);

    var input_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (input_it.next()) |line| {
        if (tools.match_pattern("{}-{}", line)) |vals| {
            const name1 = vals[0].lit;
            const name2 = vals[1].lit;

            const idx1 = (try names.getOrPutValue(allocator, name1, {})).index;
            const idx2 = (try names.getOrPutValue(allocator, name2, {})).index;
            const link: [2]u16 = .{ @intCast(@min(idx1, idx2)), @intCast(@max(idx1, idx2)) };

            try links.put(allocator, link, {});
        } else {
            std.debug.print("'{s}'\n", .{line});
            @panic("unsupported input");
        }
    }
    const nb_computers = names.count();

    const ans1: u64 = ans: {
        var sum: u32 = 0;
        var it = links.iterator();
        while (it.next()) |entry| {
            const link1 = entry.key_ptr.*;

            for (link1[1] + 1..nb_computers) |third| {
                if (names.keys()[link1[0]][0] != 't' and names.keys()[link1[1]][0] != 't' and names.keys()[third][0] != 't') continue;

                const link2: [2]u16 = .{ @intCast(@min(link1[0], third)), @intCast(@max(link1[0], third)) };
                const link3: [2]u16 = .{ @intCast(@min(link1[1], third)), @intCast(@max(link1[1], third)) };
                if (!links.contains(link2) or !links.contains(link3)) continue;
                //std.debug.print("3-connected: {s},{s},{s}\n", .{ names.keys()[link1[0]], names.keys()[link1[1]], names.keys()[third] });
                sum += 1;
            }
        }
        break :ans sum;
    };

    const ans2: []const u8 = ans: {
        var ctx: Context = .{
            .links = links,
            .cliques = try std.array_list.Managed([]const u16).initCapacity(arena, 1000),
            .arena = arena,
        };
        const vertexes = try arena.alloc(u16, nb_computers);
        for (vertexes, 0..) |*v, idx| v.* = @intCast(idx);
        try bronKerbosch(&ctx, vertexes, 0, @intCast(vertexes.len));

        // std.debug.print("found {} cliques from {} vertexes.\n", .{ ctx.cliques.items.len, nb_computers });
        var largest = ctx.cliques.items[0];
        for (ctx.cliques.items) |clique| {
            if (clique.len > largest.len) largest = clique;
        }

        const list = try allocator.alloc([]const u8, largest.len);
        defer allocator.free(list);
        var idx: usize = 0;
        for (largest) |computer| {
            list[idx] = names.keys()[computer];
            idx += 1;
        }
        std.mem.sort([]const u8, list, {}, lessThan);

        const password = try arena.alloc(u8, largest.len * 3);
        idx = 0;
        for (list) |it| {
            password[idx..][0..2].* = it[0..2].*;
            password[idx + 2] = ',';
            idx += 3;
        }

        break :ans password[0 .. password.len - 1];
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{s}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\kh-tc
        \\qp-kh
        \\de-cg
        \\ka-co
        \\yn-aq
        \\qp-ub
        \\cg-tb
        \\vc-aq
        \\tb-ka
        \\wh-tc
        \\yn-cg
        \\kh-ub
        \\ta-co
        \\de-co
        \\tc-td
        \\tb-wq
        \\wh-td
        \\ta-ka
        \\td-qp
        \\aq-cg
        \\wq-ub
        \\ub-vc
        \\de-ta
        \\wq-aq
        \\wq-vc
        \\wh-yn
        \\ka-de
        \\kh-ta
        \\co-tc
        \\wh-qp
        \\tb-vc
        \\td-yn
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("7", res_a[0]);
    try std.testing.expectEqualStrings("co,de,ka,ta", res_a[1]);
}
