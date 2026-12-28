const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const Vec2 = tools.Vec2;
const Map = tools.Map(u8, 64 * 2, 64, false);

fn makeRoom(m: *Map, pos: Vec2, dir: Vec2) bool {
    switch (m.at(pos + dir)) {
        else => unreachable,
        '.' => return true,
        '#' => return false,
        'O' => {
            if (makeRoom(m, pos + dir, dir)) {
                m.set(pos + dir + dir, 'O');
                m.set(pos + dir, '.');
                return true;
            } else return false;
        },
        '[' => {
            if (dir[0] != 0) {
                assert(dir[0] > 0);
                if (makeRoom(m, pos + dir + Vec2{ 1, 0 }, dir)) {
                    m.set(pos + dir + dir + Vec2{ 1, 0 }, ']');
                    m.set(pos + dir + dir, '[');
                    m.set(pos + dir, '.');
                    return true;
                } else return false;
            } else {
                const backup = m.*;
                if (makeRoom(m, pos + dir, dir)) {
                    if (makeRoom(m, pos + Vec2{ 1, 0 } + dir, dir)) {
                        m.set(pos + Vec2{ 1, 0 } + dir + dir, ']');
                        m.set(pos + dir + dir, '[');
                        m.set(pos + dir + Vec2{ 1, 0 }, '.');
                        m.set(pos + dir, '.');
                        return true;
                    } else {
                        m.* = backup;
                        return false;
                    }
                } else return false;
            }
        },
        ']' => {
            if (dir[0] != 0) {
                assert(dir[0] < 0);
                if (makeRoom(m, pos + dir + Vec2{ -1, 0 }, dir)) {
                    m.set(pos + dir + dir + Vec2{ -1, 0 }, '[');
                    m.set(pos + dir + dir, ']');
                    m.set(pos + dir, '.');
                    return true;
                } else return false;
            } else {
                const backup = m.*;
                if (makeRoom(m, pos + dir, dir)) {
                    if (makeRoom(m, pos + Vec2{ -1, 0 } + dir, dir)) {
                        m.set(pos + Vec2{ -1, 0 } + dir + dir, '[');
                        m.set(pos + dir + dir, ']');
                        m.set(pos + dir + Vec2{ -1, 0 }, '.');
                        m.set(pos + dir, '.');
                        return true;
                    } else {
                        m.* = backup;
                        return false;
                    }
                } else return false;
            }
        },
    }
}

pub const main = tools.defaultMain("2024/day15.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var lines_it = std.mem.tokenizeSequence(u8, input, "\n\n");

    var base_map: Map = .{ .default_tile = ' ' };
    base_map.initFromText(lines_it.next().?);

    const input_seq = lines_it.next().?;

    const start = base_map.find('@').?;
    base_map.set(start, '.');
    //var buf: [65535]u8 = undefined;
    //std.debug.print("map:\n {s}\n", .{map.printToBuf(&buf, .{ .pos = start })});

    const ans1 = ans: {
        var map: Map = base_map;
        var pos = start;
        for (input_seq) |move| {
            const dir = switch (move) {
                '^' => tools.Vec.cardinal4_dirs[0],
                '<' => tools.Vec.cardinal4_dirs[1],
                '>' => tools.Vec.cardinal4_dirs[2],
                'v' => tools.Vec.cardinal4_dirs[3],
                else => continue,
            };
            if (makeRoom(&map, pos, dir))
                pos += dir;
            //std.debug.print("map:\n {s}\n", .{map.printToBuf(&buf, .{ .pos = pos })});
        }

        var ans: i64 = 0;
        var it = map.iter(null);
        while (it.nextPos()) |p| {
            if (map.at(p) == 'O')
                ans += @reduce(.Add, p * Vec2{ 1, 100 });
        }
        break :ans ans;
    };

    const ans2: i64 = ans: {
        var map: Map = .{ .default_tile = ' ' };
        {
            var it = base_map.iter(null);
            while (it.nextPos()) |p| {
                const new = switch (base_map.at(p)) {
                    '.' => "..",
                    '#' => "##",
                    'O' => "[]",
                    else => "  ",
                };
                map.set(p * Vec2{ 2, 1 } + Vec2{ 0, 0 }, new[0]);
                map.set(p * Vec2{ 2, 1 } + Vec2{ 1, 0 }, new[1]);
            }
            //std.debug.print("map:\n {s}\n", .{map.printToBuf(&buf, .{ .pos = start * Vec2{ 2, 1 } })});
        }
        var pos = start * Vec2{ 2, 1 };
        for (input_seq) |move| {
            const dir = switch (move) {
                '^' => tools.Vec.cardinal4_dirs[0],
                '<' => tools.Vec.cardinal4_dirs[1],
                '>' => tools.Vec.cardinal4_dirs[2],
                'v' => tools.Vec.cardinal4_dirs[3],
                else => continue,
            };
            if (makeRoom(&map, pos, dir))
                pos += dir;
            //std.debug.print("map:\n {s}\n", .{map.printToBuf(&buf, .{ .pos = pos })});
        }

        var ans: i64 = 0;
        var it = map.iter(null);
        while (it.nextPos()) |p| {
            if (map.at(p) == '[')
                ans += @reduce(.Add, p * Vec2{ 1, 100 });
        }
        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\########
        \\#..O.O.#
        \\##@.O..#
        \\#...O..#
        \\#.#.O..#
        \\#...O..#
        \\#......#
        \\########
        \\
        \\<^^>>>vv<v>>v<<
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("2028", res_a[0]);
    try std.testing.expectEqualStrings("1751", res_a[1]);

    const res_b = try run(
        \\##########
        \\#..O..O.O#
        \\#......O.#
        \\#.OO..O.O#
        \\#..O@..O.#
        \\#O#..O...#
        \\#O..O..O.#
        \\#.OO.O.OO#
        \\#....O...#
        \\##########
        \\
        \\<vv>^<v^>v>^vv^v>v<>v^v<v<^vv<<<^><<><>>v<vvv<>^v^>^<<<><<v<<<v^vv^v>^
        \\vvv<<^>^v^^><<>>><>^<<><^vv^^<>vvv<>><^^v>^>vv<>v<<<<v<^v>^<^^>>>^<v<v
        \\><>vv>v^v^<>><>>>><^^>vv>v<^^^>>v^v^<^^>v^^>v^<^v>v<>>v^v^<v>v^^<^^vv<
        \\<<v<^>>^^^^>>>v^<>vvv^><v<<<>^^^vv^<vvv>^>v<^^^^v<>^>vvvv><>>v^<<^^^^^
        \\^><^><>>><>^^<<^^v>>><^<v>^<vv>>v>>>^v><>^v><<<<v>>v<v<v>vvv>^<><<>^><
        \\^>><>^v<><^vvv<^^<><v<<<<<><^v<<<><<<^^<v<^^^><^>>^<v^><<<^>>^v<v^v<v^
        \\>^>>^v>vv>^<<^v<>><<><<v<<v><>v<^vv<<<>^^v^>^^>>><<^v>>v^v><^^>>^<>vv^
        \\<><^^>^^^<><vvvvv^v<v<<>^v<v>v<<^><<><<><<<^^<<<^<<>><<><^^^>^^<>^>v<>
        \\^^>vv<^v^v<vv>^<><v<^v>^^^>>>^^vvv^>vvv<>>>^<^>>>>>^<<^v>^vvv<>^<><<v>
        \\v^^>>><<^^<>>^v^<v^vv<>v^<<>^<^v^v><^<<<><<^<v><v<>vv>>v><v^<vv<>v^<<^
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("10092", res_b[0]);
    try std.testing.expectEqualStrings("9021", res_b[1]);
}
