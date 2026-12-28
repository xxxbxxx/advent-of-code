const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day03.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const ans1 = ans: {
        var ans: u64 = 0;
        var text = input;
        while (text.len > 8) {
            if (tools.match_pattern("mul({},{})", text)) |vals| {
                if (vals[0] == .imm and vals[1] == .imm) {
                    if (vals[0].imm <= 999 and vals[1].imm <= 999) {
                        ans += @intCast(vals[0].imm * vals[1].imm);
                        text = text[8..];
                        continue;
                    }
                }
            }
            text = text[1..];
        }

        break :ans ans;
    };

    const ans2 = ans: {
        var ans: u64 = 0;
        var text = input;
        var enabled = true;
        while (text.len > 8) {
            if (std.mem.eql(u8, "do()", text[0..4])) {
                enabled = true;
                text = text[4..];
                continue;
            }
            if (std.mem.eql(u8, "don't()", text[0..7])) {
                enabled = false;
                text = text[7..];
                continue;
            }
            if (enabled) {
                if (tools.match_pattern("mul({},{})", text)) |vals| {
                    if (vals[0] == .imm and vals[1] == .imm) {
                        if (vals[0].imm <= 999 and vals[1].imm <= 999) {
                            ans += @intCast(vals[0].imm * vals[1].imm);
                            text = text[8..];
                            continue;
                        }
                    }
                }
            }
            text = text[1..];
        }

        break :ans ans;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\xmul(2,4)%&mul[3,7]!@^do_not_mul(5,5)+mul(32,64]then(mul(11,8)mul(8,5))
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("161", res_a[0]);
    try std.testing.expectEqualStrings("161", res_a[1]);

    const res_b = try run(
        \\xmul(2,4)&mul[3,7]!^don't()_mul(5,5)+mul(32,64](mul(11,8)undo()?mul(8,5))
    , std.testing.allocator);
    defer std.testing.allocator.free(res_b[0]);
    defer std.testing.allocator.free(res_b[1]);
    try std.testing.expectEqualStrings("161", res_b[0]);
    try std.testing.expectEqualStrings("48", res_b[1]);
}
