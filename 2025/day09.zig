const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");
const Vec2 = @Vector(2, i64);

pub const main = tools.defaultMain("2025/day09.txt", run);

pub fn run(input: []const u8, gpa: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(gpa);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var points: std.ArrayList(Vec2) = .empty;
    defer points.deinit(gpa);

    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("{},{}", line)) |vals| {
                try points.append(gpa, .{ @intCast(vals[0].imm), @intCast(vals[1].imm) });
            }
        }
    }

    const ans1 = ans: {
        var ans: u64 = 0;
        for (points.items, 0..) |corner0, idx| {
            for (points.items[idx + 1 ..]) |corner1| {
                ans = @max(ans, @reduce(.Mul, @abs(Vec2{ 1, 1 }) + @abs(corner1 - corner0)));
            }
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u64 = 0;
        for (points.items, 0..) |corner0, idx| {
            //print("{}/{}... cur={}\n", .{ idx, points.items.len, ans });
            for (points.items[idx + 1 ..]) |corner1| {
                //print("examining {} - {} ...\n", .{ corner0, corner1 });

                const min = @min(corner0, corner1);
                const max = @max(corner0, corner1);
                const area: u64 = @intCast(@reduce(.Mul, Vec2{ 1, 1 } + max - min));
                if (area <= ans) continue;

                const crossed = for (0..points.items.len, 1..) |idx0, idx1_| {
                    const idx1 = if (idx1_ >= points.items.len) 0 else idx1_;
                    const line_min = @min(points.items[idx0], points.items[idx1]);
                    const line_max = @max(points.items[idx0], points.items[idx1]);

                    if (line_min[0] == line_max[0]) {
                        if (min[0] < line_min[0] and line_min[0] < max[0] and min[1] < line_max[1] and max[1] > line_min[1]) {
                            //   print(" cut by vert: {} {}\n", .{ line_min, line_max });
                            break true;
                        }
                    } else {
                        assert(line_min[1] == line_max[1]);

                        if (min[1] < line_min[1] and line_min[1] < max[1] and min[0] < line_max[0] and max[0] > line_min[0]) {
                            //   print(" cut by horiz: {} {}\n", .{ line_min, line_max });
                            break true;
                        }
                    }
                } else false;

                // print("{} - {} -> {}, a={}\n", .{ corner0, corner1, crossed, @reduce(.Mul, @abs(Vec2{ 1, 1 }) + @abs(corner1 - corner0)) });
                if (!crossed) ans = @max(ans, area);
            }
        }
        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(gpa, "{}", .{ans1}),
        try std.fmt.allocPrint(gpa, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\7,1
        \\11,1
        \\11,7
        \\9,7
        \\9,5
        \\2,5
        \\2,3
        \\7,3
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("50", res_a[0]);
    try std.testing.expectEqualStrings("24", res_a[1]);
}
