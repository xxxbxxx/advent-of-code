const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day02.txt", run);

fn checkSafe(list: []const u32) bool {
    if (list.len < 2) return false;

    var prev: u32 = list[0];
    const is_asc = (list[0] < list[1]);
    if (is_asc) {
        for (list[1..]) |cur| {
            if (cur <= prev or cur > prev + 3) return false;
            prev = cur;
        }
    } else {
        for (list[1..]) |cur| {
            if (cur >= prev or prev > cur + 3) return false;
            prev = cur;
        }
    }
    return true;
}

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    var all = std.array_list.Managed([]u32).init(arena);
    defer (all.deinit());
    try all.ensureTotalCapacity(1000);

    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            var list = std.array_list.Managed(u32).init(arena);
            defer (list.deinit());

            var it2 = std.mem.tokenizeAny(u8, line, " ");
            while (it2.next()) |num| {
                try list.append(std.fmt.parseInt(u32, num, 10) catch continue);
            }
            try all.append(try list.toOwnedSlice());
        }
    }

    const ans1 = ans: {
        var ans: u64 = 0;
        for (all.items) |list|
            ans += @intFromBool(checkSafe(list));
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u64 = 0;
        next_list: for (all.items) |list| {
            if (checkSafe(list)) {
                ans += 1;
                continue :next_list;
            }

            for (list, 0..) |_, i| {
                const fixed = try std.mem.concat(arena, u32, &.{ list[0..i], list[i + 1 ..] });
                if (checkSafe(fixed)) {
                    ans += 1;
                    continue :next_list;
                }
            }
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
        \\7 6 4 2 1
        \\1 2 7 8 9
        \\9 7 6 2 1
        \\1 3 2 4 5
        \\8 6 4 4 1
        \\1 3 6 7 9
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("2", res_a[0]);
    try std.testing.expectEqualStrings("4", res_a[1]);
}
