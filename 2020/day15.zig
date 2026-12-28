const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

fn PackedBoolsArray(comptime size: usize) type {
    return struct {
        words: [(size + 63) / 64]u64,
        fn setAll(self: *@This(), val: bool) void {
            @memset(std.mem.asBytes(&self.words), if (val) @as(u8, 0xFF) else @as(u8, 0x00));
        }
        fn get(self: *@This(), index: usize) bool {
            const word = self.words[index / 64];
            const bit: u6 = @intCast(index % 64);
            return word & (@as(u64, 1) << bit) != 0;
        }
        fn set(self: *@This(), index: usize, val: bool) void {
            const word = &self.words[index / 64];
            const bit: u6 = @intCast(index % 64);
            if (val) {
                word.* |= (@as(u64, 1) << bit);
            } else {
                word.* &= ~(@as(u64, 1) << bit);
            }
        }
    };
}

pub fn run(input_text: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var start_numbers: [16]u32 = undefined;
    var nb_starts: usize = 0;

    var it = std.mem.tokenizeAny(u8, input_text, ",\n\r");
    while (it.next()) |field| {
        start_numbers[nb_starts] = try std.fmt.parseInt(u32, field, 10);
        nb_starts += 1;
    }

    const starts = start_numbers[0..nb_starts];

    const ans1 = ans: {
        var last_turn_of: [5000]?u16 = @splat(null);
        var last_spoken: u16 = undefined;
        var turn: u16 = undefined;
        for (starts, 0..) |n, i| {
            turn = @intCast(i + 1);
            if (i > 0) {
                last_turn_of[last_spoken] = turn - 1;
            }
            last_spoken = @intCast(n);
        }

        while (turn < 2020) : (turn += 1) {
            //std.debug.print("lastpoken({}): {}\n", .{ last_spoken, last_turn_of[last_spoken] });
            const next =
                if (last_turn_of[last_spoken]) |prev_turn|
                    turn - prev_turn
                else
                    0;
            last_turn_of[last_spoken] = turn;
            last_spoken = next;
            //std.debug.print("turn {}: {}\n", .{ turn + 1, last_spoken });
        }
        break :ans last_spoken;
    };

    const ans2 = ans: {
        // ça marche tranquille en bourrinant. pour voir, tenté avec une std.array_hash_map.Auto(u32, u32), mais c'est plus lent (beaucoup en debug) et pas vraiement moins gros.
        //  (remplissage de last_turn_of = 3611683/30000000)
        const last_turn_of = try allocator.alloc(u32, 30000000); // 0 unseen, else turn
        defer allocator.free(last_turn_of);
        @memset(last_turn_of, 0);
        const valid_vals = try allocator.create(PackedBoolsArray(30000000));
        defer allocator.destroy(valid_vals);
        valid_vals.setAll(false);

        var last_spoken: u32 = undefined;
        var turn: u32 = undefined;
        for (starts, 0..) |n, i| {
            turn = @intCast(i + 1);
            if (i > 0) {
                last_turn_of[last_spoken] = (turn - 1);
                valid_vals.set(last_spoken, true);
            }
            last_spoken = n;
        }

        while (turn < 30000000) : (turn += 1) {
            //std.debug.print("lastpoken({}): {}\n", .{ last_spoken, last_turn_of[last_spoken] });
            if (last_spoken < 4096) { // bootstaper ça pour eviter le test ci-dessous dans la boucle?
                const next = turn - last_turn_of[last_spoken];
                last_turn_of[last_spoken] = turn;
                last_spoken = if (next != turn) next else 0;
            } else if (valid_vals.get(last_spoken)) {
                const next = turn - last_turn_of[last_spoken];
                last_turn_of[last_spoken] = turn;
                last_spoken = next;
            } else {
                const next = 0;
                valid_vals.set(last_spoken, true);
                last_turn_of[last_spoken] = turn;
                last_spoken = next;
            }
            //std.debug.print("turn {}: {}\n", .{ turn + 1, last_spoken });
        }
        break :ans last_spoken;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test "day15 AoC examples part1" {
    // Exemples AoC officiels pour la part 1 (2020ème nombre).
    // Part 2 (30000000ème) est beaucoup trop lent pour des tests unitaires.
    const cases = [_]struct { input: []const u8, expected: []const u8 }{
        .{ .input = "0,3,6", .expected = "436" },
        .{ .input = "1,3,2", .expected = "1" },
        .{ .input = "2,1,3", .expected = "10" },
        .{ .input = "1,2,3", .expected = "27" },
        .{ .input = "2,3,1", .expected = "78" },
        .{ .input = "3,2,1", .expected = "438" },
        .{ .input = "3,1,2", .expected = "1836" },
    };

    for (cases) |case| {
        const res = try run(case.input, std.testing.allocator);
        defer std.testing.allocator.free(res[0]);
        defer std.testing.allocator.free(res[1]);
        try std.testing.expectEqualStrings(case.expected, res[0]);
    }
}

pub const main = tools.defaultMain("2020/input_day15.txt", run);
