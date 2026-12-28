const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");

pub const main = tools.defaultMain("2025/day11.txt", run);

fn countPaths(memo: []?u32, graph: [][]const u10, mask: u1024, to: u10, from: u10) u32 {
    if (memo[from]) |c| return c;

    memo[from] = 0; // si ya des boucles, mais je pense qu'il y en a pas.

    var count: u32 = 0;
    for (graph[from]) |child| {
        if (child == to) {
            count += 1;
            continue;
        }

        if (((@as(u1024, 1) << child) & mask) != 0) continue;
        count += countPaths(memo, graph, mask, to, child);
    }
    memo[from] = count;
    return count;
}

pub fn run(input: []const u8, gpa: std.mem.Allocator) ![2][]const u8 {
    var arena_alloc = std.heap.ArenaAllocator.init(gpa);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    var graph: std.array_hash_map.Auto([3]u8, []const u10) = .empty;
    defer graph.deinit(gpa);
    {
        var tmp: std.ArrayList(u10) = .empty;
        defer tmp.deinit(gpa);
        try graph.put(gpa, "out".*, &.{});
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("{}: {}", line)) |vals| {
                const from_txt = vals[0].lit[0..3].*;
                const list_to = vals[1].lit;
                const from = (try graph.getOrPut(gpa, from_txt)).index;
                tmp.clearRetainingCapacity();
                var it2 = std.mem.tokenizeAny(u8, list_to, " \t");
                while (it2.next()) |node_txt| {
                    const n = (try graph.getOrPut(gpa, node_txt[0..3].*)).index;
                    try tmp.append(gpa, @intCast(n));
                }
                graph.values()[from] = try arena.dupe(u10, tmp.items);
            }
        }

        //var it2 = graph.iterator();
        //while (it2.next()) |node| {
        //    print("{s} : {any}\n", .{ node.key_ptr.*, node.value_ptr.* });
        //}
    }

    var memo: [1024]?u32 = undefined;

    const ans1 = ans: {
        const start: u10 = @intCast(graph.getIndex("you".*) orelse break :ans 0);
        const end: u10 = @intCast(graph.getIndex("out".*).?);
        @memset(&memo, null);
        break :ans countPaths(&memo, graph.values(), 0, end, start);
    };

    const ans2 = ans: {
        const start: u10 = @intCast(graph.getIndex("svr".*) orelse break :ans 0);
        const end: u10 = @intCast(graph.getIndex("out".*).?);
        const chkpt1: u10 = @intCast(graph.getIndex("fft".*).?);
        const chkpt2: u10 = @intCast(graph.getIndex("dac".*).?);

        var count: u64 = 0;

        @memset(&memo, null);
        const chkpt1_chkpt2: u64 = countPaths(&memo, graph.values(), (@as(u1024, 1) << start) | (@as(u1024, 1) << end) | (@as(u1024, 1) << chkpt1), chkpt2, chkpt1);
        if (chkpt1_chkpt2 != 0) {
            @memset(&memo, null);
            const chkpt2_end: u64 = countPaths(&memo, graph.values(), (@as(u1024, 1) << start) | (@as(u1024, 1) << chkpt1) | (@as(u1024, 1) << chkpt2), end, chkpt2);
            @memset(&memo, null);
            const start_chkpt1: u64 = countPaths(&memo, graph.values(), (@as(u1024, 1) << start) | (@as(u1024, 1) << end) | (@as(u1024, 1) << chkpt2), chkpt1, start);
            count += start_chkpt1 * chkpt1_chkpt2 * chkpt2_end;
        }

        @memset(&memo, null);
        const chkpt2_chkpt1: u64 = countPaths(&memo, graph.values(), (@as(u1024, 1) << start) | (@as(u1024, 1) << end) | (@as(u1024, 1) << chkpt2), chkpt1, chkpt2);
        if (chkpt2_chkpt1 != 0) {
            @memset(&memo, null);
            const chkpt1_end: u64 = countPaths(&memo, graph.values(), (@as(u1024, 1) << start) | (@as(u1024, 1) << chkpt1) | (@as(u1024, 1) << chkpt2), end, chkpt1);
            @memset(&memo, null);
            const start_chkpt2: u64 = countPaths(&memo, graph.values(), (@as(u1024, 1) << start) | (@as(u1024, 1) << end) | (@as(u1024, 1) << chkpt1), chkpt2, start);
            count += start_chkpt2 * chkpt2_chkpt1 * chkpt1_end;
        }
        break :ans count;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(gpa, "{}", .{ans1}),
        try std.fmt.allocPrint(gpa, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\aaa: you hhh
        \\you: bbb ccc
        \\bbb: ddd eee
        \\ccc: ddd eee fff
        \\ddd: ggg
        \\eee: out
        \\fff: out
        \\ggg: out
        \\hhh: ccc fff iii
        \\iii: out
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("5", res_a[0]);
    try std.testing.expectEqualStrings("0", res_a[1]);

    const res_b = try run(
        \\svr: aaa bbb
        \\aaa: fft
        \\fft: ccc
        \\bbb: tty
        \\tty: ccc
        \\ccc: ddd eee
        \\ddd: hub
        \\hub: fff
        \\eee: dac
        \\dac: fff
        \\fff: ggg hhh
        \\ggg: out
        \\hhh: out
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("0", res_b[0]);
    try std.testing.expectEqualStrings("2", res_b[1]);
}
