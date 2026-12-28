const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day12.txt", run);

const Edge = enum(u2) {
    up,
    down,
    left,
    right,
    fn mirror(e: @This()) @This() {
        return switch (e) {
            .up => .down,
            .down => .up,
            .left => .right,
            .right => .left,
        };
    }
};
const Room = struct {
    name: u8,
    size: u8,
    mundane: []const u8,
    recursive: []const u8,
    mundane_traversals: [4][4]u64,
    level_traversals: [8][4][4]u64, // grace au fait que ya juste le milieu qui est une vraie porte.
};

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    const Input = struct {
        rooms: [127]Room,
        count: u8,
        width: u8,
        height: u8,
        stride: usize,
    };

    var data: Input = blk: {
        var d: Input = undefined;
        d.rooms = @splat(.{ .name = 0, .size = undefined, .mundane = undefined, .recursive = undefined, .mundane_traversals = undefined, .level_traversals = undefined });
        var cnt: u8 = 0;
        var it = std.mem.tokenizeSequence(u8, input, "Room ");
        while (it.next()) |room| {
            if (tools.match_pattern("\"{}:\n\n{}\n\n{}", room)) |vals| {
                const name = vals[0].lit[0];
                const recursive = vals[1].lit;
                const mundane = vals[2].lit;

                d.width = @intCast(std.mem.findScalar(u8, mundane, '\n').?);
                d.stride = d.width + 1;
                d.height = @intCast(@divCeil(mundane.len, d.stride));

                const table = try traversalCostMundane(mundane, d.width, d.height, gpa);

                assert(d.width == d.height);
                d.rooms[name] = .{
                    .name = name,
                    .size = d.width,
                    .recursive = recursive,
                    .mundane = mundane,
                    .mundane_traversals = table,
                    .level_traversals = undefined,
                };
                cnt += 1;
            }
        }
        d.count = cnt;

        // checks preconditions
        assert(d.height == d.width);
        for (d.rooms, 0..) |r, idx| {
            if (r.name == 0) continue;
            assert(r.name == idx);
            // portes au milieu des arrêtes.
            assert(r.mundane[0 * d.stride + d.width / 2] == '.');
            assert(r.mundane[(d.height - 1) * d.stride + d.width / 2] == '.');
            assert(r.mundane[(d.height / 2) * d.stride + 0] == '.');
            assert(r.mundane[(d.height / 2) * d.stride + d.width - 1] == '.');

            //std.debug.print("rooms '{c}':\n", .{r.name});
            //for ([_]Edge{ .up, .down, .left, .right }) |from| {
            //    for ([_]Edge{ .up, .down, .left, .right }) |to| {
            //        const trav = r.mundane_traversals[@backingInt(from)][@backingInt(to)];
            //        if (trav != blocked) std.debug.print("  {} -> {}: {}\n", .{ from, to, trav });
            //    }
            //}
        }

        break :blk d;
    };
    //std.debug.print("loaded {} rooms of size {}x{}\n", .{ data.count, data.width, data.height });

    // table recursive: en fait les versions resursives n'ont que des sorties pratiquables au milieu des arrêtes j'ai l'impression. enfin j'espère...
    for (0..8) |level| {
        for (&data.rooms) |*r| {
            if (r.name == 0) continue;
            r.level_traversals[level] = try traversalCost(&data.rooms, r.name, @intCast(level), gpa);
        }
    }

    const ans1 = try traversalCostLevel(&data.rooms, 'T', 8, .left, .right, gpa) - 1;
    const ans2 = "gratis";

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{s}", .{ans2}),
    };
}

const blocked: u64 = std.math.maxInt(u64);

fn dist_manhattan(a: [2]u8, b: [2]u8) u8 {
    return (if (a[0] > b[0]) a[0] - b[0] else b[0] - a[0]) + (if (a[1] > b[1]) a[1] - b[1] else b[1] - a[1]);
}

fn traversalCostLevel(rooms: []const Room, name: u8, level: u8, from: Edge, to: Edge, gpa: std.mem.Allocator) !u64 {
    //std.debug.print("======= name='{c}', from={}, to={} =============\n", .{ name, from, to });

    const Node = struct {
        x: u8,
        y: u8,
        e: Edge, // entrée
        cost: u64,
    };

    const Ctx = struct {
        target: [2]u8,
        rooms: []const Room,
        max_cost_per_unit: u64,

        fn compareOrder(ctx: @This(), a: Node, b: Node) std.math.Order {
            const dist_a: u64 = dist_manhattan(ctx.target, .{ a.x, a.y });
            const dist_b: u64 = dist_manhattan(ctx.target, .{ b.x, b.y });
            return std.math.order(dist_a * ctx.max_cost_per_unit + a.cost, dist_b * ctx.max_cost_per_unit + b.cost);
        }
    };

    const sz = rooms[name].size;
    const stride: usize = rooms[name].size + 1;
    const grid = rooms[name].recursive;

    const doors = [4][2]u8{
        .{ sz / 2, 0 },
        .{ sz / 2, sz - 1 },
        .{ 0, (sz / 2) },
        .{ sz - 1, (sz / 2) },
    };

    const tx, const ty = .{ doors[@backingInt(to)][0], doors[@backingInt(to)][1] };
    const max_cost_per_unit: u64 = @as(u64, sz) << @intCast(level + 1);

    var agenda: std.PriorityQueue(Node, Ctx, Ctx.compareOrder) = .initContext(.{
        .target = .{ tx, ty },
        .rooms = rooms,
        .max_cost_per_unit = max_cost_per_unit,
    });
    defer agenda.deinit(gpa);

    try agenda.push(gpa, .{ .x = doors[@backingInt(from)][0], .y = doors[@backingInt(from)][1], .e = from, .cost = 0 });
    var best = blocked;
    while (agenda.pop()) |node| {
        const subname = grid[node.y * stride + node.x];
        const traversal = if (level > 0) rooms[subname].level_traversals[level - 1] else rooms[subname].mundane_traversals;
        if (node.x == tx and node.y == ty) {
            const trav = traversal[@backingInt(node.e)][@backingInt(to)];
            if (trav == blocked) continue;
            const cost = trav + node.cost;

            if (cost < best) {
                //std.debug.print("newbest={}\n", .{cost});
                best = cost;
            }
            continue;
        }

        for ([_]Edge{ .up, .down, .left, .right }) |next| {
            if (next == node.e) continue;
            const trav = traversal[@backingInt(node.e)][@backingInt(next)];
            if (trav == blocked) continue;
            const cost = node.cost + trav;

            const nx, const ny = switch (next) {
                .up => if (node.y > 0) .{ node.x, node.y - 1 } else continue,
                .down => if (node.y < sz - 1) .{ node.x, node.y + 1 } else continue,
                .left => if (node.x > 0) .{ node.x - 1, node.y } else continue,
                .right => if (node.x < sz - 1) .{ node.x + 1, node.y } else continue,
            };

            const dist: u64 = dist_manhattan(.{ tx, ty }, .{ nx, ny });
            if (cost + dist * max_cost_per_unit >= best) continue;

            try agenda.push(gpa, .{
                .x = nx,
                .y = ny,
                .e = next.mirror(),
                .cost = trav + node.cost,
            });
        }
    }

    return best;
}

fn traversalCost(rooms: []const Room, name: u8, level: u8, gpa: std.mem.Allocator) ![4][4]u64 {
    var table: [4][4]u64 = undefined;
    for ([_]Edge{ .up, .down, .left, .right }) |from| {
        for ([_]Edge{ .up, .down, .left, .right }) |to| {
            table[@backingInt(from)][@backingInt(to)] = if (from == to) blocked else try traversalCostLevel(rooms, name, level, from, to, gpa);
        }
    }

    return table;
}

fn traversalCostMundane(room_txt: []const u8, w: usize, h: usize, gpa: std.mem.Allocator) ![4][4]u64 {
    const costs = try gpa.alloc(u64, w * h);
    defer gpa.free(costs);
    for (0..h) |y| {
        for (room_txt[y * (w + 1) ..][0..w], costs[y * w ..][0..w]) |char, *cost| {
            cost.* = if (char == '.') 1 else blocked;
        }
    }

    const dists = try gpa.alloc(u64, w * h);
    defer gpa.free(dists);

    const doors = [4]usize{
        0 * w + w / 2,
        (h - 1) * w + w / 2,
        (h / 2) * w + 0,
        (h / 2) * w + w - 1,
    };

    var table: [4][4]u64 = undefined;
    for (doors, 0..) |from, i_from| {
        for (doors, 0..) |to, i_to| {
            if (from == to) {
                table[i_from][i_to] = blocked;
                continue;
            }

            @memset(dists, blocked);
            dists[to] = 1;
            var dirty = true;
            while (dirty) {
                dirty = false;
                for (0..h) |y| {
                    for (0..w) |x| {
                        const idx = y * w + x;
                        var d: u64 = blocked;
                        if (x > 0 and costs[idx - 1] != blocked) d = @min(d, dists[idx - 1] +| costs[idx - 1]);
                        if (y > 0 and costs[idx - w] != blocked) d = @min(d, dists[idx - w] +| costs[idx - w]);
                        if (x < w - 1 and costs[idx + 1] != blocked) d = @min(d, dists[idx + 1] +| costs[idx + 1]);
                        if (y < h - 1 and costs[idx + w] != blocked) d = @min(d, dists[idx + w] +| costs[idx + w]);

                        if (dists[idx] > d) {
                            dirty = true;
                            dists[idx] = d;
                        }
                    }
                }
            }

            table[i_from][i_to] = dists[from];
        }
    }

    return table;
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_a = try run(
        \\Room "T":
        \\
        \\92tt9
        \\2929t
        \\TTt2T
        \\ttt29
        \\99t9t
        \\
        \\##.##
        \\##..#
        \\..#..
        \\#...#
        \\##.##
        \\
        \\
        \\Room "t":
        \\
        \\t9tt9
        \\9t2tt
        \\t9t9t
        \\tt22t
        \\9tt29
        \\
        \\##.##
        \\##..#
        \\..#..
        \\#..##
        \\##.##
        \\
        \\
        \\Room "9":
        \\
        \\92229
        \\ttt9t
        \\t2ttt
        \\t9t29
        \\9tt9t
        \\
        \\##.##
        \\###.#
        \\..#..
        \\#.###
        \\##.##
        \\
        \\
        \\Room "2":
        \\
        \\92299
        \\222t2
        \\222t2
        \\9t222
        \\29229
        \\
        \\##.##
        \\#..##
        \\..#..
        \\##..#
        \\##.##
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("19472200", res_a[0]);
    try std.testing.expectEqualStrings("gratis", res_a[1]);
}
