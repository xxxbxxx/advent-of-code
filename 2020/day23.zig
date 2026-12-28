const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const CupIndex = u24;

fn PackedArray(comptime stride: usize, comptime count: usize) type {
    return struct {
        mem: [count * stride]u8,
        fn at(self: *@This(), i: usize) *[stride]u8 {
            return self.mem[i * stride ..][0..stride];
        }
    };
}

pub fn run(input_text: []const u8, gpa: std.mem.Allocator) ![2][]const u8 {
    const cups = try gpa.create(PackedArray(3, 1000001));
    defer gpa.destroy(cups);

    if (false) {
        // init circle
        var circle = tools.CircularBuffer(u8).init(gpa);
        defer circle.deinit();
        for (input_text) |n| {
            try circle.pushTail(n);
        }

        if (true) {
            var it = circle.iter();
            std.debug.print("circle= ", .{});
            while (it.next()) |n| std.debug.print("{c}, ", .{n});
            std.debug.print("\n", .{});
        }

        // play turns
        var turn: u32 = 1;
        while (turn <= 100) : (turn += 1) {
            const cur = circle.pop().?;
            const cup1 = circle.pop().?;
            const cup2 = circle.pop().?;
            const cup3 = circle.pop().?;
            try circle.pushHead(cur);

            const save_ptr = circle.cur.?;

            var target = cur;
            while (target == cur or target == cup1 or target == cup2 or target == cup3) {
                target = if (target > '1') target - 1 else '9';
            }
            //std.debug.print(" move: targt={c}, cups={c},{c},{c}\n", .{ target, cup1, cup2, cup3 });
            while (circle.cur.?.item != target) circle.rotate(1);

            circle.rotate(1);
            try circle.pushHead(cup3);
            try circle.pushHead(cup2);
            try circle.pushHead(cup1);

            if (true) {
                while (circle.cur.?.item != '1') circle.rotate(1);

                var it = circle.iter();
                std.debug.print("circle= ", .{});
                while (it.next()) |n| std.debug.print("{c}, ", .{n});
                std.debug.print("\n", .{});
            }

            circle.cur = save_ptr;
            circle.rotate(1);
        }

        // extract answer
        {
            var ans: [8]u8 = undefined;
            while (circle.cur.?.item != '1') circle.rotate(1);
            _ = circle.pop();
            var i: u32 = 0;
            while (circle.pop()) |n| : (i += 1) ans[i] = n;
            //       break :ans ans;
        }
    }

    const ans1 = ans: {
        // init circle
        const first: CupIndex = input_text[0] - '0';
        var prev = first;
        for (input_text) |num| {
            const n: CupIndex = num - '0';
            cups.at(n).* = @bitCast(first);
            cups.at(prev).* = @bitCast(n);
            prev = n;
        }
        var cursor = first;

        // play turns
        var turn: u32 = 1;
        while (turn <= 100) : (turn += 1) {
            const cup1: CupIndex = @bitCast(cups.at(cursor).*);
            const cup2: CupIndex = @bitCast(cups.at(cup1).*);
            const cup3: CupIndex = @bitCast(cups.at(cup2).*);
            const next_cursor: CupIndex = @bitCast(cups.at(cup3).*);

            var target = cursor;
            while (target == cursor or target == cup1 or target == cup2 or target == cup3) {
                target = if (target > 1) target - 1 else 9;
            }

            cups.at(cup3).* = cups.at(target).*;
            cups.at(target).* = @bitCast(cup1);

            cups.at(cursor).* = @bitCast(next_cursor);
            cursor = next_cursor;
        }

        // extract answer
        {
            var ans: [8]u8 = undefined;
            var i: u32 = 0;
            var cup: CupIndex = @bitCast(cups.at(1).*);
            while (i < 8) : (i += 1) {
                ans[i] = @as(u8, @intCast(cup)) + '0';
                cup = @bitCast(cups.at(cup).*);
            }
            //std.debug.print("cups= {}\n", .{ans});
            break :ans ans;
        }
    };

    const ans2 = ans: {
        // init circle
        const first: CupIndex = input_text[0] - '0';
        var prev = first;
        for (input_text) |num| {
            const n: CupIndex = num - '0';
            cups.at(prev).* = @bitCast(n);
            prev = n;
        }
        var n: CupIndex = 10;
        while (n <= 1000000) : (n += 1) {
            cups.at(prev).* = @bitCast(n);
            prev = n;
        }
        cups.at(1000000).* = @bitCast(first);
        var cursor = first;

        // play turns
        var turn: u32 = 1;
        while (turn <= 10000000) : (turn += 1) {
            const cupcursor_ptr = cups.at(cursor);
            const cup1: CupIndex = @bitCast(cupcursor_ptr.*);
            const cup2: CupIndex = @bitCast(cups.at(cup1).*);
            const cup3: CupIndex = @bitCast(cups.at(cup2).*);
            const cup3_ptr = cups.at(cup3);
            const next_cursor: CupIndex = @bitCast(cup3_ptr.*);

            var target = cursor;
            while (target == cursor or target == cup1 or target == cup2 or target == cup3) {
                target = if (target > 1) target - 1 else 1000000;
            }

            const cuptarget_ptr = cups.at(target);
            cup3_ptr.* = cuptarget_ptr.*;
            cuptarget_ptr.* = @bitCast(cup1);

            cupcursor_ptr.* = @bitCast(next_cursor);
            cursor = next_cursor;
        }

        {
            const cup1: CupIndex = @bitCast(cups.at(1).*);
            const cup2: CupIndex = @bitCast(cups.at(cup1).*);
            break :ans @as(u64, @intCast(cup1)) * @as(u64, @intCast(cup2));
        }
    };

    return [_][]const u8{
        try std.fmt.allocPrint(gpa, "{s}", .{ans1}),
        try std.fmt.allocPrint(gpa, "{}", .{ans2}),
    };
}

test {
    const res_a = try run("389125467", std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("67384529", res_a[0]);
    try std.testing.expectEqualStrings("149245887792", res_a[1]);
}

pub fn main(init: std.process.Init) anyerror!void {
    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: std.Io.File.Writer = .init(.stdout(), init.io, &stdout_buffer);
    const stdout = &stdout_file_writer.interface;

    const ans = try run("156794823", init.gpa);
    defer init.gpa.free(ans[0]);
    defer init.gpa.free(ans[1]);

    try stdout.print("PART 1: {s}\nPART 2: {s}\n", .{ ans[0], ans[1] });
    try stdout.flush();
}
