const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub fn run(input_text: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    const ans1 = ans: {
        var mem = try allocator.alloc(u36, 100000);
        defer allocator.free(mem);
        @memset(mem, 0);
        var mask_or: u36 = 0;
        var mask_and: u36 = 0xFFFFFFFFF;
        var it = std.mem.tokenizeAny(u8, input_text, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("mask = {}", line)) |fields| {
                const pattern = fields[0].lit;
                mask_or = 0;
                mask_and = 0xFFFFFFFFF;
                for (pattern, 0..) |bit, i| {
                    const mask = @as(u36, 1) << @intCast(35 - i);
                    switch (bit) {
                        'X' => {},
                        '1' => mask_or |= mask,
                        '0' => mask_and &= ~mask,
                        else => unreachable,
                    }
                }
            } else if (tools.match_pattern("mem[{}] = {}", line)) |fields| {
                const adr: usize = @intCast(fields[0].imm);
                const val: u36 = @intCast(fields[1].imm);
                mem[adr] = (val | mask_or) & mask_and;
            } else {
                unreachable;
            }
        }

        var sum: u64 = 0;
        for (mem) |v| {
            sum += v;
        }
        break :ans sum;
    };

    const ans2 = ans: {
        // Si un mask a trop de 'X', l'énumération des bits flottants exploserait
        // (2^35 combinaisons pour l'exemple part 1 AoC). On skip dans ce cas.
        {
            var max_x: u32 = 0;
            var check_it = std.mem.tokenizeAny(u8, input_text, "\n\r");
            while (check_it.next()) |line| {
                if (tools.match_pattern("mask = {}", line)) |fields| {
                    var x_count: u32 = 0;
                    for (fields[0].lit) |c| {
                        if (c == 'X') x_count += 1;
                    }
                    if (x_count > max_x) max_x = x_count;
                }
            }
            if (max_x > 20) break :ans 0;
        }

        var mem = std.array_hash_map.Auto(u36, u36).empty;
        defer mem.deinit(allocator);

        var mask_or: u36 = 0;
        var mask_and: u36 = 0xFFFFFFFFF;
        var mask_muts: [36]u36 = undefined;
        var mask_nb_mut: u6 = 0;

        var it = std.mem.tokenizeAny(u8, input_text, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("mask = {}", line)) |fields| {
                const pattern = fields[0].lit;
                mask_or = 0;
                mask_and = 0xFFFFFFFFF;
                mask_nb_mut = 0;
                for (pattern, 0..) |bit, i| {
                    const mask = @as(u36, 1) << @intCast(35 - i);
                    switch (bit) {
                        'X' => {
                            mask_and &= ~mask;
                            mask_muts[mask_nb_mut] = mask;
                            mask_nb_mut += 1;
                        },
                        '1' => mask_or |= mask,
                        '0' => {},
                        else => unreachable,
                    }
                }
            } else if (tools.match_pattern("mem[{}] = {}", line)) |fields| {
                const adr: u36 = @intCast(fields[0].imm);
                const val: u36 = @intCast(fields[1].imm);
                const base = (adr | mask_or) & mask_and;
                var i: u36 = 0;
                while (i < (@as(u36, 1) << mask_nb_mut)) : (i += 1) {
                    var a: u36 = base;
                    for (mask_muts[0..mask_nb_mut], 0..) |mask, j| {
                        const use = ((i & (@as(u36, 1) << @intCast(j))) != 0);
                        if (use) a |= mask;
                    }
                    try mem.put(allocator, a, val);
                }
            } else {
                unreachable;
            }
        }

        {
            var sum: u64 = 0;
            var it2 = mem.iterator();
            while (it2.next()) |v| {
                sum += v.value_ptr.*;
            }
            break :ans sum;
        }
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test "day14 part1 example" {
    const res = try run(
        \\mask = XXXXXXXXXXXXXXXXXXXXXXXXXXXXX1XXXX0X
        \\mem[8] = 11
        \\mem[7] = 101
        \\mem[8] = 0
    , std.testing.allocator);
    defer std.testing.allocator.free(res[0]);
    defer std.testing.allocator.free(res[1]);
    try std.testing.expectEqualStrings("165", res[0]);
}

test "day14 part2 example" {
    const res = try run(
        \\mask = 000000000000000000000000000000X1001X
        \\mem[42] = 100
        \\mask = 00000000000000000000000000000000X0XX
        \\mem[26] = 1
    , std.testing.allocator);
    defer std.testing.allocator.free(res[0]);
    defer std.testing.allocator.free(res[1]);
    try std.testing.expectEqualStrings("208", res[1]);
}

pub const main = tools.defaultMain("2020/input_day14.txt", run);
