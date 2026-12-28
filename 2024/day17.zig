const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const Opcode = enum(u3) { adv, bxl, bst, jnz, bxc, out, bdv, cdv };
const Cpu = struct {
    a: u64,
    b: u64,
    c: u64,
    pc: u64,
};
const Mem = std.array_list.Managed(u3);

fn eval(init_A: u64) u64 {
    var res: u64 = 0;
    var A = init_A;
    while (A != 0) {
        const w: u3 = @intCast(A & 0x7);
        const out = ((w ^ 5) ^ ((A & 0x3FF) >> (w ^ 1))) & 0x7;
        res = res * 0x10 + out;
        A = A >> 3;
    }
    return res;
}

fn dist(a: u64, b: u64) u8 {
    //const d = if (a > b) a - b else b - a;
    //return @intCast(d);
    return @popCount(a ^ b);
}

pub const main = tools.defaultMain("2024/day17.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var cpu: Cpu = undefined;
    var mem: Mem = Mem.init(allocator);
    defer mem.deinit();

    var lines_it = std.mem.tokenizeAny(u8, input, "\n\r");
    while (lines_it.next()) |line| {
        if (tools.match_pattern("Register A: {}", line)) |vals|
            cpu.a = @intCast(vals[0].imm);
        if (tools.match_pattern("Register B: {}", line)) |vals|
            cpu.b = @intCast(vals[0].imm);
        if (tools.match_pattern("Register C: {}", line)) |vals|
            cpu.c = @intCast(vals[0].imm);
        if (tools.match_pattern("Program: {}", line)) |vals| {
            var it = std.mem.tokenizeAny(u8, vals[0].lit, ", ");
            while (it.next()) |num| {
                try mem.append(std.fmt.parseInt(u3, num, 10) catch continue);
            }
        }
    }
    cpu.pc = 0;

    var outstream: [1000]u8 = undefined;
    const ans1 = ans: {
        var out_idx: u32 = 0;
        while (cpu.pc < mem.items.len) {
            const opcode: Opcode = @fromBackingInt(mem.items[cpu.pc]);
            const literal = mem.items[cpu.pc + 1];
            const combo = switch (literal) {
                0...3 => literal,
                4 => cpu.a,
                5 => cpu.b,
                6 => cpu.c,
                7 => unreachable,
            };
            switch (opcode) {
                .adv => cpu.a >>= @intCast(combo),
                .bxl => cpu.b ^= literal,
                .bst => cpu.b = combo & 0x7,
                .jnz => if (cpu.a != 0) {
                    cpu.pc = literal;
                    continue;
                },
                .bxc => cpu.b ^= cpu.c,
                .bdv => cpu.b = cpu.a >> @intCast(combo),
                .cdv => cpu.c = cpu.a >> @intCast(combo),
                .out => {
                    if (out_idx != 0) {
                        outstream[out_idx] = ',';
                        out_idx += 1;
                    }
                    outstream[out_idx] = '0' + @as(u8, @intCast(combo & 0x7));
                    out_idx += 1;
                },
            }
            cpu.pc += 2;
        }
        break :ans outstream[0..out_idx];
    };

    const desired = 0x2411_7503_1445_5530;
    const ans2: usize = ans: {
        const State = struct {
            in: u64,
            digit: u8,
        };
        var bfs = tools.BestFirstSearch(State, void).init(allocator);
        defer bfs.deinit();
        for (0..8) |v| {
            try bfs.insert(.{
                .state = .{ .in = (202940823906861 & 0xFFFFFFFFFFFFFFF8) | v, .digit = 0 },
                .rating = dist(eval(v), desired),
                .trace = {},
                .cost = 0,
            });
        }
        var best: u64 = 0xFFFFFFFFFFFFFFFF;
        while (bfs.pop()) |cur| {
            const digit = cur.state.digit + 1;
            if (digit >= 16) continue;
            for (0..8) |v| {
                const val = (cur.state.in & ~(@as(u64, 0x7) << @intCast(3 * digit))) | (v << @intCast(3 * digit));
                const d = dist(eval(val), desired);
                if (d < best or d == 0) {
                    best = d;
                    //std.debug.print("{} -> {x} {}\n", .{ val, eval(val), d });
                }
                if (d > 5) continue;
                if (d == 0) break :ans val;
                try bfs.insert(.{
                    .state = .{ .in = val, .digit = digit },
                    .rating = d,
                    .trace = {},
                    .cost = 0,
                });
            }
        }

        @panic("not found");
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{s}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{x}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\Register A: 729
        \\Register B: 0
        \\Register C: 0
        \\
        \\Program: 0,1,5,4,3,0
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("4,6,3,5,6,3,5,2,1,0", res_a[0]);
    try std.testing.expectEqualStrings("b892d7b82a2d", res_a[1]);
}

// décompile 2,4, 1,1, 7,5, 0,3, 1,4, 4,5, 5,5, 3,0
// bst A     B <- A%8
// bxl 1    B = B ^ 1
// cdv B    C = A >> B
// adv 3    A = A >> 3
// bxl A    B = B ^ 4
// bxc xxx  B = B ^ C
// out B    "B"
// jnz 0    while A != 0
//
// A=xyzw
// B1=(w^1)
// C1 = xyzw>>(w^1)
// A1 = xyz
// out = (w^1)^ 4 ^ (xyzw>>(w^1))
