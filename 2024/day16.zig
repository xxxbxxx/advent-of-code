const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const Vec2 = tools.Vec2;
const Map = tools.Map(u8, 150, 150, false);

const INF: u32 = 99999999;
const Visited = std.AutoHashMap(struct { pos: Vec2, dir: Vec2 }, struct { cost: u32, res: u32 });
const Context = struct {
    allocator: std.mem.Allocator,
    best: u32 = INF,
    visited: Visited,
    bestpaths: Map = undefined,
};

fn explore(map: *const Map, goal: Vec2, pos: Vec2, dir: Vec2, cost: u32, ctx: *Context) u32 {
    if (@reduce(.And, pos == goal)) {
        if (ctx.best > cost) {
            ctx.best = @min(ctx.best, cost);
            ctx.bestpaths = map.*;
            ctx.bestpaths.set(pos, 'O');
        }
        return cost;
    }
    if (cost >= ctx.best) return INF;

    var best = INF;
    if (ctx.visited.get(.{ .pos = pos, .dir = dir })) |prev| {
        if (prev.cost < cost) return INF;
        if (prev.cost == cost) return prev.res;
        best = prev.res;
    }
    ctx.visited.put(ctx.allocator, .{ .pos = pos, .dir = dir }, .{ .cost = cost, .res = best }) catch unreachable;

    const d1 = if (map.at(pos + dir) != '#') explore(map, goal, pos + dir, dir, cost + 1, ctx) else INF;
    if (d1 < best) {
        best = d1;
        ctx.visited.put(ctx.allocator, .{ .pos = pos, .dir = dir }, .{ .cost = cost, .res = best }) catch unreachable;

        if (best < INF and best <= ctx.best) {
            ctx.bestpaths.set(pos, 'O');
            //var buf: [4096]u8 = undefined;
            //std.debug.print("pos={}, dir={}, cost={}, best={} :\n{s}\n", .{ pos, dir, cost, best, ctx.bestpaths.printToBuf(&buf, .{}) });
        }
    }
    const d2 = explore(map, goal, pos, tools.Vec.rotate(dir, .cw), cost + 1000, ctx);
    if (d2 < best) {
        best = d2;
        ctx.visited.put(ctx.allocator, .{ .pos = pos, .dir = dir }, .{ .cost = cost, .res = best }) catch unreachable;
    }
    const d3 = explore(map, goal, pos, tools.Vec.rotate(dir, .ccw), cost + 1000, ctx);
    if (d3 < best) {
        best = d3;
        ctx.visited.put(ctx.allocator, .{ .pos = pos, .dir = dir }, .{ .cost = cost, .res = best }) catch unreachable;
    }

    return best;
}

pub const main = tools.defaultMain("2024/day16.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var base_map: Map = .{ .default_tile = ' ' };
    base_map.fill(' ', null);
    base_map.initFromText(input);

    const start = base_map.find('S').?;
    const goal = base_map.find('E').?;

    var ctx: Context = .{ .allocator = allocator, .visited = .empty };
    defer ctx.visited.deinit(allocator);
    const ans1 = explore(&base_map, goal, start, Vec2{ 1, 0 }, 0, &ctx);

    //var buf: [65535]u8 = undefined;
    //std.debug.print("map:\n{s}\n", .{ctx.bestpaths.printToBuf(&buf, .{})});

    const ans2 = ans: {
        var count: u32 = 0;
        for (ctx.bestpaths.map) |t| count += @intFromBool(t == 'O');
        break :ans count;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\###############
        \\#.......#....E#
        \\#.#.###.#.###.#
        \\#.....#.#...#.#
        \\#.###.#####.#.#
        \\#.#.#.......#.#
        \\#.#.#####.###.#
        \\#...........#.#
        \\###.#.#####.#.#
        \\#...#.....#.#.#
        \\#.#.#.###.#.#.#
        \\#.....#...#.#.#
        \\#.###.#.#.#.#.#
        \\#S..#.....#...#
        \\###############
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("7036", res_a[0]);
    try std.testing.expectEqualStrings("45", res_a[1]);

    const res_b = try run(
        \\#################
        \\#...#...#...#..E#
        \\#.#.#.#.#.#.#.#.#
        \\#.#.#.#...#...#.#
        \\#.#.#.#.###.#.#.#
        \\#...#.#.#.....#.#
        \\#.#.#.#.#.#####.#
        \\#.#...#.#.#.....#
        \\#.#.#####.#.###.#
        \\#.#.#.......#...#
        \\#.#.###.#####.###
        \\#.#.#...#.....#.#
        \\#.#.#.#####.###.#
        \\#.#.#.........#.#
        \\#.#.#.#########.#
        \\#S#.............#
        \\#################
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("11048", res_b[0]);
    try std.testing.expectEqualStrings("64", res_b[1]);
}
