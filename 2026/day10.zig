const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day10.txt", run);

const Vec2 = tools.Vec2;

const Square = bitpack struct(u16) {
    dist: u12,
    num: u4,
    const nolink = ~@as(u12, 0);
};

const Region = struct {
    bots: []const Vec2,
    goals: []const Vec2,
    stride: usize,
    maze: []const u8,
};

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    const regions = blk: {
        var regs: std.ArrayList(Region) = try .initCapacity(arena, 5);
        defer regs.deinit(arena);

        var it = std.mem.tokenizeSequence(u8, input, "\n\n");
        while (it.next()) |region_text| {
            //std.debug.print("{s}\n", .{region_text});
            var bots: std.ArrayList(Vec2) = .empty;
            defer bots.deinit(arena);
            var goals: std.ArrayList(Vec2) = .empty;
            defer goals.deinit(arena);

            const maze = try arena.dupe(u8, region_text);
            const stride = std.mem.findScalar(u8, maze, '\n').? + 1;
            var y: usize = 0;
            while (y < maze.len / stride) : (y += 1) {
                for (maze[y * stride ..][0 .. stride - 1], 0..) |*c, x| {
                    switch (c.*) {
                        'S' => try goals.append(arena, .{ @intCast(x), @intCast(y) }),
                        '@' => {
                            try bots.append(arena, .{ @intCast(x), @intCast(y) });
                            c.* = '.';
                        },
                        else => {},
                    }
                }
            }
            regs.appendAssumeCapacity(.{
                .bots = try bots.toOwnedSlice(arena),
                .goals = try goals.toOwnedSlice(arena),
                .stride = stride,
                .maze = maze,
            });
        }

        break :blk try regs.toOwnedSlice(arena);
    };

    const ans1 = ans: {
        var ans: usize = 1;
        for (regions) |*r| {
            const dists = try arena.alloc(Square, r.maze.len);
            try computeDists(r, gpa, r.goals, dists);

            var sum: usize = 0;
            for (r.bots, 0..) |pos, num| {
                const idx: usize = @as(usize, @intCast(pos[1])) * r.stride + @as(usize, @intCast(pos[0]));
                assert(dists[idx].num == num);
                assert(dists[idx].dist != Square.nolink);
                sum += dists[idx].dist;
            }
            ans *= sum;
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: usize = 1;
        for (regions) |*r| {
            ans *= try solveBroadcast(r, gpa);
        }
        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{}", .{ans2}),
    };
}

fn computeDists(region: *Region, gpa: std.mem.Allocator, points: []const Vec2, dists: []Square) !void {
    const stride = region.stride;
    @memset(dists, .{ .dist = Square.nolink, .num = 15 });
    var agenda: std.ArrayList(usize) = .empty;
    defer agenda.deinit(gpa);
    for (points, 0..) |pos, num| {
        const sq: Square = .{ .dist = 0, .num = @intCast(num) };
        const idx: usize = @as(usize, @intCast(pos[1])) * stride + @as(usize, @intCast(pos[0]));
        dists[idx] = sq;
        try agenda.append(gpa, idx);
    }

    while (agenda.pop()) |idx| {
        const d = dists[idx].dist + 1;
        const num = dists[idx].num;
        for ([_]usize{ idx -% 1, idx +% 1, idx +% stride, idx -% stride }) |neib| {
            if (neib >= dists.len) continue;
            if (region.maze[neib] == '#') continue;
            if (dists[neib].dist != Square.nolink) assert(dists[neib].num == num); // zones disjointes
            if (dists[neib].dist > d) {
                dists[neib] = .{ .dist = d, .num = num };
                try agenda.append(gpa, neib);
            }
        }
    }
}

const State = [16]u16;

fn solveBroadcast(region: *Region, gpa: std.mem.Allocator) !usize {
    const stride: u16 = @intCast(region.stride);
    const n_bots: u8 = @intCast(region.bots.len);
    const maze = region.maze;

    const individual_dists = try gpa.alloc(Square, region.maze.len);
    defer gpa.free(individual_dists);
    try computeDists(region, gpa, region.goals, individual_dists);

    var init_state: State = @splat(0);

    assert(n_bots == region.goals.len);
    for (region.bots, region.goals, init_state[0..n_bots]) |start, goal, *idx| {
        const start_idx: u16 = @intCast(start[1] * stride + start[0]);
        const goal_idx: u16 = @intCast(goal[1] * stride + goal[0]);
        assert(individual_dists[start_idx].num == individual_dists[goal_idx].num);
        idx.* = start_idx;
    }

    const debug_log = false;
    const BFS = tools.BestFirstSearch(State, if (debug_log) [1024]u8 else void);
    var bfs: BFS = .init(gpa);
    defer bfs.deinit();

    try bfs.insert(.{ .rating = 0, .cost = 0, .state = init_state, .trace = undefined });
    var best_steps: u32 = 1024;
    while (bfs.pop()) |node| {
        const from = node.state;
        const steps = node.cost + 1;
        if (steps > best_steps)
            continue;

        for ("LRDU", [_]i16{ -1, 1, @intCast(stride), -@as(i16, @intCast(stride)) }) |letter, dir| {
            var to: State = @splat(0);
            var max_dist_to_goal: u32 = 0;
            for (from[0..n_bots], to[0..n_bots]) |from_idx, *to_idx| {
                const idx = from_idx +% @as(u16, @bitCast(dir));
                const possible = maze[idx] != '#';
                const i = if (possible) idx else from_idx;
                to_idx.* = i;
                max_dist_to_goal = @max(max_dist_to_goal, individual_dists[i].dist);
            }

            var trace = node.trace;
            if (debug_log)
                trace[steps - 1] = letter;

            if (max_dist_to_goal == 0) {
                if (best_steps > steps) {
                    best_steps = steps;
                    if (debug_log) {
                        std.debug.print("Found one sol: {} {s}x\n", .{ steps, trace[0..steps] });
                    }
                }
                continue;
            }

            // même dans le meilleurs des cas, c'est moins bien..
            if (steps + max_dist_to_goal >= best_steps)
                continue;

            try bfs.insert(.{
                .rating = @intCast(steps + max_dist_to_goal),
                .cost = steps,
                .state = to,
                .trace = trace,
            });
        }
    }

    //if (DFS.debug_log) {
    //    std.debug.print("\nSolution en {}: {s}\n\n", .{ dfs.best_steps, dfs.best_trace[0..dfs.best_steps] });
    //
    //    var s = init_state;
    //    for (dfs.best_trace[0..dfs.best_steps], 0..) |letter, step| {
    //        for (s[0..dfs.n_bots]) |*idx| {
    //            var new = idx.*;
    //            new +%= @bitCast(@as(i16, switch (letter) {
    //                'L' => -1,
    //                'R' => 1,
    //                'D' => @intCast(dfs.stride),
    //                'U' => -@as(i16, @intCast(dfs.stride)),
    //                else => unreachable,
    //            }));
    //            if (dfs.maze[new] != '#') idx.* = new;
    //        }
    //
    //        std.debug.print("{s}|{c}|{s}\n", .{ dfs.best_trace[0..step], letter, dfs.best_trace[step + 1 .. dfs.best_steps] });
    //        dfs.print(s);
    //    }
    //    for (s[0..dfs.n_bots]) |i| assert(dfs.maze[i] == 'S');
    //}

    return best_steps;
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();
    const res_a = try run(
        \\###################
        \\#@#...#@....#@....#
        \\#.#.#.#.###.#.#####
        \\#...#.#.#.#.#.#...#
        \\#.#####.#.#.#.#.#.#
        \\#....S#...#S#...#S#
        \\###################
        \\
        \\#########################
        \\#@..#.#@....#@..#.#@....#
        \\#.###.#.#####.#.#.#####.#
        \\#.....#.#...#.#.#.#.#...#
        \\#####.#.#.###.###.#.#.###
        \\#....S#....S#....S#....S#
        \\#########################
        \\
        \\#########################
        \\#@..#...#@....#.#@......#
        \\#.#.#.#.#.#####.#.#.#####
        \\#.#...#.#.#.....#.#.....#
        \\#.#######.#.###.#.#####.#
        \\#...#...#.#...#.#.#...#.#
        \\#.#.#.###.###.#.#.###.#.#
        \\#.#....S#.....#S#...#..S#
        \\#########################
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("48384", res_a[0]);
    try std.testing.expectEqualStrings("11424", res_a[1]); // 21*16*34
}
