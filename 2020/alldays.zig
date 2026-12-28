const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const std_options: std.Options = .{
    .networking = false,
};

const RunFn = *const fn (input: []const u8, allocator: std.mem.Allocator) tools.RunError![2][]const u8;

// it.runFn = @import(name);  -> marche pas. doit être un string litteral

test {
    _ = @import("day01.zig");
    _ = @import("day02.zig");
    _ = @import("day03.zig");
    _ = @import("day04.zig");
    _ = @import("day05.zig");
    _ = @import("day06.zig");
    _ = @import("day07.zig");
    _ = @import("day08.zig");
    _ = @import("day09.zig");
    _ = @import("day10.zig");
    _ = @import("day11.zig");
    _ = @import("day12.zig");
    _ = @import("day13.zig");
    _ = @import("day14.zig");
    _ = @import("day15.zig");
    _ = @import("day16.zig");
    _ = @import("day17.zig");
    _ = @import("day18.zig");
    _ = @import("day19.zig");
    _ = @import("day20.zig");
    _ = @import("day21.zig");
    _ = @import("day22.zig");
    _ = @import("day23.zig");
    _ = @import("day24.zig");
    _ = @import("day25.zig");
}

const alldays = [_]struct { runFn: RunFn, input: []const u8 }{
    .{ .runFn = &@import("day01.zig").run, .input = @embedFile("input_day01.txt") },
    .{ .runFn = &@import("day02.zig").run, .input = @embedFile("input_day02.txt") },
    .{ .runFn = &@import("day03.zig").run, .input = @embedFile("input_day03.txt") },
    .{ .runFn = &@import("day04.zig").run, .input = @embedFile("input_day04.txt") },
    .{ .runFn = &@import("day05.zig").run, .input = @embedFile("input_day05.txt") },
    .{ .runFn = &@import("day06.zig").run, .input = @embedFile("input_day06.txt") },
    .{ .runFn = &@import("day07.zig").run, .input = @embedFile("input_day07.txt") },
    .{ .runFn = &@import("day08.zig").run, .input = @embedFile("input_day08.txt") },
    .{ .runFn = &@import("day09.zig").run, .input = @embedFile("input_day09.txt") },
    .{ .runFn = &@import("day10.zig").run, .input = @embedFile("input_day10.txt") },
    .{ .runFn = &@import("day11.zig").run, .input = @embedFile("input_day11.txt") },
    .{ .runFn = &@import("day12.zig").run, .input = @embedFile("input_day12.txt") },
    .{ .runFn = &@import("day13.zig").run, .input = @embedFile("input_day13.txt") },
    .{ .runFn = &@import("day14.zig").run, .input = @embedFile("input_day14.txt") },
    .{ .runFn = &@import("day15.zig").run, .input = @embedFile("input_day15.txt") },
    .{ .runFn = &@import("day16.zig").run, .input = @embedFile("input_day16.txt") },
    .{ .runFn = &@import("day17.zig").run, .input = @embedFile("input_day17.txt") },
    .{ .runFn = &@import("day18.zig").run, .input = @embedFile("input_day18.txt") },
    .{ .runFn = &@import("day19.zig").run, .input = @embedFile("input_day19.txt") },
    .{ .runFn = &@import("day20.zig").run, .input = @embedFile("input_day20.txt") },
    .{ .runFn = &@import("day21.zig").run, .input = @embedFile("input_day21.txt") },
    .{ .runFn = &@import("day22.zig").run, .input = @embedFile("input_day22.txt") },
    .{ .runFn = &@import("day23.zig").run, .input = "156794823" },
    .{ .runFn = &@import("day24.zig").run, .input = @embedFile("input_day24.txt") },
    .{ .runFn = &@import("day25.zig").run, .input = @embedFile("input_day25.txt") },
};

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: std.Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout = &stdout_file_writer.interface;

    for (alldays, 0..) |it, day| {
        const answer = try it.runFn(it.input, gpa);
        defer gpa.free(answer[0]);
        defer gpa.free(answer[1]);

        try stdout.print("Day {d:0>2}:\n", .{day + 1});
        for (answer, 0..) |ans, i| {
            const multiline = (std.mem.indexOfScalar(u8, ans, '\n') != null);
            if (multiline) {
                try stdout.print("\tPART {d}:\n{s}", .{ i + 1, ans });
            } else {
                try stdout.print("\tPART {d}: {s}\n", .{ i + 1, ans });
            }
        }
        try stdout.flush();
    }
}
