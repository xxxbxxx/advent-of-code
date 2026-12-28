const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");

pub const main = tools.defaultMain("2025/day04.txt", run);

fn process(lines: []const []const u8, next_lines: []const []u8) u32 {
    var total: u32 = 0;
    for (lines[0 .. lines.len - 2], lines[1 .. lines.len - 1], lines[2..], next_lines[1 .. lines.len - 1]) |line0, line1, line2, next_line| {
        var char00: u8 = '.';
        var char01: u8 = '.';
        var char02: u8 = '.';
        var char10: u8 = line0[0];
        var char11: u8 = line1[0];
        var char12: u8 = line2[0];
        for (line0[1..], line1[1..], line2[1..], next_line[0 .. line1.len - 1]) |char20, char21, char22, *next| {
            const neib: u8 = @as(u8, @intFromBool(char00 == '@')) + @as(u8, @intFromBool(char10 == '@')) + @as(u8, @intFromBool(char20 == '@')) + //
                @as(u8, @intFromBool(char01 == '@')) + @as(u8, @intFromBool(char21 == '@')) + //
                @as(u8, @intFromBool(char02 == '@')) + @as(u8, @intFromBool(char12 == '@')) + @as(u8, @intFromBool(char22 == '@')); //
            total += @intFromBool(char11 == '@' and neib < 4);
            next.* = if (char11 == '@' and neib >= 4) '@' else '.';

            char00 = char10;
            char01 = char11;
            char02 = char12;
            char10 = char20;
            char11 = char21;
            char12 = char22;
        }
    }

    return total;
}

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var arena_alloc: std.heap.ArenaAllocator = .init(allocator);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    var ans1: u32 = 0;
    var ans2: u32 = 0;

    var lines: std.ArrayList([]const u8) = .empty;
    var pingpong: [2]std.ArrayList([]u8) = .{ .empty, .empty };

    const empty_line: [1000]u8 = @splat('.');
    var it = std.mem.tokenizeAny(u8, input, "\n\r");

    var firstline: []const u8 = it.next().?;
    firstline = firstline.ptr[0 .. firstline.len + 1];
    try lines.append(arena, empty_line[0..firstline.len]);
    try lines.append(arena, firstline);
    while (it.next()) |line2| {
        try lines.append(arena, line2.ptr[0 .. line2.len + 1]);
    }
    try lines.append(arena, empty_line[0..firstline.len]);

    for (&pingpong) |*nextlines| {
        try nextlines.ensureUnusedCapacity(arena, lines.items.len);
        for (lines.items) |_| {
            const line = try arena.alloc(u8, firstline.len);
            @memset(line, '.');
            try nextlines.append(allocator, line);
        }
    }

    ans1 += process(lines.items, pingpong[0].items);

    var alt: u32 = 0;
    ans2 += ans1;
    while (true) : (alt = 1 - alt) {
        const a = process(pingpong[alt].items, pingpong[1 - alt].items);
        ans2 += a;
        if (a == 0) break;
    }
    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\..@@.@@@@.
        \\@@@.@.@.@@
        \\@@@@@.@.@@
        \\@.@@@@..@.
        \\@@.@@@@.@@
        \\.@@@@@@@.@
        \\.@.@.@.@@@
        \\@.@@@.@@@@
        \\.@@@@@@@@.
        \\@.@.@@@.@.
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("13", res_a[0]);
    try std.testing.expectEqualStrings("43", res_a[1]);
}
