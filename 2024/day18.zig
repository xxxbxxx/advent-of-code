const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const Vec2 = tools.Vec2;
const Map = tools.Map(u16, 71, 71, false);

var title_tochar_threshold: u16 = 0;
fn tileToChar(t: u16) u8 {
    return if (t <= title_tochar_threshold) '#' else '.';
}

pub const main = tools.defaultMain("2024/day18.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const size: i32 = if (input.len < 250) 7 else 71;
    const goal: Vec2 = .{ size - 1, size - 1 };
    const start: Vec2 = .{ 0, 0 };
    const part1_ticks: u16 = if (input.len < 250) 12 else 1024;

    var map: Map = .{ .default_tile = 9999 };

    {
        var tick: u16 = 1;
        var lines_it = std.mem.tokenizeAny(u8, input, "\n\r ");
        while (lines_it.next()) |line| : (tick += 1) {
            if (tools.match_pattern("{},{}", line)) |vals| {
                const pos: Vec2 = .{ @intCast(vals[0].imm), @intCast(vals[1].imm) };
                map.set(pos, tick);
            }
        }
    }

    //var buf: [5000]u8 = undefined;
    //std.debug.print("{s}\n", .{map.printToBuf(&buf, .{
    //    .tileToCharFn = Map.intToChar,
    //    //.clip = .{ .min = .{ 0, 0 }, .max = .{ size, size } },
    //})});

    const ans1 = ans: {
        const State = struct {
            pos: Vec2,
            //tick: u16,
        };
        var bfs = tools.BestFirstSearch(State, void).init(allocator);
        defer bfs.deinit();
        try bfs.insert(.{
            .rating = @intCast(0 + tools.Vec.dist(goal, start)),
            .cost = 0,
            .state = .{ .pos = start }, //, .tick = 0 },
            .trace = {},
        });
        while (bfs.pop()) |cur| {
            if (@reduce(.And, cur.state.pos == goal)) {
                break :ans cur.cost;
            }

            for (tools.Vec.cardinal4_dirs) |d| {
                const p = cur.state.pos + d;
                if (@reduce(.Or, p < Vec2{ 0, 0 }) or @reduce(.Or, p >= Vec2{ size, size }))
                    continue;
                if (map.at(p) <= part1_ticks) continue; //cur.cost + 1) continue;
                try bfs.insert(.{
                    .rating = @intCast(cur.cost + 1 + tools.Vec.dist(goal, p)),
                    .cost = cur.cost + 1,
                    .state = .{ .pos = p }, //, .tick = cur.state.tick + 1 },
                    .trace = {},
                });
            }
        }
        @panic("not found");
    };

    const ans2 = ans: {
        next_tick: for (0..10000) |ref_tick| {
            const State = struct {
                pos: Vec2,
                //tick: u16,
            };
            var bfs = tools.BestFirstSearch(State, void).init(allocator);
            defer bfs.deinit();
            try bfs.insert(.{
                .rating = @intCast(0 + tools.Vec.dist(goal, start)),
                .cost = 0,
                .state = .{ .pos = start }, //, .tick = 0 },
                .trace = {},
            });
            while (bfs.pop()) |cur| {
                if (@reduce(.And, cur.state.pos == goal)) {
                    continue :next_tick;
                }

                for (tools.Vec.cardinal4_dirs) |d| {
                    const p = cur.state.pos + d;
                    if (@reduce(.Or, p < Vec2{ 0, 0 }) or @reduce(.Or, p >= Vec2{ size, size }))
                        continue;
                    if (map.at(p) <= ref_tick) continue;
                    try bfs.insert(.{
                        .rating = @intCast(cur.cost + 1 + tools.Vec.dist(goal, p)),
                        .cost = cur.cost + 1,
                        .state = .{ .pos = p }, //, .tick = cur.state.tick + 1 },
                        .trace = {},
                    });
                }
            }

            {
                var tick: u16 = 1;
                var lines_it = std.mem.tokenizeAny(u8, input, "\n\r ");
                while (lines_it.next()) |line| : (tick += 1) {
                    if (tick == ref_tick)
                        break :ans line;
                }
            }
        }
        unreachable;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{s}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\5,4
        \\4,2
        \\4,5
        \\3,0
        \\2,1
        \\6,3
        \\2,4
        \\1,5
        \\0,6
        \\3,3
        \\2,6
        \\5,1
        \\1,2
        \\5,5
        \\2,5
        \\6,5
        \\1,4
        \\0,4
        \\6,4
        \\1,1
        \\6,1
        \\1,0
        \\0,5
        \\1,6
        \\2,0
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("22", res_a[0]);
    try std.testing.expectEqualStrings("6,1", res_a[1]);
}
