const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day08.txt", run);

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    _ = gpa;

    const seed, const pw_start, const pw_len = blk: {
        if (tools.match_pattern(
            \\Seed: {}
            \\Password start: {}
            \\Password length: {}
        , input)) |vals| {
            break :blk .{
                vals[0].lit,
                @as(u64, @intCast(vals[1].imm)),
                @as(u64, @intCast(vals[2].imm)),
            };
        }
        @panic("unsupported input");
    };
    const pw_start2: u64 = 100000000000000 + pw_start;

    var expanded: std.ArrayList(u8) = try .initCapacity(arena, (pw_start + pw_len) * 2);
    const ans1 = ans: {
        expanded.appendSliceAssumeCapacity(seed);
        var step: u32 = 0;
        while (expanded.items.len < pw_start + pw_len) : (step += 1) {
            const new = expanded.addManyAsSliceAssumeCapacity(step + 1);
            for (new, 0..) |*it, idx| {
                it.* = expanded.items[step + step - idx];
            }
        }
        //std.debug.print("expanded={s}\n", .{expanded.items});
        break :ans expanded.items[pw_start - 1 ..][0..pw_len];
    };

    const ans2 = ans: {
        //  a b c d e a c b e d c c a e d c
        //  X X X X X|0|2 1|4 3 2|6 5 4 3|8 7 6 5 4|9 8 7 6 5|
        //                        !
        //            0 1 2 3 4 5 6 7 8 9 A B C D E F
        //  X X X X X|0|1 2|2 3 4|3 4 5 6|4 5 6 7 8|5 6 7 8 9 A|
        //            0 1   2     3       4         5
        //   0 , (0+1) , (0+1+2) , (0+1+2+3)
        //                         start = n(n+1)/2, len = n
        //               0 = n² + n + (-2x) -> n = -1 + sqrt(1-4*1*(-2x))/2
        //     =>      n = √(2x+0.25)-0.5

        for (expanded.items, 0..) |val, idx| {
            var x = idx;
            while (x >= seed.len) {
                x -= seed.len;
                const n: u64 = @intFromFloat(@floor(std.math.sqrt(2 * @as(f64, @floatFromInt(x)) + 0.25) - 0.5));
                const bracket_start = @divExact(n * (n + 1), 2);
                // std.debug.print("x {} in [{}...{}] => n [{}...{}]", .{x,
                //     bracket_start, bracket_start+n,
                //     n+n, n});

                if (true) { // reverse bracket
                    x = n + ((bracket_start + n) - x);
                } else {
                    x = n + (x - bracket_start);
                }
                //std.debug.print(" => x {}\n", .{x});
            }
            // std.debug.print("seq[{}]={c}  =>  seed[{}]={c}\n", .{idx, val, x, seed[x]});
            assert(val == seed[x]);
        }

        const ans = try arena.alloc(u8, pw_len);
        for (ans, pw_start2 - 1..) |*ans_char, idx| {
            var x = idx;
            while (x >= seed.len) {
                x -= seed.len;
                const n: u64 = @intFromFloat(@floor(std.math.sqrt(2 * @as(f64, @floatFromInt(x)) + 0.25) - 0.5));
                const bracket_start = @divExact(n * (n + 1), 2);
                x = n + ((bracket_start + n) - x);
            }
            ans_char.* = seed[x];
        }
        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{s}", .{ans1}),
        try std.fmt.allocPrint(arena, "{s}", .{ans2}),
    };
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_a = try run(
        \\Seed: abcde
        \\Password start: 60
        \\Password length: 8
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("dceacbed", res_a[0]);
    try std.testing.expectEqualStrings("edebcaac", res_a[1]);
}
