const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const StringList = []const []const u8;

fn makeLookupTable(layout: []const u8, up: []const u8, down: []const u8, left: []const u8, right: []const u8, enter: []const u8) [128 * 128]StringList {
    var t: [128 * 128]StringList = undefined;
    for (layout, 0..) |from, from_idx| {
        if (from == ' ') continue;
        const from_row = from_idx / 3;
        const from_col = from_idx % 3;
        for (layout, 0..) |to, to_idx| {
            if (to == ' ') continue;
            const to_row = to_idx / 3;
            const to_col = to_idx % 3;

            var vert: []const u8 = "";
            var row = from_row;
            while (row < to_row) : (row += 1) vert = vert ++ down;
            while (row > to_row) : (row -= 1) vert = vert ++ up;

            var horiz: []const u8 = "";
            var col = from_col;
            while (col < to_col) : (col += 1) horiz = horiz ++ right;
            while (col > to_col) : (col -= 1) horiz = horiz ++ left;

            var seqs: []const []const u8 = &.{};
            const is_linear = (horiz.len == 0 or vert.len == 0);
            if (is_linear) {
                seqs = seqs ++ .{horiz ++ vert ++ enter};
            } else {
                const hits_corner = (@min(from_col, to_col) == 0 and @min(from_row, to_row) == 0);
                if ((!hits_corner and to_col < from_col) or (hits_corner and to_col != 0)) {
                    seqs = seqs ++ .{horiz ++ vert ++ enter};
                } else { // else: -> en fait il y a toujours un chemin optimal (en prioritisant la colone centrale) -> ça évite de gèrer des branches/backtrack dans les derrivations!
                    //if (!hits_corner or to_row != 0) {
                    seqs = seqs ++ .{vert ++ horiz ++ enter};
                }
            }

            t[@as(u32, from) * 128 + to] = seqs;
        }
    }
    return t;
}
fn pressDirPad(ini: u8, but: u8) []const u8 {
    //    +---+---+
    //    | ^ | A |
    //+---+---+---+
    //| < | v | > |
    //+---+---+---+
    const table = comptime makeLookupTable(" ^A<v>", "^", "v", "<", ">", "A");

    //std.debug.print("'{c}'->'{c}' = {s}\n", .{ ini, but, table[@as(u32, ini) * 128 + but] });
    const list = table[@as(u32, ini) * 128 + but];
    assert(list.len == 1); // ne génère plus que la seule séqence optimale
    return list[0];
}

fn pressNumPad(ini: u8, but: u8) []const u8 {
    //  (retournée pour avoir le trou en 0,0 comme le dirpad, et inverse la flèche haut bas pour garder les mêmes valeurs que l'exemple pour faciliter le debug.')
    //    +---+---+
    //    | 0 | A |
    //+---+---+---+
    //| 1 | 2 | 3 |
    //+---+---+---+
    //| 4 | 5 | 6 |
    //+---+---+---+
    //| 7 | 8 | 9 |
    //+---+---+---+

    const table = comptime makeLookupTable(" 0A123456789", "v", "^", "<", ">", "A");

    //std.debug.print("'{c}'->'{c}' = {s}\n", .{ ini, but, table[@as(u32, ini) * 128 + but] });
    const list = table[@as(u32, ini) * 128 + but];
    assert(list.len == 1); // ne génère plus que la seule séqence optimale
    return list[0];
}

fn sequenceNumPad(code: []const u8, arena: std.mem.Allocator) ![]const u8 {
    var seq: []const u8 = "";
    var cur: u8 = 'A';
    for (code) |key| {
        const subseq = pressNumPad(cur, key);
        cur = key;
        seq = try std.mem.concat(arena, u8, &.{ seq, subseq });
    }

    return seq;
}

fn sequenceDirPad(code: []const u8, arena: std.mem.Allocator) ![]const u8 {
    var seq: []const u8 = "";
    var cur: u8 = 'A';
    for (code) |key| {
        const subseq = pressDirPad(cur, key);
        cur = key;
        seq = try std.mem.concat(arena, u8, &.{ seq, subseq });
    }

    return seq;
}

fn levelUp(code0: []const u8, allocator: std.mem.Allocator, result_arena: std.mem.Allocator) ![]const u8 {
    var tmparena_alloc = std.heap.ArenaAllocator.init(allocator);
    defer tmparena_alloc.deinit();
    const tmp_arena = tmparena_alloc.allocator();

    const seq = try sequenceDirPad(code0, tmp_arena);
    return try result_arena.dupe(u8, seq);
}

fn seqLength(levelcaches: []std.StringHashMap(usize), gpa: std.mem.Allocator, cachearena: std.mem.Allocator, code0: []const u8, level: u8, tmp_arena: std.mem.Allocator) std.mem.Allocator.Error!u64 {
    if (level == 0) return code0.len;

    if (level < levelcaches.len)
        if (levelcaches[level].get(code0)) |len| return len;

    var len: u64 = 0;
    var it = std.mem.splitScalar(u8, code0[0 .. code0.len - 1], 'A');
    while (it.next()) |split| {
        const sub = split.ptr[0 .. split.len + 1];
        const subseq = try sequenceDirPad(sub, tmp_arena);
        len += try seqLength(levelcaches, gpa, cachearena, subseq, level - 1, tmp_arena);
    }

    if (level < levelcaches.len)
        try levelcaches[level].put(gpa, try cachearena.dupe(u8, code0), len);
    return len;
}

pub const main = tools.defaultMain("2024/day21.txt", run);
pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    var ans1: usize = 0;
    var ans2: usize = 0;

    var cachearena_alloc = std.heap.ArenaAllocator.init(allocator);
    defer cachearena_alloc.deinit();
    const cachearena = cachearena_alloc.allocator();

    var levelcaches: [25]std.StringHashMap(usize) = undefined;
    for (&levelcaches) |*it| it.* = .empty;
    defer for (&levelcaches) |*it| it.deinit(allocator);

    var input_it = std.mem.tokenizeAny(u8, input, " \r\n");
    while (input_it.next()) |line| {
        //std.debug.print("--------------------------------------\nexamining {s}:\n", .{line});

        var arena_alloc = std.heap.ArenaAllocator.init(allocator);
        defer arena_alloc.deinit();
        const arena = arena_alloc.allocator();

        const robot1 = try sequenceNumPad(line, arena);
        //std.debug.print("#### robot1 seqs: {}\n", .{robot1.len});
        var robots: [2][]const u8 = undefined;
        robots[0] = robot1;
        for (robots[0 .. robots.len - 1], robots[1..]) |prev, *next| {
            next.* = try levelUp(prev, allocator, arena);
            //std.debug.print("#### robot{} seqs:  {}\n", .{ idx + 1, next.len });
        }
        const human = try levelUp(robots[robots.len - 1], allocator, arena);
        //std.debug.print("#### human seqs:  {}\n", .{human.len});

        const recurivelen2 = try seqLength(&levelcaches, allocator, cachearena, robot1, 2, arena);
        assert(recurivelen2 == human.len);

        var value: u32 = 0;
        for (line) |c| {
            if (c >= '0' and c <= '9') value = value * 10 + (c - '0');
        }
        ans1 += value * human.len;

        const recurivelen25 = try seqLength(&levelcaches, allocator, cachearena, robot1, 25, arena);
        //std.debug.print("#### dddd:  {}\n", .{dddd});
        ans2 += value * recurivelen25;
    }

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

fn expectEqualStringList(expected: []const []const u8, actual: []const []const u8) !void {
    if (expected.len != actual.len) {
        std.debug.print("expected {} elems, got {} elems\n", .{ expected.len, actual.len });
        for (actual) |str| {
            std.debug.print("   \"{s}\"\n", .{str});
        }
        return error.TestExpectedEqual;
    }
    for (expected, actual) |e, a| {
        try std.testing.expectEqualStrings(e, a);
    }
}

fn expectIncludeStringList(expected: []const []const u8, actual: []const []const u8) !void {
    for (expected) |e| {
        const found = for (actual) |a| {
            if (std.mem.eql(u8, a, e)) break true;
        } else false;

        if (!found) {
            std.debug.print("expected to include \"{s}\", got {} elems:\n", .{ e, actual.len });
            for (actual) |str| {
                std.debug.print("   \"{s}\"\n", .{str});
            }
            return error.TestExpectedEqual;
        }
    }
}

test {
    try std.testing.expectEqualStrings("A", pressDirPad('v', 'v'));
    try std.testing.expectEqualStrings(">A", pressDirPad('^', 'A'));
    try std.testing.expectEqualStrings("v>A", pressDirPad('^', '>'));
    try std.testing.expectEqualStrings("<<A", pressDirPad('>', '<'));
    try std.testing.expectEqualStrings(">>^A", pressDirPad('<', 'A'));

    try std.testing.expectEqualStrings("<A", pressNumPad('A', '0'));
    try std.testing.expectEqualStrings("^A", pressNumPad('0', '2'));
    //try expectEqualStrings( ">^^A", "^^>A" , pressNumPad('2', '9');
    try std.testing.expectEqualStrings("^^>A", pressNumPad('2', '9'));
    try std.testing.expectEqualStrings("vvvA", pressNumPad('9', 'A'));

    //try expectEqualStrings( ">>vA", "v>>A" , pressNumPad('4', '3');
    try std.testing.expectEqualStrings("v>>A", pressNumPad('4', '3'));
    try std.testing.expectEqualStrings(">>vvA", pressNumPad('4', 'A'));
    try std.testing.expectEqualStrings("^<<A", pressNumPad('A', '1'));

    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    try std.testing.expectEqualStrings("<A^A^^>AvvvA"
        //"<A^A>^^AvvvA",
        //"<A^A^>^AvvvA",
        , try sequenceNumPad("029A", arena));

    try std.testing.expectEqualStrings("v<<A>>^A<A>AvA<^AA>A<vAAA^>A", try sequenceDirPad("<A^A>^^AvvvA", arena));

    try std.testing.expectEqualStrings("<vA<AA>>^AvAA<^A>Av<<A>>^AvA^A<vA^>Av<<A>^A>AAvA^Av<<A>A^>AAAvA<^A>A"
        //"<vA<AA>>^AvAA<^A>A<v<A>>^AvA^A<vA>^A<v<A>^A>AAvA^A<v<A>A>^AAAvA<^A>A",       // euh je génère pas ça (l'exemple), mais ça me semble être un piège.
        //"<vA<AA>>^AvAA<^A>Av<<A>>^AvA^A<vA>^Av<<A>^A>AAvA^Av<<A>A>^AAAvA<^A>A",
        , try sequenceDirPad("v<<A>>^A<A>AvA<^AA>A<vAAA>^A", arena));
}

test {
    const res_a = try run(
        \\029A
        \\980A
        \\179A
        \\456A
        \\379A
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("126384", res_a[0]);
    try std.testing.expectEqualStrings("154115708116294", res_a[1]);
}
