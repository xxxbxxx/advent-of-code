const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;
const tools = @import("tools");

pub const main = tools.defaultMain("2025/day06.txt", run);

pub fn run(input: []const u8, gpa: std.mem.Allocator) ![2][]const u8 {
    var arena_alloc = std.heap.ArenaAllocator.init(gpa);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    var symbols: []const u8 = &.{};
    var number_lines_count: usize = 0;
    var number_lines_width: usize = 0;

    var ans1: u64 = 0;
    {
        var number_lines: std.ArrayList([]const u64) = .empty;
        defer number_lines.deinit(gpa);

        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            var it2 = std.mem.tokenizeAny(u8, line, "_ \t\n\r");
            const is_number_line = blk: {
                if (it2.peek()) |word| {
                    _ = std.fmt.parseInt(u64, word, 10) catch break :blk false;
                    break :blk true;
                }
                break :blk undefined;
            };

            if (is_number_line) {
                number_lines_width = @max(line.len, number_lines_width);
                var tmpline: std.ArrayList(u64) = .empty;
                while (it2.next()) |word| {
                    try tmpline.append(arena, try std.fmt.parseInt(u64, word, 10));
                }
                try number_lines.append(gpa, try tmpline.toOwnedSlice(arena));
            } else {
                var tmpsym: std.ArrayList(u8) = .empty;
                while (it2.next()) |word| {
                    try tmpsym.append(arena, word[0]);
                }
                symbols = try tmpsym.toOwnedSlice(arena);
            }
        }
        number_lines_count = number_lines.items.len;

        for (symbols, 0..) |sym, idx| {
            if (sym == '+') {
                var res: u64 = 0;
                for (number_lines.items) |line| res += line[idx];
                ans1 += res;
            } else {
                var res: u64 = 1;
                for (number_lines.items) |line| res *= line[idx];
                ans1 += res;
            }
        }
    }
    //std.debug.print("{s}\n", .{symbol_lines});

    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));

    const ans2 = ans: {
        var ans: u64 = 0;
        var column = try arena.alloc(u8, number_lines_count);
        const stride = number_lines_width + 1;
        var symbol_idx: u32 = 0;
        var accu: u64 = if (symbols[symbol_idx] == '*') 1 else 0;
        for (0..number_lines_width) |col| {
            for (0..number_lines_count) |lin| {
                column[lin] = input[lin * stride + col];
            }
            const stripped = std.mem.trim(u8, column, "_ \n\r\t");
            if (stripped.len == 0) {
                ans += accu;
                symbol_idx += 1;
                accu = if (symbols[symbol_idx] == '*') 1 else 0;
                continue;
            }
            const number = try std.fmt.parseInt(u64, stripped, 10);
            if (symbols[symbol_idx] == '*') accu *= number else accu += number;
        }
        ans += accu;
        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(gpa, "{}", .{ans1}),
        try std.fmt.allocPrint(gpa, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\123 328  51 64_
        \\ 45 64  387 23_
        \\  6 98  215 314
        \\*   +   *   +
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("4277556", res_a[0]);
    try std.testing.expectEqualStrings("3263827", res_a[1]);
}
