const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day07.txt", run);

const Vec2 = tools.Vec2;

const Instruction = union(enum) {
    set: struct { dest: usize, loc: Vec2 },
    add: struct { dest: usize, orig: usize, delta: Vec2 },
    mid: struct { dest: usize, end1: usize, end2: usize },
};

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    var names: std.array_hash_map.String(void) = .empty;
    defer names.deinit(gpa);
    try names.ensureTotalCapacity(gpa, 1000);

    var insns: std.ArrayList(Instruction) = .empty;
    defer insns.deinit(gpa);
    try insns.ensureTotalCapacity(gpa, 1000);

    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line_raw| {
            const line = std.mem.trim(u8, line_raw, "\t ");
            if (tools.match_pattern("{} is at {},{}", line)) |vals| {
                const name = (try names.getOrPut(gpa, vals[0].lit)).index;
                try insns.append(gpa, .{ .set = .{
                    .dest = name,
                    .loc = Vec2{ @intCast(vals[1].imm), @intCast(vals[2].imm) },
                } });
            } else if (tools.match_pattern("{} is {},{} from {}", line)) |vals| {
                const name1 = (try names.getOrPut(gpa, vals[0].lit)).index;
                const name2 = (try names.getOrPut(gpa, vals[3].lit)).index;
                try insns.append(gpa, .{ .add = .{
                    .dest = name1,
                    .orig = name2,
                    .delta = Vec2{ @intCast(vals[1].imm), @intCast(vals[2].imm) },
                } });
            } else if (tools.match_pattern("{} is between {} and {}", line)) |vals| {
                const name1 = (try names.getOrPut(gpa, vals[0].lit)).index;
                const name2 = (try names.getOrPut(gpa, vals[1].lit)).index;
                const name3 = (try names.getOrPut(gpa, vals[2].lit)).index;
                try insns.append(gpa, .{ .mid = .{
                    .dest = name1,
                    .end1 = name2,
                    .end2 = name3,
                } });
            } else @panic("unknown instruction");
        }
        // std.debug.print("parsed {} instructions about {} locations.\n", .{ insns.items.len, names.count() });
    }

    const ans1 = ans: {
        const shovel = names.getIndex("SHOVEL").?;
        const locs = try arena.alloc(?Vec2, names.count());
        @memset(locs, null);
        while (locs[shovel] == null) {
            for (insns.items) |insn| {
                const dest = switch (insn) {
                    inline else => |i| i.dest,
                };

                const new =
                    switch (insn) {
                        .set => |i| i.loc,
                        .add => |i| if (locs[i.orig]) |o| o + i.delta else continue,
                        .mid => |i| loc: {
                            if (locs[i.end1] == null or locs[i.end2] == null) continue;
                            break :loc (locs[i.end1].? + locs[i.end2].?) / Vec2{ 2, 2 };
                        },
                    };

                if (locs[dest]) |l| {
                    assert(@reduce(.And, l == new));
                } else {
                    locs[dest] = new;
                }
            }
        }
        break :ans locs[shovel].?;
    };

    const ans2: ?Vec2 = ans: {
        const data = try arena.alloc(i32, names.count() * insns.items.len);
        @memset(data, 0);
        const Equation = struct {
            M: []i32,
            C: Vec2,
            fn lessThan(_: void, lhs: @This(), rhs: @This()) bool {
                var llz: u32 = 0;
                for (lhs.M) |k| {
                    if (k != 0) break;
                    llz += 1;
                }
                var rlz: u32 = 0;
                for (rhs.M) |k| {
                    if (k != 0) break;
                    rlz += 1;
                }
                return llz > rlz;
            }
        };
        const equations = try arena.alloc(Equation, insns.items.len);
        for (insns.items, equations, 0..) |insn, *eq, line| {
            eq.M = data[line * names.count() .. (line + 1) * names.count()];
            switch (insn) {
                .set => |i| {
                    eq.M[i.dest] = 1;
                    eq.C = i.loc;
                },
                .add => |i| {
                    eq.M[i.dest] = 1;
                    eq.M[i.orig] = -1;
                    eq.C = i.delta;
                },
                .mid => |i| {
                    eq.M[i.dest] = 2;
                    eq.M[i.end1] = -1;
                    eq.M[i.end2] = -1;
                    eq.C = Vec2{ 0, 0 };
                },
            }
        }

        //std.debug.print("BEFORE:\n", .{});
        //for (equations) |eq| {
        //    std.debug.print("{any} = {}\n", .{ eq.M, eq.C });
        //}

        var changed = true;
        while (changed) {
            std.mem.sort(Equation, equations, {}, Equation.lessThan);
            changed = false;
            for (equations, 0..) |*eq, i| {
                const idx = for (eq.M, 0..) |k, j| {
                    if (k != 0) break j;
                } else continue; // que des zero, dégénré

                // enlève la variable de _toutes_ les autres lignes
                for (equations, 0..) |*other, j| {
                    if (j == i) continue;
                    if (other.M[idx] == 0) continue;
                    const pgcd = tools.pgcd(other.M[idx], eq.M[idx]);
                    const a = @divExact(eq.M[idx], pgcd);
                    const b = @divExact(other.M[idx], pgcd);
                    for (eq.M, other.M) |k_eq, *k_other| k_other.* = k_other.* * a - k_eq * b;
                    other.C = other.C * @as(Vec2, @splat(a)) - eq.C * @as(Vec2, @splat(b));
                    changed = true;
                }
            }
        }

        //std.debug.print("AFTER:\n", .{});
        //for (equations) |eq| {
        //    std.debug.print("{any} = {}\n", .{ eq.M, eq.C });
        //}

        const locs = try arena.alloc(?Vec2, names.count());
        @memset(locs, null);
        next_eq: for (equations) |eq| {
            const idx = for (eq.M, 0..) |k, i| {
                if (k != 0) break i;
            } else {
                assert(@reduce(.And, eq.C == Vec2{ 0, 0 })); // malformé?
                continue :next_eq;
            };

            //std.debug.print("{}: {any} = {}\n", .{ idx, eq.M, eq.C });
            for (eq.M[0..idx]) |k| assert(k == 0);
            assert(eq.M[idx] != 0);
            var l = eq.C;
            for (eq.M[idx + 1 ..], idx + 1..) |k, i| {
                if (k == 0) continue;
                l -= @as(Vec2, @splat(k)) * (locs[i] orelse continue :next_eq);
            }
            locs[idx] = @divTrunc(l, @as(Vec2, @splat(eq.M[idx])));
            if (@reduce(.And, locs[idx].? * @as(Vec2, @splat(eq.M[idx])) == l))
                continue :next_eq;
        }

        //std.debug.print("{any}\n", .{locs});
        //std.debug.print("SHOVEL = {any}\n", .{locs[names.getIndex("SHOVEL") orelse unreachable]});
        const X = names.getIndex("X") orelse break :ans null;
        break :ans locs[X];
    };

    if (ans2) |a2| {
        return [_][]const u8{
            try std.fmt.allocPrint(arena, "{d},{d}", .{ ans1[0], ans1[1] }),
            try std.fmt.allocPrint(arena, "{d},{d}", .{ a2[0], a2[1] }),
        };
    } else {
        return [_][]const u8{
            try std.fmt.allocPrint(arena, "{d},{d}", .{ ans1[0], ans1[1] }),
            try std.fmt.allocPrint(arena, "null", .{}),
        };
    }
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_a = try run(
        \\A is at 10606,13707
        \\B is +17,-161 from A
        \\C is -91,+60 from D
        \\E is at 10379,13888
        \\G is +0,-0 from H
        \\SHOVEL is between F and C
        \\F is at 9960,13817
        \\D is between E and B 
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("10185,13797", res_a[0]);
    try std.testing.expectEqualStrings("null", res_a[1]);
}
