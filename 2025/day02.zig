const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");

pub const main = tools.defaultMain("2025/day02.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const Pattern = struct {
        lo: u64,
        hi: u64,
        pat: u64,
    };
    const patterns1 = comptime blk: {
        // 10 11
        // 1000 0101
        // 100000 001001

        var pats: []const Pattern = &.{};
        var m: u64 = 10;
        var p: u64 = 10;
        while (true) {
            _ = std.math.mul(u64, m, 100) catch break;
            pats = pats ++ &[_]Pattern{.{ .lo = m, .hi = m * 10 - 1, .pat = p + 1 }};
            m *= 100;
            p *= 10;
        }
        break :blk pats;
    };
    // print("patterns = {any}\n", .{patterns1});

    const patterns2 = comptime blk: {
        var pats: []const Pattern = &.{};
        for (0..10) |len| {
            var m: u64 = std.math.powi(u64, 10, len) catch unreachable;
            var p: u64 = 1;
            const shift = m * 10;
            while (true) {
                _ = std.math.mul(u64, m, 10 * shift) catch break;
                m = m * shift;
                p = p * shift + 1;
                pats = pats ++ &[_]Pattern{.{ .lo = m, .hi = m * 10 - 1, .pat = p }};
            }
        }
        break :blk pats;
    };
    //print("patterns = {any}\n", .{patterns});

    var dupes: std.AutoHashMap(u64, void) = .empty;
    defer dupes.deinit(allocator);

    var ans1: usize = 0;
    var ans2: usize = 0;

    var it = std.mem.tokenizeAny(u8, input, ", \t\n\r");
    while (it.next()) |line| {
        if (tools.match_pattern("{}-{}", line)) |vals| {
            const lower = @as(u64, @intCast(vals[0].imm));
            const upper = @as(u64, @intCast(vals[1].imm));
            //print("\n### examining={}-{} ###\n", .{ lower, upper });

            for (patterns1) |p| {
                if (upper < p.lo or lower > p.hi) continue;
                for (lower..upper + 1) |v| {
                    if (v < p.lo or v > p.hi) continue;
                    if (@mod(v, p.pat) != 0) continue;
                    ans1 += v;
                }
            }

            dupes.clearRetainingCapacity();
            for (patterns2) |p| {
                if (upper < p.lo or lower > p.hi) continue;
                for (lower..upper + 1) |v| {
                    if (v < p.lo or v > p.hi) continue;
                    if (@mod(v, p.pat) != 0) continue;
                    if (try dupes.fetchPut(allocator, v, {}) == null) {
                        ans2 += v;
                    }
                }
            }
        }
    }

    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\11-22,95-115,998-1012,1188511880-1188511890,222220-222224,1698522-1698528,446443-446449,38593856-38593862,565653-565659,824824821-824824827,2121212118-2121212124
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("1227775554", res_a[0]);
    try std.testing.expectEqualStrings("4174379265", res_a[1]);
}
