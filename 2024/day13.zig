const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day13.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const ans1 = ans: {
        var ans: u64 = 0;
        var lines_it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (lines_it.next()) |line| {
            const line2 = lines_it.next() orelse unreachable;
            const line3 = lines_it.next() orelse unreachable;

            const button_A: [2]i32 = if (tools.match_pattern("Button A: X+{}, Y+{}", line)) |vals|
                .{ @intCast(vals[0].imm), @intCast(vals[1].imm) }
            else
                unreachable;
            const button_B: [2]i32 = if (tools.match_pattern("Button B: X+{}, Y+{}", line2)) |vals|
                .{ @intCast(vals[0].imm), @intCast(vals[1].imm) }
            else
                unreachable;
            const prize: [2]i32 = if (tools.match_pattern("Prize: X={}, Y={}", line3)) |vals|
                .{ @intCast(vals[0].imm), @intCast(vals[1].imm) }
            else
                unreachable;

            //std.debug.print("A={any}, B={any}, prize={any}\n", .{ button_A, button_B, prize });

            // n*ax+m*bx=px;
            // n*ay+m*by=py;
            //
            // n*ax*by+m*bxby - n*ay*bx+m*by*bx = px*by-py*bx;
            // n*(ax*by - ay*bx) = px*by-py*bx;
            const a = std.math.divExact(i32, prize[0] * button_B[1] - prize[1] * button_B[0], button_A[0] * button_B[1] - button_A[1] * button_B[0]) catch continue;
            const b = std.math.divExact(i32, prize[0] * button_A[1] - prize[1] * button_A[0], button_B[0] * button_A[1] - button_B[1] * button_A[0]) catch continue;
            //std.debug.print("a={}, b={}\n", .{ a, b });
            if (a < 0 or b < 0) continue;

            ans += @intCast(a * 3 + b * 1);
        }

        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u64 = 0;
        var lines_it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (lines_it.next()) |line| {
            const line2 = lines_it.next() orelse unreachable;
            const line3 = lines_it.next() orelse unreachable;

            const button_A: [2]i64 = if (tools.match_pattern("Button A: X+{}, Y+{}", line)) |vals|
                .{ @intCast(vals[0].imm), @intCast(vals[1].imm) }
            else
                unreachable;
            const button_B: [2]i64 = if (tools.match_pattern("Button B: X+{}, Y+{}", line2)) |vals|
                .{ @intCast(vals[0].imm), @intCast(vals[1].imm) }
            else
                unreachable;
            const prize: [2]i64 = if (tools.match_pattern("Prize: X={}, Y={}", line3)) |vals|
                .{ @intCast(vals[0].imm + 10000000000000), @intCast(vals[1].imm + 10000000000000) }
            else
                unreachable;

            // std.debug.print("A={any}, B={any}, prize={any}\n", .{ button_A, button_B, prize });

            // n*ax+m*bx=px;
            // n*ay+m*by=py;
            //
            // n*ax*by+m*bxby - n*ay*bx+m*by*bx = px*by-py*bx;
            // n*(ax*by - ay*bx) = px*by-py*bx;
            const a = std.math.divExact(i64, prize[0] * button_B[1] - prize[1] * button_B[0], button_A[0] * button_B[1] - button_A[1] * button_B[0]) catch continue;
            const b = std.math.divExact(i64, prize[0] * button_A[1] - prize[1] * button_A[0], button_B[0] * button_A[1] - button_B[1] * button_A[0]) catch continue;
            //std.debug.print("a={}, b={}\n", .{ a, b });
            if (a < 0 or b < 0) continue;

            ans += @intCast(a * 3 + b * 1);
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
        \\Button A: X+94, Y+34
        \\Button B: X+22, Y+67
        \\Prize: X=8400, Y=5400
        \\
        \\Button A: X+26, Y+66
        \\Button B: X+67, Y+21
        \\Prize: X=12748, Y=12176
        \\
        \\Button A: X+17, Y+86
        \\Button B: X+84, Y+37
        \\Prize: X=7870, Y=6450
        \\
        \\Button A: X+69, Y+23
        \\Button B: X+27, Y+71
        \\Prize: X=18641, Y=10279
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("480", res_a[0]);
    try std.testing.expectEqualStrings("875318608908", res_a[1]);
}
