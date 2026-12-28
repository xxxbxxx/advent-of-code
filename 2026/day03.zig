const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day03.txt", run);

pub fn run(input_raw: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    _ = gpa;

    const input = std.mem.trim(u8, input_raw, " \t\n\r");
    const stride = @as(usize, 1) + (std.mem.indexOfScalar(u8, input, '\n') orelse @panic("unsupported"));
    const width = stride - 1;
    const height = @divExact(input.len + 1, stride);

    const ans1 = ans: {
        var ans: u64 = 0;

        var size: usize = 1;
        while (size < @min(width, height)) : (size += 1) {
            for (0..height - size) |y| {
                for (0..width - size) |x| {
                    if (input[y * stride + x] != '#') continue;
                    if (input[y * stride + x + size] != '#') continue;
                    if (input[(y + size) * stride + x] != '#') continue;
                    if (input[(y + size) * stride + x + size] != '#') continue;
                    ans += 1;
                }
            }
        }

        break :ans ans;
    };

    const ans2 = ans: {
        const Vec2 = @Vector(2, i32);
        const uVec2 = @Vector(2, usize);

        const bounds_min: Vec2 = .{ 0, 0 };
        const bounds_max: Vec2 = @intCast(uVec2{ width - 1, height - 1 });
        const wrap_to_next_line: Vec2 = .{ -@as(i32, @intCast(stride - 1)), 1 };

        var ans: u32 = 0;
        var p0: Vec2 = .{ -1, 0 };
        for (input, 0..) |c0, idx0| {
            p0 +%= if (p0[0] < stride - 1) .{ 1, 0 } else wrap_to_next_line;
            if (c0 != '#') continue;

            var p1: Vec2 = p0;
            for (input[idx0 + 1 ..]) |c1| {
                p1 +%= if (p1[0] < stride - 1) .{ 1, 0 } else wrap_to_next_line;
                if (c1 != '#') continue;

                const d = p1 - p0;
                if (d[0] <= 0) continue; // pour pas compter deux fois

                const p2 = p0 + Vec2{ -d[1], d[0] };
                const p3 = p2 + d;
                if (@reduce(.Or, @min(@max(p2, bounds_min), bounds_max) != p2)) continue;
                if (@reduce(.Or, @min(@max(p3, bounds_min), bounds_max) != p3)) continue;

                const idx2 = @as(usize, @intCast(p2[1])) * stride + @as(usize, @intCast(p2[0]));
                const idx3 = @as(usize, @intCast(p3[1])) * stride + @as(usize, @intCast(p3[0]));

                //const output = try allocator.dupe(u8, input);
                //defer allocator.free(output);
                //output[idx0] = '0';
                //output[idx1] = '1';
                //output[idx2] = '2';
                //output[idx3] = '3';
                //std.debug.print("{s}\n\n", .{output});

                if (input[idx2] != '#') continue;
                if (input[idx3] != '#') continue;
                ans += 1;
            }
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

    const tests = .{
        .{
            "1", "1",
            \\#...#
            \\.....
            \\.....
            \\.....
            \\#...#
        },
        .{
            "0", "1",
            \\.#...
            \\....#
            \\.....
            \\#....
            \\...#.
        },
        .{
            "0", "1",
            \\..#..
            \\.....
            \\#...#
            \\.....
            \\..#..
        },
        .{
            "0", "1",
            \\....#..
            \\.......
            \\#......
            \\.......
            \\......#
            \\.......
            \\..#....
        },
        .{
            "5", "6",
            \\#..#..#
            \\.......
            \\.......
            \\#..#..#
            \\.......
            \\.......
            \\#..#..#
        },
        .{
            "0", "6",
            \\..#....
            \\....#..
            \\.#....#
            \\...#...
            \\#....#.
            \\..#....
            \\....#..
        },
        .{
            "1", "5",
            \\#.###
            \\.##.#
            \\##.##
            \\.#.#.
            \\.##.#
        },
        .{
            "91", "196",
            \\#######
            \\#######
            \\#######
            \\#######
            \\#######
            \\#######
            \\#######
        },

        .{
            "1", "1",
            \\#...#
            \\.....
            \\.....
            \\.....
            \\#...#
        },
        .{
            "1", "1",
            \\.#..#
            \\.....
            \\.....
            \\.#..#
            \\.....
        },
        .{
            "1", "1",
            \\.....
            \\.....
            \\.##..
            \\.##..
            \\.....
        },
        .{
            "1", "5",
            \\#.###
            \\.##.#
            \\##.##
            \\.#.#.
            \\.##.#
        },

        .{
            "2", "2",
            \\#..#
            \\.##.
            \\.##.
            \\#..#
        },
        .{
            "2", "2",
            \\#...#
            \\.....
            \\..#.#
            \\.....
            \\#.#.#
        },
        .{
            "2", "4",
            \\#...#..
            \\.......
            \\..#...#
            \\.......
            \\#...#..
            \\.......
            \\..#...#
        },
        .{
            "2", "3",
            \\.##..
            \\.##.#
            \\.....
            \\#.##.
            \\..##.
        },
        .{
            "5", "6",
            \\#.#.#
            \\.....
            \\#.#.#
            \\.....
            \\#.#.#
        },
        .{
            "30", "50",
            \\#####
            \\#####
            \\#####
            \\#####
            \\#####
        },
    };

    inline for (tests, 0..) |it, idx| {
        if (true or idx == 3) {
            const res = try run(it[2], arena_alloc.allocator(), std.testing.allocator);
            try std.testing.expectEqualStrings(it[0], res[0]);
            try std.testing.expectEqualStrings(it[1], res[1]);
        }
    }
}
