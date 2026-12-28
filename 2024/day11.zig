const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day11.txt", run);

const Cache = std.AutoHashMap(struct { u64, u8 }, u64);
fn countStones(stone: u64, blinks: u8, cache: *Cache, allocator: std.mem.Allocator) u64 {
    if (blinks == 0) return 1;

    if (cache.get(.{ stone, blinks })) |nb| return nb;

    const nb: u64 = nb: {
        var digits: [16]u8 = undefined;
        var nb_digit: u8 = 0;
        var t = stone;
        while (t > 0) {
            digits[nb_digit] = @intCast(t % 10);
            nb_digit += 1;
            t /= 10;
        }

        if (stone == 0) {
            break :nb countStones(1, blinks - 1, cache, allocator);
        } else if (nb_digit % 2 == 0) {
            var num1: u64 = 0;
            for (0..nb_digit / 2) |d| num1 = num1 * 10 + digits[nb_digit - 1 - d];
            var num2: u64 = 0;
            for (nb_digit / 2..nb_digit) |d| num2 = num2 * 10 + digits[nb_digit - 1 - d];

            break :nb countStones(num1, blinks - 1, cache, allocator) + countStones(num2, blinks - 1, cache, allocator);
        } else {
            break :nb countStones(stone * 2024, blinks - 1, cache, allocator);
        }
    };

    cache.put(allocator, .{ stone, blinks }, nb) catch unreachable;
    return nb;
}
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var stones = std.array_list.Managed(u64).init(allocator);
    defer stones.deinit();
    try stones.ensureTotalCapacity(10);
    var it = std.mem.tokenizeAny(u8, input, " \n\r");
    while (it.next()) |num| {
        try stones.append(std.fmt.parseInt(u32, num, 10) catch continue);
    }
    //std.debug.print("stones: {any}\n", .{stones.items});

    var cache: Cache = .empty;
    defer cache.deinit(allocator);

    const ans1 = ans: {
        var total: u64 = 0;
        for (stones.items) |stone| total += countStones(stone, 25, &cache, allocator);
        break :ans total;
    };

    const ans2 = ans: {
        var total: u64 = 0;
        for (stones.items) |stone| total += countStones(stone, 75, &cache, allocator);
        break :ans total;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\125 17
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("55312", res_a[0]);
    try std.testing.expectEqualStrings("65601038650482", res_a[1]);
}
