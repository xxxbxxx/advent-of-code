const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day07.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    const ans1 = ans: {
        var ans: u64 = 0;
        var workset = std.array_list.Managed(u64).init(allocator);
        defer workset.deinit();
        var tmp = std.array_list.Managed(u64).init(allocator);
        defer tmp.deinit();

        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            var it2 = std.mem.tokenizeAny(u8, line, " :");
            const value: u64 = if (it2.next()) |field0| std.fmt.parseInt(u64, field0, 10) catch continue else continue;
            const firstop: u64 = if (it2.next()) |field1| std.fmt.parseInt(u64, field1, 10) catch continue else continue;
            workset.clearRetainingCapacity();
            try workset.append(firstop);
            while (it2.next()) |field| {
                const num = std.fmt.parseInt(u64, field, 10) catch continue;
                tmp.clearRetainingCapacity();
                try tmp.ensureUnusedCapacity(workset.items.len * 2);
                for (workset.items) |op| {
                    const v1 = op * num;
                    const v2 = op + num;
                    if (v1 <= value) tmp.appendAssumeCapacity(v1);
                    if (v2 <= value) tmp.appendAssumeCapacity(v2);
                }
                workset.clearRetainingCapacity();
                try workset.appendSlice(tmp.items);
            }

            const valid = for (workset.items) |op| {
                if (op == value) break true;
            } else false;
            if (valid) ans += value;
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u64 = 0;
        var workset = std.array_list.Managed(u64).init(allocator);
        defer workset.deinit();
        var tmp = std.array_list.Managed(u64).init(allocator);
        defer tmp.deinit();

        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            var it2 = std.mem.tokenizeAny(u8, line, " :");
            const value: u64 = if (it2.next()) |field0| std.fmt.parseInt(u64, field0, 10) catch continue else continue;
            const firstop: u64 = if (it2.next()) |field1| std.fmt.parseInt(u64, field1, 10) catch continue else continue;
            workset.clearRetainingCapacity();
            try workset.append(firstop);
            while (it2.next()) |field| {
                const num = std.fmt.parseInt(u64, field, 10) catch continue;
                tmp.clearRetainingCapacity();
                try tmp.ensureUnusedCapacity(workset.items.len * 3);
                for (workset.items) |op| {
                    const v1 = op * num;
                    const v2 = op + num;
                    const v3 = op * std.math.pow(u64, 10, field.len) + num;

                    if (v1 <= value) tmp.appendAssumeCapacity(v1);
                    if (v2 <= value) tmp.appendAssumeCapacity(v2);
                    if (v3 <= value) tmp.appendAssumeCapacity(v3);
                }
                workset.clearRetainingCapacity();
                try workset.appendSlice(tmp.items);
            }

            const valid = for (workset.items) |op| {
                if (op == value) break true;
            } else false;
            if (valid) ans += value;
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
        \\190: 10 19
        \\3267: 81 40 27
        \\83: 17 5
        \\156: 15 6
        \\7290: 6 8 6 15
        \\161011: 16 10 13
        \\192: 17 8 14
        \\21037: 9 7 18 13
        \\292: 11 6 16 20
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("3749", res_a[0]);
    try std.testing.expectEqualStrings("11387", res_a[1]);
}
