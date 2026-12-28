const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

fn nextRand(num: u32) u32 {
    const step0: u64 = num;
    const step1 = (step0 ^ (step0 * 64)) % 16777216;
    const step2 = (step1 ^ (step1 / 32)) % 16777216;
    const step3 = (step2 ^ (step2 * 2048)) % 16777216;
    return @intCast(step3);
}

pub const main = tools.defaultMain("2024/day22.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var sequences = std.array_list.Managed([2001]i8).init(allocator);
    defer sequences.deinit();
    try sequences.ensureTotalCapacity(2200);

    const ans1: u64 = ans: {
        var sum: u64 = 0;
        var input_it = std.mem.tokenizeAny(u8, input, " \r\n");
        while (input_it.next()) |line| {
            const num = std.fmt.parseInt(u32, line, 10) catch continue;
            const seq = try sequences.addOne();
            var v = num;
            seq[0] = @intCast(v % 10);
            for (1..2001) |i| {
                v = nextRand(v);
                seq[i] = @intCast(v % 10);
            }
            //std.debug.print("{} -> {}\n", .{ num, v });
            sum += v;
        }
        break :ans sum;
    };

    const ans2: u32 = ans: {
        var seqsums = try allocator.alloc(u16, 1 << 20);
        defer allocator.free(seqsums);
        @memset(seqsums, 0);

        var hashone: std.array_hash_map.Auto(u20, u8) = .empty;
        defer hashone.deinit(allocator);
        try hashone.ensureTotalCapacity(allocator, 2001);

        var max: u32 = 0;
        for (sequences.items) |*sequence| {
            hashone.clearRetainingCapacity();
            const seq: []i8 = sequence;
            var i: u32 = 2000;
            while (i >= 4) : (i -= 1) {
                const key: bitpack struct(u20) {
                    s0: i5,
                    s1: i5,
                    s2: i5,
                    s3: i5,
                } = .{
                    .s0 = @intCast(seq[i - 3] - seq[i - 4]),
                    .s1 = @intCast(seq[i - 2] - seq[i - 3]),
                    .s2 = @intCast(seq[i - 1] - seq[i - 2]),
                    .s3 = @intCast(seq[i] - seq[i - 1]),
                };
                try hashone.put(allocator, @bitCast(key), @intCast(seq[i]));
            }

            var it = hashone.iterator();
            while (it.next()) |kv| {
                seqsums[kv.key_ptr.*] += kv.value_ptr.*;
                max = @max(max, seqsums[kv.key_ptr.*]);
            }
        }
        break :ans max;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\1
        \\2
        \\3
        \\2024
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("37990510", res_a[0]);
    try std.testing.expectEqualStrings("23", res_a[1]);

    const res_b = try run(
        \\1
        \\10
        \\100
        \\2024
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("37327623", res_b[0]);
    try std.testing.expectEqualStrings("24", res_b[1]);
}
