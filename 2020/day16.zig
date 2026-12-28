const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const Vec2 = tools.Vec2;

pub fn run(input_text: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();

    const Range = struct { min: u32, max: u32 };
    const FieldRange = struct { name: []const u8, r1: Range, r2: Range };
    const Ticket = []const u32;
    const param: struct {
        fields: []const FieldRange,
        my_ticket: Ticket,
        all_tickets: []Ticket,
    } = blk: {
        var field_descs = std.array_list.Managed(FieldRange).init(arena.allocator());
        var tickets = std.array_list.Managed(Ticket).init(arena.allocator());

        var it = std.mem.tokenizeAny(u8, input_text, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("{}: {}-{} or {}-{}", line)) |fields| { //zone: 47-249 or 265-972
                const name = fields[0].lit;
                const m0: u32 = @intCast(fields[1].imm);
                const m1: u32 = @intCast(fields[2].imm);
                const m2: u32 = @intCast(fields[3].imm);
                const m3: u32 = @intCast(fields[4].imm);
                try field_descs.append(FieldRange{
                    .name = name,
                    .r1 = Range{ .min = m0, .max = m1 },
                    .r2 = Range{ .min = m2, .max = m3 },
                });
            } else if (tools.match_pattern("your ticket:", line)) |_| {
                continue;
            } else if (tools.match_pattern("nearby tickets:", line)) |_| {
                continue;
            } else { // 73,167,113,61,89,59,191,103,67,83,163,109,101,71,97,151,107,79,157,53
                const numbers = try arena.allocator().alloc(u32, 32);
                var nb: u32 = 0;
                var it2 = std.mem.tokenizeAny(u8, line, ",");
                while (it2.next()) |num| {
                    numbers[nb] = std.fmt.parseInt(u32, num, 10) catch unreachable;
                    nb += 1;
                }
                try tickets.append(numbers[0..nb]);
            }
        }

        // std.debug.print("{}\n", .{input});
        break :blk .{
            .fields = field_descs.items,
            .my_ticket = tickets.items[0],
            .all_tickets = tickets.items,
        };
    };

    const ans1 = ans: {
        var valid: [1000]bool = @splat(false);
        for (param.fields) |f| {
            var i: u32 = f.r1.min;
            while (i <= f.r1.max) : (i += 1) {
                valid[i] = true;
            }
            var j: u32 = f.r2.min;
            while (j <= f.r2.max) : (j += 1) {
                valid[j] = true;
            }
        }

        var sum: u32 = 0;
        for (param.all_tickets) |t| {
            for (t) |it| {
                if (!valid[it]) sum += it;
            }
        }
        break :ans sum;
    };

    const ans2 = ans: {
        var valid: [1000]bool = @splat(false);
        for (param.fields) |f| {
            var i: u32 = f.r1.min;
            while (i <= f.r1.max) : (i += 1) {
                valid[i] = true;
            }
            var j: u32 = f.r2.min;
            while (j <= f.r2.max) : (j += 1) {
                valid[j] = true;
            }
        }

        var possible_fields: [1000]bool = @splat(true);
        const nb_fields = param.fields.len;
        for (param.all_tickets) |t| {
            const is_valid_ticket = for (t) |it| {
                if (!valid[it]) break false;
            } else true;
            if (!is_valid_ticket) continue;

            assert(t.len == nb_fields);
            for (t, 0..) |val, j| {
                for (param.fields, 0..) |f, i| {
                    if ((val >= f.r1.min and val <= f.r1.max) or (val >= f.r2.min and val <= f.r2.max)) {
                        // vlaue valid for field
                    } else {
                        possible_fields[j * nb_fields + i] = false;
                    }
                }
            }
        }

        var nb_fields_determined: u32 = 0;
        var field_indexes: [100]usize = undefined;
        while (nb_fields_determined < nb_fields) {
            for (param.fields, 0..) |_, i| {
                //std.debug.print("field n°{}: ", .{i});
                var index: ?usize = null;
                var unique = true;
                for (possible_fields[i * nb_fields .. (i + 1) * nb_fields], 0..) |b, j| {
                    if (b) {
                        if (index != null) unique = false;
                        //     std.debug.print("X", .{});
                        index = j;
                    } else {
                        //   std.debug.print("_", .{});
                    }
                }
                if (index == null) { // fait précédement
                    // std.debug.print("\n", .{});
                } else if (unique) {
                    const idx = index.?;
                    field_indexes[i] = idx;
                    nb_fields_determined += 1;
                    // std.debug.print(" -> {}\n", .{param.fields[idx].name});

                    var j: usize = 0;
                    while (j < nb_fields) : (j += 1) {
                        possible_fields[j * nb_fields + idx] = false;
                    }
                } else {
                    // std.debug.print(" -> ???\n", .{});
                }
            }
        }

        var sum: u64 = 1;
        for (param.my_ticket, 0..) |v, i| {
            const name = param.fields[field_indexes[i]].name;
            //std.debug.print("{}: {}\n", .{ name, v });
            if (std.mem.startsWith(u8, name, "departure")) {
                sum *= v;
            }
        }
        break :ans sum;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test "day16 part1 AoC example" {
    const res = try run(
        \\class: 1-3 or 5-7
        \\row: 6-11 or 33-44
        \\seat: 13-40 or 45-50
        \\
        \\your ticket:
        \\7,1,14
        \\
        \\nearby tickets:
        \\7,3,47
        \\40,4,50
        \\55,2,20
        \\38,6,12
    , std.testing.allocator);
    defer std.testing.allocator.free(res[0]);
    defer std.testing.allocator.free(res[1]);
    try std.testing.expectEqualStrings("71", res[0]);
}

test "day16 part2 AoC example" {
    // Exemple AoC officiel part 2. Aucun champ ne commence par "departure",
    // donc le produit est 1 (produit vide). Part 1 = 0 (toutes valeurs valides).
    const res = try run(
        \\class: 0-1 or 4-19
        \\row: 0-5 or 8-19
        \\seat: 0-13 or 16-19
        \\
        \\your ticket:
        \\11,12,13
        \\
        \\nearby tickets:
        \\3,9,18
        \\15,1,5
        \\5,14,9
    , std.testing.allocator);
    defer std.testing.allocator.free(res[0]);
    defer std.testing.allocator.free(res[1]);
    try std.testing.expectEqualStrings("0", res[0]);
    try std.testing.expectEqualStrings("1", res[1]);
}

test "day16 part2 departure fields" {
    // Cas custom avec champs "departure" pour tester la part 2.
    // Les ranges sont disjointes donc le mapping champ→position est univoque.
    // my_ticket = 1,10,20. departure time=1 (pos 0), departure location=10 (pos 1).
    // Produit = 1 * 10 = 10.
    const res = try run(
        \\departure time: 1-3 or 5-7
        \\departure location: 10-12 or 14-16
        \\arrival station: 20-22 or 24-26
        \\
        \\your ticket:
        \\1,10,20
        \\
        \\nearby tickets:
        \\2,11,21
        \\3,12,22
    , std.testing.allocator);
    defer std.testing.allocator.free(res[0]);
    defer std.testing.allocator.free(res[1]);
    try std.testing.expectEqualStrings("0", res[0]);
    try std.testing.expectEqualStrings("10", res[1]);
}

pub const main = tools.defaultMain("2020/input_day16.txt", run);
