const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const Vec2 = tools.Vec2;
const Map = tools.Map(u8, 150, 150, false);
const DistMap = tools.Map(u16, 150, 150, false);
const HashSet = std.AutoHashMap(Vec2, void);

fn fillDist(map: *const Map, distmap: *DistMap, pos: Vec2, cost: u16) void {
    for (tools.Vec.cardinal4_dirs) |d| {
        const p = pos + d;
        const tile = map.get(p) orelse continue;
        if (tile != '.') continue;
        const cur = distmap.get(p) orelse 0xFFFF;
        if (cur <= cost + 1) continue;
        distmap.set(p, cost + 1);
        fillDist(map, distmap, p, cost + 1);
    }
}

const Visited = std.AutoHashMap(Vec2, u32);

fn findShortcut(allocator: std.mem.Allocator, hash: *HashSet, visited: *Visited, disttogoal: *const DistMap, bestracetime: u32, threshold: u32, p1: Vec2, dist_from_start: u32, budget: u8) void {
    {
        const ret = visited.getOrPut(allocator, p1) catch unreachable;
        if (ret.found_existing and ret.value_ptr.* <= dist_from_start)
            return; // prune
        ret.value_ptr.* = dist_from_start;
    }

    for (tools.Vec.cardinal4_dirs) |d2| {
        const p2 = p1 + d2;

        const tile = disttogoal.get(p2) orelse continue;
        if (tile != 0xFFFF) {
            const dist_to_goal_after = tile;
            if (dist_from_start + 1 + dist_to_goal_after < bestracetime) {
                const shortcut_gain = bestracetime - (dist_from_start + 1 + dist_to_goal_after);
                if (shortcut_gain >= threshold) {
                    _ = hash.getOrPut(allocator, p2) catch unreachable;
                }
            }
        }

        if (budget > 1) {
            findShortcut(allocator, hash, visited, disttogoal, bestracetime, threshold, p2, dist_from_start + 1, budget - 1);
        }
    }
}

pub const main = tools.defaultMain("2024/day20.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var map: Map = .{ .default_tile = ' ' };
    map.initFromText(input);
    const start = map.find('S').?;
    const goal = map.find('E').?;
    map.set(start, '.');
    map.set(goal, '.');

    const threshold: u32 = if (input.len < 1000) 50 else 100;

    var disttogoal_map: DistMap = .{ .default_tile = 0xFFFF };
    disttogoal_map.set(goal, 0);
    fillDist(&map, &disttogoal_map, goal, 0);
    var distfromstart_map: DistMap = .{ .default_tile = 0xFFFF };
    distfromstart_map.set(start, 0);
    fillDist(&map, &distfromstart_map, start, 0);

    const bestracetime = disttogoal_map.get(start).?;
    //std.debug.print("racetime={}\n", .{bestracetime});
    assert(distfromstart_map.get(goal) == disttogoal_map.get(start));

    const ans1: u32 = ans: {
        var count: u32 = 0;
        var hash: HashSet = .empty;
        defer hash.deinit(allocator);
        var visited: Visited = .empty;
        defer visited.deinit(allocator);

        var it = disttogoal_map.iter(null);
        while (it.nextPos()) |p0| {
            const dist_from_start_before = distfromstart_map.get(p0) orelse continue;
            if (dist_from_start_before == 0xFFFF) continue;

            visited.clearRetainingCapacity();
            hash.clearRetainingCapacity();
            for (tools.Vec.cardinal4_dirs) |d1| {
                const p1 = p0 + d1;
                //const first = distfromstart_map.get(p1) orelse continue;
                //if (first != 0xFFFF) continue;
                findShortcut(allocator, &hash, &visited, &disttogoal_map, bestracetime, threshold, p1, dist_from_start_before + 1, 2 - 1);
            }
            count += hash.count();
        }
        break :ans count;
    };

    const ans2: u32 = ans: {
        var count: u32 = 0;
        var hash: HashSet = .empty;
        defer hash.deinit(allocator);
        var visited: Visited = .empty;
        defer visited.deinit(allocator);

        var it = disttogoal_map.iter(null);
        while (it.nextPos()) |p0| {
            const dist_from_start_before = distfromstart_map.get(p0) orelse continue;
            if (dist_from_start_before == 0xFFFF) continue;

            visited.clearRetainingCapacity();
            hash.clearRetainingCapacity();
            for (tools.Vec.cardinal4_dirs) |d1| {
                const p1 = p0 + d1;
                //const first = distfromstart_map.get(p1) orelse continue;
                //if (first != 0xFFFF) continue;
                findShortcut(allocator, &hash, &visited, &disttogoal_map, bestracetime, threshold, p1, dist_from_start_before + 1, 20 - 1);
            }
            count += hash.count();
        }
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
        \\#...#...#.....#
        \\#.#.#.#.#.###.#
        \\#S#...#.#.#...#
        \\#######.#.#.###
        \\#######.#.#...#
        \\#######.#.###.#
        \\###..E#...#...#
        \\###.#######.###
        \\#...###...#...#
        \\#.#####.#.###.#
        \\#.#...#.#.#...#
        \\#.#.#.#.#.#.###
        \\#...#...#...###
        \\###############
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("1", res_a[0]);
    try std.testing.expectEqualStrings("285", res_a[1]);
}
