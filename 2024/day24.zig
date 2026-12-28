const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");

const Operation = enum(u8) { XOR, AND, OR };
const Gate = struct {
    in1: u16,
    in2: u16,
    out: u16,
    op: Operation,
};

fn swapwires(gates_orig: []const Gate, swaps: []const u16, gates_switched: []Gate) void {
    var remap: [512]u16 = undefined;
    for (&remap, 0..) |*r, i| r.* = @intCast(i);
    var idx: u32 = 0;
    while (idx < swaps.len) : (idx += 2) {
        remap[swaps[idx + 0]] = swaps[idx + 1];
        remap[swaps[idx + 1]] = swaps[idx + 0];
    }

    for (gates_orig, gates_switched) |from, *to| {
        to.* = .{
            .in1 = from.in1,
            .in2 = from.in2,
            .out = remap[from.out],
            .op = from.op,
        };
    }
}

const Context = struct {
    xwires: []const u16,
    ywires: []const u16,
    zwires: []const u16,
    swappable_wires: []const u16,
    names: [][]const u8,
};

fn readwires(wires: []const u16, levels: []const ?u1) ?u64 {
    var out: u64 = 0;
    var val: u64 = 1;
    for (wires) |w| {
        if (levels[w]) |l| {
            out |= l * val;
        } else return null;
        val <<= 1;
    }
    return out;
}

fn compute(ctx: *const Context, gates: []const Gate, x: u64, y: u64) ?u64 {
    var wires_levels: [350]?u1 = @splat(null);

    {
        var val = x;
        for (ctx.xwires) |w| {
            wires_levels[w] = @intCast(val & 1);
            val >>= 1;
        }
        assert(val == 0);
    }
    {
        var val = y;
        for (ctx.ywires) |w| {
            wires_levels[w] = @intCast(val & 1);
            val >>= 1;
        }
        assert(val == 0);
    }

    for (0..1500) |_| {
        if (readwires(ctx.zwires, &wires_levels)) |z| return z;

        for (gates) |gate| {
            const in1 = wires_levels[gate.in1] orelse continue;
            const in2 = wires_levels[gate.in2] orelse continue;
            const out = switch (gate.op) {
                .OR => in1 | in2,
                .AND => in1 & in2,
                .XOR => in1 ^ in2,
            };
            wires_levels[gate.out] = out;
        }
    }
    return null;
}

fn extractUpstreamWires(gates: []const Gate, pin: u16, buf: []u16) []const u16 {
    var idx: usize = 0;
    buf[idx] = pin;
    idx += 1;
    while (true) {
        const idx_before = idx;
        for (gates) |g| {
            if (std.mem.indexOfScalar(u16, buf[0..idx], g.out) != null) {
                if (std.mem.indexOfScalar(u16, buf[0..idx], g.in1) == null) {
                    buf[idx] = g.in1;
                    idx += 1;
                }
                if (std.mem.indexOfScalar(u16, buf[0..idx], g.in2) == null) {
                    buf[idx] = g.in2;
                    idx += 1;
                }
            }
        }
        if (idx == idx_before) {
            break;
        }
    }
    return buf[0..idx];
}

fn getWireNames(ctx: *const Context, list: []const u16, buf: []u8) []const u8 {
    var idx: usize = 0;
    for (list) |w| {
        const name = ctx.names[w];
        @memcpy(buf[idx .. idx + name.len], name);
        idx += name.len;
        buf[idx] = ',';
        idx += 1;
    }
    return buf[0..idx];
}

pub const main = tools.defaultMain("2024/day24.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    var prng = std.Random.DefaultPrng.init(1234);
    const random = prng.random();

    var wires: std.array_hash_map.String(?u1) = .empty;
    defer wires.deinit(allocator);
    try wires.ensureTotalCapacity(allocator, 1000);

    var gates = std.array_list.Managed(Gate).init(allocator);
    defer gates.deinit();
    try gates.ensureTotalCapacity(1000);

    var input_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (input_it.next()) |line| {
        if (tools.match_pattern("{}: {}", line)) |vals| {
            const name = vals[0].lit;
            const level: u1 = @intCast(vals[1].imm);
            try wires.put(allocator, name, level);
        } else if (tools.match_pattern("{} {} {} -> {}", line)) |vals| {
            const name1 = vals[0].lit;
            const op_name = vals[1].lit;
            const name2 = vals[2].lit;
            const name_out = vals[3].lit;

            const wire1 = (try wires.getOrPutValue(allocator, name1, null)).index;
            const wire2 = (try wires.getOrPutValue(allocator, name2, null)).index;
            const wire_out = (try wires.getOrPutValue(allocator, name_out, null)).index;
            const op: Operation = std.meta.stringToEnum(Operation, op_name).?;

            try gates.append(.{ .op = op, .in1 = @intCast(wire1), .in2 = @intCast(wire2), .out = @intCast(wire_out) });
        } else {
            print("'{s}'\n", .{line});
            @panic("unsupported input");
        }
    }

    const ctx: Context = value: {
        var zwires = std.array_list.Managed(u16).init(arena);
        defer zwires.deinit();
        var ywires = std.array_list.Managed(u16).init(arena);
        defer ywires.deinit();
        var xwires = std.array_list.Managed(u16).init(arena);
        defer xwires.deinit();

        for (0..50) |i| {
            var buf: [32]u8 = undefined;
            inline for ("xyz", .{ &xwires, &ywires, &zwires }) |letter, wire_list| {
                const name = std.fmt.bufPrint(&buf, "{c}{d:0>2}", .{ letter, i }) catch unreachable;
                //std.debug.print("name= {s}\n", .{name});
                if (wires.getIndex(name)) |wire| try wire_list.append(@intCast(wire));
            }
        }

        var swappable_wires = std.array_list.Managed(u16).init(arena);
        defer swappable_wires.deinit();
        for (wires.keys(), 0..) |name, wire| {
            if (name[0] == 'x' or name[0] == 'y') continue;
            // if (name[0] == 'z') continue; // fzut swapper que avec d'autres z ça (si besoin.)
            try swappable_wires.append(@intCast(wire));
        }

        //print("x: {}, y: {}, z: {}, other: {}, total: {}\n", .{
        //    xwires.items.len,
        //    ywires.items.len,
        //    zwires.items.len,
        //    swappable_wires.items.len,
        //    wires.count(),
        //});

        break :value Context{
            .names = wires.keys(),
            .xwires = try xwires.toOwnedSlice(),
            .ywires = try ywires.toOwnedSlice(),
            .zwires = try zwires.toOwnedSlice(),
            .swappable_wires = try swappable_wires.toOwnedSlice(),
        };
    };

    const ans1: u64 = ans: {
        const x = readwires(ctx.xwires, wires.values()).?;
        const y = readwires(ctx.ywires, wires.values()).?;
        break :ans compute(&ctx, gates.items, x, y).?;
    };

    if (false) {
        // If the output of a gate is z, then the operation has to be XOR unless it is the last bit.
        for (gates.items) |g| {
            if (ctx.names[g.out][0] != 'z') continue;
            if (g.op == .XOR) continue;
            print("should be XOR: {s}\n", .{ctx.names[g.out]});
        }

        // If the output of a gate is not z and the inputs are not x, y then it has to be AND / OR gate, but not XOR gate.
        for (gates.items) |g| {
            if (ctx.names[g.out][0] == 'z') continue;
            if ((ctx.names[g.in1][0] == 'x' or ctx.names[g.in1][0] == 'y') and (ctx.names[g.in2][0] == 'x' or ctx.names[g.in2][0] == 'y')) continue;
            if (g.op != .XOR) continue;
            print("should not be XOR: {s}\n", .{ctx.names[g.out]});
        }

        // If you have a XOR gate with inputs x, y, there must be another XOR gate with the output of this gate as an input. Search through all gates for an XOR-gate with this gate as an input; if it does not exist, your (original) XOR gate is faulty.
        for (gates.items) |g| {
            if (g.op != .XOR) continue;
            if (!(ctx.names[g.in1][0] == 'x' or ctx.names[g.in1][0] == 'y') or !(ctx.names[g.in2][0] == 'x' or ctx.names[g.in2][0] == 'y')) continue;
            if (g.in1 == ctx.xwires[0] or g.in1 == ctx.ywires[0] or g.in2 == ctx.xwires[0] or g.in2 == ctx.ywires[0]) continue;
            const found = for (gates.items) |g1| {
                if (g1.op != .XOR) continue;
                if (g1.in1 == g.out or g1.in2 == g.out) break true;
            } else false;
            if (!found) print("should be connected to XOR: {s}\n", .{ctx.names[g.out]});
        }

        // Similarly, if you have an AND gate, there must be an OR gate with this gate as an input. If that gate doesn’t exist, the original AND gate is faulty.
        for (gates.items) |g| {
            if (g.op != .AND) continue;
            if (!(ctx.names[g.in1][0] == 'x' or ctx.names[g.in1][0] == 'y') or !(ctx.names[g.in2][0] == 'x' or ctx.names[g.in2][0] == 'y')) continue;
            if (g.in1 == ctx.xwires[0] or g.in1 == ctx.ywires[0] or g.in2 == ctx.xwires[0] or g.in2 == ctx.ywires[0]) continue;
            const found = for (gates.items) |g1| {
                if (g1.op != .OR) continue;
                if (g1.in1 == g.out or g1.in2 == g.out) break true;
            } else false;
            if (!found) std.debug.print("should be connected to OR: {s}\n", .{ctx.names[g.out]});
        }
    }

    var ans2buftxt: [4096]u8 = undefined;
    const ans2 = ans: {
        if (ctx.xwires.len < 20) break :ans ""; // no test input

        const switchedgates = try allocator.alloc(Gate, gates.items.len);
        defer allocator.free(switchedgates);

        //        wpq,grf,fvw,z18,mdb,z22,nwq,z36, "fvw,grf,mdb,nwq,wpq,z18,z22,z36"
        // error: wpq,grf,fvw,cjb,mdb,z22,nwq,z36  "cjb,fvw,grf,mdb,nwq,wpq,z22,z36"
        swapwires(gates.items, &.{
            //   @intCast(wires.getIndex("wpq").?),
            //   @intCast(wires.getIndex("grf").?),
            //   @intCast(wires.getIndex("fvw").?),
            //   @intCast(wires.getIndex("z18").?),
            //   @intCast(wires.getIndex("mdb").?),
            //   @intCast(wires.getIndex("z22").?),
            //   @intCast(wires.getIndex("nwq").?),
            //   @intCast(wires.getIndex("z36").?),
        }, switchedgates);

        var maybe_bad_wires = std.array_list.Managed(u16).init(allocator);
        defer maybe_bad_wires.deinit();

        try maybe_bad_wires.append(@intCast(wires.getIndex("fvw").?));
        try maybe_bad_wires.append(@intCast(wires.getIndex("grf").?));
        try maybe_bad_wires.append(@intCast(wires.getIndex("nwq").?));
        try maybe_bad_wires.append(@intCast(wires.getIndex("mdb").?));
        try maybe_bad_wires.append(@intCast(wires.getIndex("wpq").?));
        try maybe_bad_wires.append(@intCast(wires.getIndex("z18").?));
        try maybe_bad_wires.append(@intCast(wires.getIndex("z22").?));
        try maybe_bad_wires.append(@intCast(wires.getIndex("z36").?));

        // cherche les sorties qui ne donnent pas la bonne valeur
        var badmask: u64 = 0;
        for (0..ctx.xwires.len) |ibit| {
            const bit: u64 = @as(u64, 1) << @intCast(ibit);
            const bad = inline for (.{ .{ bit, 0 }, .{ 0, bit }, .{ bit / 2, bit / 2 } }) |in| {
                const x, const y = in;
                const r1 = compute(&ctx, switchedgates, x, y).?;
                if (r1 != x + y) break true;
            } else false;
            if (bad) badmask |= bit;
        }

        std.debug.print("badmask = {b}\n", .{badmask});
        var buftxt: [4096]u8 = undefined;

        var wireset: [512]bool = @splat(false);
        var buf: [512]u16 = undefined;
        for (0..ctx.zwires.len) |i| {
            const wire = ctx.zwires.len - 1 - i;
            if (badmask & (@as(u64, 1) << @intCast(wire)) == 0) continue;
            const badlist = extractUpstreamWires(switchedgates, ctx.zwires[wire], &buf);
            for (badlist) |w| wireset[w] = true;
            if (wire > 0) {
                const goodlist = extractUpstreamWires(switchedgates, ctx.zwires[wire - 1], &buf);
                for (goodlist) |w| wireset[w] = false;
            }
        }
        for (ctx.swappable_wires) |w| {
            if (!wireset[w]) continue;
            // try maybe_bad_wires.append(w);
        }
        std.debug.print("maybe bad:  {s}\n", .{getWireNames(&ctx, maybe_bad_wires.items, &buftxt)});

        const State = struct {
            swap_pairs: [8]u16 = undefined,
            len: u8,
        };
        const BFS = tools.BestFirstSearch(State, void);

        var bfs = BFS.init(allocator);
        defer bfs.deinit();
        try bfs.insert(.{
            .rating = 0,
            .cost = 80,
            .state = .{
                .len = 0,
                .swap_pairs = .{
                    undefined, //@intCast(wires.getIndex("wpq").?),
                    undefined, //@intCast(wires.getIndex("grf").?),
                    undefined,
                    undefined,
                    undefined,
                    undefined,
                    undefined,
                    undefined,
                },
            },
            .trace = {},
        });

        const ans2pairs: [8]u16 = sol: while (bfs.pop()) |n| {
            //std.debug.print("progress: {} {} {}: {s}\n", .{ n.cost, n.rating, bfs.agenda.count(), getWireNames(&ctx, n.state.swap_pairs[0..n.state.len], &buftxt) });

            for (maybe_bad_wires.items, 0..) |w1, idx1| {
                if (std.mem.indexOfScalar(u16, n.state.swap_pairs[0..n.state.len], w1) != null) continue;
                for (maybe_bad_wires.items[idx1 + 1 ..]) |w2| {
                    var next = n;
                    next.state.len = n.state.len + 2;
                    next.state.swap_pairs[n.state.len + 0] = w1;
                    next.state.swap_pairs[n.state.len + 1] = w2;

                    swapwires(gates.items, next.state.swap_pairs[0..next.state.len], switchedgates);
                    var dist: u32 = 0;
                    const fullmask = (@as(u64, 1) << @intCast(ctx.xwires.len - 1)) - 1;
                    inline for (.{ .{ fullmask, 0 }, .{ fullmask, 1 }, .{ 0, fullmask }, .{ 1, fullmask } }) |in| {
                        const x, const y = in;
                        const r1 = compute(&ctx, switchedgates, x, y) orelse 1;
                        dist += @popCount((x + y) ^ r1);
                    }
                    //if (dist >= n.cost) continue;
                    if (dist == 0) {
                        //std.debug.print("done: {} : {s}\n", .{ dist, getWireNames(&ctx, next.state.swap_pairs[0..next.state.len], &buftxt) });
                        break :sol next.state.swap_pairs[0..next.state.len][0..8].*;
                    }

                    const is_full = next.state.len >= next.state.swap_pairs.len;
                    //const is_last = next.state.idx >= maybe_bad_wires.items.len - 2;
                    if (is_full) continue;

                    next.cost = dist;
                    next.rating = @intCast(next.state.len * 4 + dist);

                    try bfs.insert(next);
                }
            }
        } else @panic("not found");

        std.debug.print("swapped wires: {s}\n", .{getWireNames(&ctx, &ans2pairs, &buftxt)});

        for (0..1234567) |_| {
            const x = random.intRangeAtMost(u64, 0, 0x1fffffffffff);
            const y = random.intRangeAtMost(u64, 0, 0x1fffffffffff);
            const z = compute(&ctx, switchedgates, x, y).?;
            if (x + y != z) {
                std.debug.print("{x}+{x} = {x}/{x}\n", .{ x, y, z, x + y });
                assert(x + y == z);
            }
        }

        break :ans getWireNames(&ctx, &ans2pairs, &ans2buftxt);
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{s}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\x00: 1
        \\x01: 0
        \\x02: 1
        \\x03: 1
        \\x04: 0
        \\y00: 1
        \\y01: 1
        \\y02: 1
        \\y03: 1
        \\y04: 1
        \\
        \\ntg XOR fgs -> mjb
        \\y02 OR x01 -> tnw
        \\kwq OR kpj -> z05
        \\x00 OR x03 -> fst
        \\tgd XOR rvg -> z01
        \\vdt OR tnw -> bfw
        \\bfw AND frj -> z10
        \\ffh OR nrd -> bqk
        \\y00 AND y03 -> djm
        \\y03 OR y00 -> psh
        \\bqk OR frj -> z08
        \\tnw OR fst -> frj
        \\gnj AND tgd -> z11
        \\bfw XOR mjb -> z00
        \\x03 OR x00 -> vdt
        \\gnj AND wpb -> z02
        \\x04 AND y00 -> kjc
        \\djm OR pbm -> qhw
        \\nrd AND vdt -> hwm
        \\kjc AND fst -> rvg
        \\y04 OR y02 -> fgs
        \\y01 AND x02 -> pbm
        \\ntg OR kjc -> kwq
        \\psh XOR fgs -> tgd
        \\qhw XOR tgd -> z09
        \\pbm OR djm -> kpj
        \\x03 XOR y03 -> ffh
        \\x00 XOR y04 -> ntg
        \\bfw OR bqk -> z06
        \\nrd XOR fgs -> wpb
        \\frj XOR qhw -> z04
        \\bqk OR frj -> z07
        \\y03 OR x01 -> nrd
        \\hwm AND bqk -> z03
        \\tgd XOR rvg -> z12
        \\tnw OR pbm -> gnj
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("2024", res_a[0]);
    try std.testing.expectEqualStrings("", res_a[1]);
}
