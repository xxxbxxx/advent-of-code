const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day04.txt", run);

fn matchupdate_pattern(string: []const u8, pat: []u8) bool {
    var idx: u32 = 0;
    for (string) |c| {
        const p = &pat[idx]; // &pat[idx % pat.len];
        idx = if (idx + 1 < pat.len) idx + 1 else 0;

        if (p.* == '?') p.* = c;
        if (c != '?' and p.* != c) return false;
    }
    return true;
}

const batch_size = 8;
fn simd_matchupdate_pattern(string: []const u8, patterns: [batch_size][]u8) ?usize {
    const ones: @Vector(batch_size, u16) = @splat(1);
    const zeroes: @Vector(batch_size, u16) = @splat(0);
    const jokers: @Vector(batch_size, u8) = @splat('?');

    var mask: @Vector(batch_size, bool) = @splat(true);
    var idxs: @Vector(batch_size, u16) = @splat(0);
    var lens: @Vector(batch_size, u16) = undefined;
    inline for (patterns, &lens) |p, *l| l.* = @intCast(p.len);

    for (string) |char| {
        const cs: @Vector(batch_size, u8) = @splat(char);

        var ps: @Vector(batch_size, u8) = undefined;
        inline for (patterns, idxs, &ps) |pat, idx, *p| p.* = pat[idx]; // gather
        ps = @select(u8, ps == jokers, cs, ps);

        mask &= ((cs == ps) | (cs == jokers));

        inline for (patterns, idxs, ps) |pat, idx, p| pat[idx] = p; // scatter
        idxs = @select(u16, idxs + ones < lens, idxs + ones, zeroes); // +%= 1
        if (!@reduce(.Or, mask)) return null;
    }
    for (@as([batch_size]bool, mask), patterns) |m, pat| if (m) return pat.len;
    return null;
}

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    _ = gpa;

    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));

    const ans1 = ans: {
        var storage: [100]u8 = undefined;
        var ans: usize = 0;
        var it = std.mem.tokenizeAny(u8, input, " \t\n\r");
        while (it.next()) |line| {
            ans += for (1..line.len + 1) |len| {
                const pat = storage[0..len];
                @memset(pat, '?');
                if (matchupdate_pattern(line, pat)) break len;
            } else @panic("unsupported");
        }
        break :ans ans;
    };

    const ans2 = hans: {
        const colors = "roygbv?";
        var bigbarcode: std.ArrayList(u8) = try .initCapacity(arena, input.len);
        for (input) |c| {
            if (std.mem.findScalar(u8, colors, c) != null) bigbarcode.appendAssumeCapacity(c);
        }
        const storage: []u8 = try arena.alloc(u8, bigbarcode.items.len * batch_size);

        const ans_a: u64 = ans: for (1..bigbarcode.items.len + 1) |len| {
            const pat = storage[0..len];
            @memset(pat, '?');
            if (matchupdate_pattern(bigbarcode.items, pat)) break :ans len;
        } else @panic("unsupported");

        if (false) { // à reessayer quand il y aura scatter gather, là ça va 2x moins vite
            var pattern_len: usize = 1;
            const ans_b: u64 = ans: while (pattern_len < bigbarcode.items.len) : (pattern_len += batch_size) {
                var patterns: [batch_size][]u8 = undefined;
                {
                    var avail = storage;
                    var total_len: usize = 0;
                    for (&patterns, 0..) |*p, idx| {
                        const l = @min(pattern_len + idx, bigbarcode.items.len);
                        p.* = avail[0..l];
                        avail = avail[l..];
                        total_len += l;
                    }
                    @memset(storage[0..total_len], '?');
                }

                if (simd_matchupdate_pattern(bigbarcode.items, patterns)) |len| break :ans len;
            } else @panic("unsupported");
            assert(ans_a == ans_b);
        }

        break :hans ans_a;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{}", .{ans2}),
    };
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_c = try run(
        \\rro??
        \\?g
        \\?g???
        \\??r?????
        \\??g?
        \\??
        \\yy?v?o
        \\???v
        \\b?g??
        \\?y??v?or
        \\????r?o
        \\??
        \\?????
        \\?r??v?r
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("31", res_c[0]);
    try std.testing.expectEqualStrings("16", res_c[1]);

    const res_b = try run(
        \\gr
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("2", res_b[0]);
    try std.testing.expectEqualStrings("2", res_b[1]);

    const res_a = try run(
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("16", res_a[0]);
    try std.testing.expectEqualStrings("29", res_a[1]);
}
