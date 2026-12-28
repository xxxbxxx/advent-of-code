const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const Ctx = struct {
    allocator: std.mem.Allocator,
    cache: std.StringHashMap(u64),
    avail: []const []const u8,
};
fn countMatches(ctx: *Ctx, pattern: []const u8) u64 {
    if (pattern.len == 0) return 1;
    if (ctx.cache.get(pattern)) |cnt| return cnt;

    var cnt: u64 = 0;
    for (ctx.avail) |it| {
        if (pattern.len >= it.len and std.mem.eql(u8, pattern[0..it.len], it)) {
            cnt += countMatches(ctx, pattern[it.len..]);
        }
    }

    ctx.cache.put(ctx.allocator, pattern, cnt) catch @panic("OOM");
    return cnt;
}

fn lengthLessThan(_: void, a: []const u8, b: []const u8) bool {
    return a.len > b.len;
}

pub const main = tools.defaultMain("2024/day19.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var avail = std.array_list.Managed([]const u8).init(allocator);
    defer avail.deinit();

    var designs = std.array_list.Managed([]const u8).init(allocator);
    defer designs.deinit();

    {
        var lines_it = std.mem.tokenizeAny(u8, input, "\n");
        const towels = lines_it.next() orelse unreachable;
        var towels_it = std.mem.tokenizeAny(u8, towels, ", ");
        while (towels_it.next()) |towel| {
            try avail.append(towel);
        }

        while (lines_it.next()) |line| {
            const pattern = std.mem.trim(u8, line, "\n\r\t ");
            try designs.append(pattern);
        }

        std.mem.sortUnstable([]const u8, avail.items, {}, lengthLessThan);
        //std.debug.print("{any}\n", .{avail.items});
    }

    var ctx: Ctx = .{
        .allocator = allocator,
        .cache = .empty,
        .avail = avail.items,
    };
    defer ctx.cache.deinit(allocator);

    var ans1: u64 = 0;
    var ans2: u64 = 0;
    for (designs.items) |it| {
        //std.debug.print("matching {s}...", .{it});
        const cnt = countMatches(&ctx, it);
        //std.debug.print("{}\n", .{cnt});
        ans1 += @intFromBool(cnt > 0);
        ans2 += cnt;
    }

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\r, wr, b, g, bwu, rb, gb, br
        \\
        \\brwrr
        \\bggr
        \\gbbr
        \\rrbgbr
        \\ubwu
        \\bwurrg
        \\brgr
        \\bbrgwb
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("6", res_a[0]);
    try std.testing.expectEqualStrings("16", res_a[1]);
}
