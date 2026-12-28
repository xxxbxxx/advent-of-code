const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day08.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const trimed_input = std.mem.trim(u8, input, "\n\r");
    const stride: usize = @intCast(std.mem.indexOfScalar(u8, trimed_input, '\n').? + 1);
    const width: i32 = @intCast(stride - 1);
    const height: i32 = @intCast(@divExact(trimed_input.len + 1, stride));

    const Coord = [2]i32;
    var antennas: [128]?std.array_list.Managed(Coord) = @splat(null);
    defer for (antennas) |antenna| if (antenna) |a| a.deinit();

    var total: u32 = 0;
    for (trimed_input, 0..) |c, i| {
        if (c == '.' or c == '\n') continue;
        const p: Coord = .{ @intCast(i % stride), @intCast(i / stride) };
        total += 1;
        if (antennas[c]) |*list| {
            try list.append(p);
        } else {
            antennas[c] = std.array_list.Managed(Coord).init(allocator);
            try antennas[c].?.append(p);
        }
    }

    const ans1 = ans: {
        var antinodes: std.array_hash_map.Auto(Coord, void) = .empty;
        defer antinodes.deinit(allocator);
        for (antennas) |optlist| if (optlist) |list| {
            // antinodes.clearRetainingCapacity();
            for (list.items, 0..) |a1, i| {
                for (list.items[i + 1 ..]) |a2| {
                    const p1: Coord = .{ a2[0] + (a2[0] - a1[0]), a2[1] + (a2[1] - a1[1]) };
                    const p2: Coord = .{ a1[0] - (a2[0] - a1[0]), a1[1] - (a2[1] - a1[1]) };
                    if (p1[0] >= 0 and p1[1] >= 0 and p1[0] < width and p1[1] < height) try antinodes.put(allocator, p1, {});
                    if (p2[0] >= 0 and p2[1] >= 0 and p2[0] < width and p2[1] < height) try antinodes.put(allocator, p2, {});
                }
            }
        };
        break :ans antinodes.count();
    };

    const ans2 = ans: {
        var antinodes: std.array_hash_map.Auto(Coord, void) = .empty;
        defer antinodes.deinit(allocator);
        for (antennas) |optlist| if (optlist) |list| {
            // antinodes.clearRetainingCapacity();
            for (list.items, 0..) |a1, i| {
                try antinodes.put(allocator, a1, {});
                for (list.items[i + 1 ..]) |a2| {
                    try antinodes.put(allocator, a2, {});
                    var repeat: i32 = 0;
                    while (true) : (repeat += 1) {
                        const p1: Coord = .{ a2[0] + repeat * (a2[0] - a1[0]), a2[1] + repeat * (a2[1] - a1[1]) };
                        const p2: Coord = .{ a1[0] - repeat * (a2[0] - a1[0]), a1[1] - repeat * (a2[1] - a1[1]) };
                        const inbound1 = (p1[0] >= 0 and p1[1] >= 0 and p1[0] < width and p1[1] < height);
                        const inbound2 = (p2[0] >= 0 and p2[1] >= 0 and p2[0] < width and p2[1] < height);
                        if (inbound1) try antinodes.put(allocator, p1, {});
                        if (inbound2) try antinodes.put(allocator, p2, {});
                        if (!inbound1 and !inbound2) break;
                    }
                }
            }
        };
        break :ans antinodes.count();
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\............
        \\........0...
        \\.....0......
        \\.......0....
        \\....0.......
        \\......A.....
        \\............
        \\............
        \\........A...
        \\.........A..
        \\............
        \\............
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("14", res_a[0]);
    try std.testing.expectEqualStrings("34", res_a[1]);
}
