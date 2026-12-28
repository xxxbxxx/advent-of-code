const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day25.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var locks = std.array_list.Managed([5]u8).init(allocator);
    defer locks.deinit();

    var keys = std.array_list.Managed([5]u8).init(allocator);
    defer keys.deinit();

    var input_it = std.mem.tokenizeSequence(u8, input, "\n\n");
    while (input_it.next()) |grid| {
        var grid_it = std.mem.tokenizeAny(u8, grid, " \n");
        const rows: [7][]const u8 = .{
            grid_it.next() orelse @panic("unsupported input"),
            grid_it.next() orelse @panic("unsupported input"),
            grid_it.next() orelse @panic("unsupported input"),
            grid_it.next() orelse @panic("unsupported input"),
            grid_it.next() orelse @panic("unsupported input"),
            grid_it.next() orelse @panic("unsupported input"),
            grid_it.next() orelse @panic("unsupported input"),
        };

        const is_lock = std.mem.eql(u8, rows[0], "#####");
        const is_key = std.mem.eql(u8, rows[0], ".....");
        assert(is_lock or is_key);
        if (is_lock) assert(std.mem.eql(u8, rows[6], "....."));
        if (is_key) assert(std.mem.eql(u8, rows[6], "#####"));
        const char: u8 = if (is_lock) '.' else '#';

        var heights: [5]?u8 = @splat(null);
        for (rows[1..6], 0..5) |line, row| {
            for (line, &heights) |c, *height| {
                if (height.* != null) continue;
                if (c == char) height.* = @intCast(row);
            }
        }

        const new = if (is_lock) try locks.addOne() else try keys.addOne();
        for (new, heights) |*to, from| to.* = from orelse 5;
    }

    //for (locks.items) |it| std.debug.print("lock: {any}\n", .{it});
    //for (keys.items) |it| std.debug.print("key: {any}\n", .{it});

    const ans1: u32 = ans: {
        var count: u32 = 0;
        for (locks.items) |lock| {
            for (keys.items) |key| {
                const fits = for (lock, key) |l, k| {
                    if (l > k) break false;
                } else true;
                count += @intFromBool(fits);
            }
        }
        break :ans count;
    };

    const ans2 = "gratis";

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{s}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\#####
        \\.####
        \\.####
        \\.####
        \\.#.#.
        \\.#...
        \\.....
        \\
        \\#####
        \\##.##
        \\.#.##
        \\...##
        \\...#.
        \\...#.
        \\.....
        \\
        \\.....
        \\#....
        \\#....
        \\#...#
        \\#.#.#
        \\#.###
        \\#####
        \\
        \\.....
        \\.....
        \\#.#..
        \\###..
        \\###.#
        \\###.#
        \\#####
        \\
        \\.....
        \\.....
        \\.....
        \\#....
        \\#.#..
        \\#.#.#
        \\#####
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("3", res_a[0]);
    try std.testing.expectEqualStrings("gratis", res_a[1]);
}
