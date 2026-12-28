const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    // L'exemple AoC utilise un preambule de 5, le vrai input de 25.
    const preamble: u32 = if (input.len < 500) 5 else 25;

    const ans1 = ans: {
        var list: [25]u32 = @splat(0);
        var cursor: u32 = 0;
        var count: u32 = 0;
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            const val = try std.fmt.parseInt(u32, line, 10);
            if (count < preamble) {
                list[count] = val;
                count += 1;
            } else {
                const valid = valid: for (list[0..preamble], 0..) |v1, i| {
                    for (list[0..preamble], 0..) |v2, j| {
                        if (val == v1 + v2 and i != j) break :valid true;
                    }
                } else false;

                if (!valid) break :ans val;

                list[cursor] = val;
                cursor = (cursor + 1) % preamble;
            }
        }
        unreachable;
    };

    const ans2 = ans: {
        // On stocke les valeurs pour pouvoir calculer le vrai min/max de la range.
        var values: [1001]u32 = @splat(0);
        var cumul: [1001]u32 = @splat(0);
        var count: u32 = 1;
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            const val = try std.fmt.parseInt(u32, line, 10);
            values[count] = val;
            cumul[count] = val + cumul[count - 1];
            count += 1;

            const c2 = cumul[count - 1];
            for (cumul[0 .. count - 1], 0..) |c1, i| {
                if (c2 - c1 == ans1) {
                    var min: u32 = values[i + 1];
                    var max: u32 = values[i + 1];
                    for (values[i + 1 .. count]) |v| {
                        min = @min(min, v);
                        max = @max(max, v);
                    }
                    break :ans min + max;
                }
            }
        }
        unreachable;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    // Exemple AoC officiel (preamble de 5, détecté via input.len < 500)
    const res = try run(
        \\35
        \\20
        \\15
        \\25
        \\47
        \\40
        \\62
        \\55
        \\65
        \\95
        \\102
        \\117
        \\150
        \\182
        \\127
        \\219
        \\299
        \\277
        \\309
        \\576
    , std.testing.allocator);
    defer std.testing.allocator.free(res[0]);
    defer std.testing.allocator.free(res[1]);
    try std.testing.expectEqualStrings("127", res[0]);
    try std.testing.expectEqualStrings("62", res[1]);
}

pub const main = tools.defaultMain("2020/input_day09.txt", run);
