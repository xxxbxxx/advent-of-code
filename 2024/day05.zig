const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day05.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    const Order = struct {
        lo: u32,
        hi: u32,
        fn lessThan(context: std.array_hash_map.Auto(@This(), void), lhs: u32, rhs: u32) bool {
            return !context.contains(.{ .lo = rhs, .hi = lhs });
        }
    };
    var rules: std.array_hash_map.Auto(Order, void) = .empty;
    defer rules.deinit(allocator);
    var list = std.array_list.Managed([]u32).init(allocator);
    defer list.deinit();
    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("{}|{}", line)) |vals| {
                const o: Order = .{ .lo = @intCast(vals[0].imm), .hi = @intCast(vals[1].imm) };
                try rules.put(allocator, o, {});
            } else {
                var it2 = std.mem.tokenizeAny(u8, line, " ,");
                var pages = std.array_list.Managed(u32).init(arena);
                try pages.ensureUnusedCapacity(20);
                while (it2.next()) |val| {
                    try pages.append(std.fmt.parseInt(u32, val, 10) catch continue);
                }
                if (pages.items.len > 0) {
                    try list.append(try pages.toOwnedSlice());
                }
            }
        }

        //for (rules.keys()) |o| std.debug.print("order: {}|{}\n", .{ o.lo, o.hi });
    }

    const ans1 = ans: {
        var ans: u64 = 0;
        for (list.items) |pages| {
            const ok = ordered: for (pages, 0..) |p0, i| {
                for (pages[i + 1 ..]) |p1| {
                    if (rules.contains(.{ .lo = p1, .hi = p0 }))
                        break :ordered false;
                }
            } else true;

            if (!ok)
                continue;
            //std.debug.print("sorted: {any}\n", .{pages});
            ans += pages[pages.len / 2];
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u64 = 0;
        for (list.items) |pages| {
            const ok = ordered: for (pages, 0..) |p0, i| {
                for (pages[i + 1 ..]) |p1| {
                    if (rules.contains(.{ .lo = p1, .hi = p0 }))
                        break :ordered false;
                }
            } else true;
            if (ok) continue;

            // mm ça marche sans doute parceque les rules sont complètes avec toutes les valeurs ou un truc comme ça? chelou.
            std.sort.insertion(u32, pages, rules, Order.lessThan);
            //std.debug.print("sorted: {any}\n", .{pages});
            ans += pages[pages.len / 2];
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
        \\47|53
        \\97|13
        \\97|61
        \\97|47
        \\75|29
        \\61|13
        \\75|53
        \\29|13
        \\97|29
        \\53|29
        \\61|53
        \\97|53
        \\61|29
        \\47|13
        \\75|47
        \\97|75
        \\47|61
        \\75|61
        \\47|29
        \\75|13
        \\53|13
        \\
        \\75,47,61,53,29
        \\97,61,53,29,13
        \\75,29,13
        \\75,97,47,61,53
        \\61,13,29
        \\97,13,75,29,47
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("143", res_a[0]);
    try std.testing.expectEqualStrings("123", res_a[1]);
}
