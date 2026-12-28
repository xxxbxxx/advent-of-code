const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day01.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var left = std.array_list.Managed(u32).init(allocator);
    defer left.deinit();
    var right = std.array_list.Managed(u32).init(allocator);
    defer right.deinit();

    {
        var it = std.mem.tokenizeAny(u8, input, " \t\n\r");
        while (it.next()) |val| {
            try left.append(std.fmt.parseInt(u32, val, 10) catch unreachable);
            try right.append(std.fmt.parseInt(u32, it.next().?, 10) catch unreachable);
        }
    }

    std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));
    std.mem.sortUnstable(u32, right.items, {}, std.sort.asc(u32));

    const ans1 = ans: {
        var ans: u32 = 0;
        for (left.items, right.items) |l, r| {
            ans += if (l > r) l - r else r - l;
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u32 = 0;
        var i: u32 = 0;

        var prevnum: u32 = 0;
        var prevscore: u32 = 0;
        for (left.items) |num| {
            if (num == prevnum) {
                ans += prevscore;
                continue;
            }
            var count: u32 = 0;
            while (i < right.items.len and right.items[i] < num) i += 1;
            while (i < right.items.len and right.items[i] == num) {
                i += 1;
                count += 1;
            }
            prevnum = num;
            prevscore = num * count;
            ans += num * count;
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
        \\3   4
        \\4   3
        \\2   5
        \\1   3
        \\3   9
        \\3   3
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("11", res_a[0]);
    try std.testing.expectEqualStrings("31", res_a[1]);
}
