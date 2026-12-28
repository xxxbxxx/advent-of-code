const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");

const solveSimplexeInt = tools.simplexe.solveSimplexeInt;

pub const main = tools.defaultMain("2025/day10.txt", run);

pub fn run(input: []const u8, gpa: std.mem.Allocator) tools.RunError![2][]const u8 {
    var arena_alloc = std.heap.ArenaAllocator.init(gpa);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    const Machine = struct {
        bits_count: u6,
        bits_pattern: u64,
        button_pattern: []u64,
        joltages: []const u16,

        fn lessThan(target: u64, a: u64, b: u64) std.math.Order {
            return std.math.order(a ^ target, b ^ target);
        }

        fn lessThanButtonPattern(_: void, a: u64, b: u64) bool {
            return @popCount(a) < @popCount(b);
        }
    };
    var machines: std.ArrayList(Machine) = .empty;
    defer machines.deinit(gpa);

    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("[{}] {} {{}}", line)) |vals| {
                const lights_txt = vals[0].lit;
                const buttons_txt = vals[1].lit;
                const joltages_txt = vals[2].lit;
                //  print("{s} / {s} / {s}\n", .{ lights_txt, buttons_txt, joltages_txt });

                const machine = try machines.addOne(gpa);
                var nb_lights: u6 = 0;

                {
                    var bits: u32 = 0;
                    for (lights_txt) |bit| {
                        if (bit != '.' and bit != '#') continue;
                        bits = (bits << 1) | @intFromBool(bit == '#');
                        nb_lights += 1;
                    }
                    machine.bits_count = nb_lights;
                    machine.bits_pattern = bits;
                }

                {
                    var button_wirings: std.ArrayList(u64) = .empty;
                    var it1 = std.mem.tokenizeAny(u8, buttons_txt, " ()");
                    while (it1.next()) |button| {
                        var bits: u64 = 0;
                        var it2 = std.mem.tokenizeAny(u8, button, ",");
                        while (it2.next()) |wiring| {
                            const ibit = try std.fmt.parseInt(u6, wiring, 10);
                            bits |= (@as(u64, 1) << (nb_lights - 1 - ibit));
                        }
                        try button_wirings.append(arena, bits);
                    }
                    machine.button_pattern = try button_wirings.toOwnedSlice(arena);
                }

                {
                    const joltages = try arena.alloc(u16, nb_lights);
                    var it3 = std.mem.tokenizeAny(u8, joltages_txt, " ,");
                    var i: u8 = 0;
                    while (it3.next()) |joltage| : (i += 1) {
                        joltages[i] = try std.fmt.parseInt(u16, joltage, 10);
                    }

                    machine.joltages = joltages;
                }

                // print("{}\n", .{machine});
            }
        }
    }

    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));

    const ans1 = ans: {
        var ans: u32 = 0;
        for (machines.items) |m| {
            //print("{}\n", .{m});

            const dists = try arena.alloc(u8, (@as(u64, 1) << m.bits_count));
            defer arena.free(dists);
            @memset(dists, 255);

            var queue: std.PriorityQueue(u64, u64, Machine.lessThan) = .empty;
            defer queue.deinit(gpa);
            try queue.ensureTotalCapacity(gpa, m.bits_pattern);
            try queue.push(gpa, 0);
            dists[0] = 0;

            while (queue.pop()) |state| {
                const d = dists[state] + 1;
                if (d >= dists[m.bits_pattern]) continue;
                //print("state {b} d={}:\n", .{ state, d });
                for (m.button_pattern) |pat| {
                    const new = pat ^ state;
                    if (dists[new] <= d) continue;
                    dists[new] = d;
                    //if (new == m.bits_pattern) break :blk d;
                    //print("    -> {b}\n", .{new});
                    try queue.push(gpa, new);
                }
            }
            ans += dists[m.bits_pattern];
            //print("found! {d}\n", .{dists[m.bits_pattern]});
        }
        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u32 = 0;
        for (machines.items) |machine| {
            const constaints_coefs = try gpa.alloc(i32, machine.joltages.len * machine.button_pattern.len);
            defer gpa.free(constaints_coefs);
            const constaints_vals = try gpa.alloc(i32, machine.joltages.len);
            defer gpa.free(constaints_vals);
            const objectives_coefs = try gpa.alloc(i32, machine.button_pattern.len);
            defer gpa.free(objectives_coefs);
            const out_solution = try gpa.alloc(u32, machine.button_pattern.len);
            defer gpa.free(out_solution);

            for (machine.button_pattern, 0..) |pat, but| {
                for (machine.joltages, 0..) |_, ibit|
                    constaints_coefs[ibit * machine.button_pattern.len + but] = @intFromBool(0 != pat & ((@as(u64, 1) << @intCast(machine.bits_count - 1 - ibit))));
            }
            for (machine.joltages, 0..) |jolt, out| {
                constaints_vals[out] = jolt;
            }
            @memset(objectives_coefs, 1);
            @memset(out_solution, 0);

            //print("{any} = {any}\n", .{ constaints_coefs, constaints_vals });
            //print("objectives_coefs={any}\n", .{objectives_coefs});

            const bestcost = solveSimplexeInt(gpa, objectives_coefs, constaints_coefs, constaints_vals, out_solution) catch |e| switch (e) {
                error.Unbounded => return error.UnsupportedInput,
                error.OutOfMemory => return error.OutOfMemory,
            };
            //print("solved = {}, sol={any}\n", .{ bestcost.?, out_solution });

            const sol: u32 = @intCast(bestcost.?);
            ans += sol;
        }
        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(gpa, "{}", .{ans1}), // 484
        try std.fmt.allocPrint(gpa, "{}", .{ans2}), // 19210
    };
}

//         e+f = 3
//   b      +f = 5
//     c+d+e   = 4
// a+b  +d     = 7
//
// a= once, b = three times, c =0, d= three times, e = once, f=twice.

test {
    const res_a = try run(
        \\[.##.] (3) (1,3) (2) (2,3) (0,2) (0,1) {3,5,4,7}
        \\[...#.] (0,2,3,4) (2,3) (0,4) (0,1,2) (1,2,3,4) {7,5,12,7,2}
        \\[.###.#] (0,1,2,3,4) (0,3,4) (0,1,2,4,5) (1,2) {10,11,11,5,10,5}
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("7", res_a[0]);
    try std.testing.expectEqualStrings("33", res_a[1]);
}
