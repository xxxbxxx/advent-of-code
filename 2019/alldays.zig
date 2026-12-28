const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const std_options: std.Options = .{
    .networking = false,
};

const RunFn = *const fn (input: []const u8, allocator: std.mem.Allocator) tools.RunError![2][]const u8;

// it.runFn = @import(name);  -> marche pas. doit être un string litteral

const alldays = [_]struct { runFn: RunFn, input: []const u8 }{
    .{ .runFn = &@import("day01.zig").run, .input = @embedFile("day01.txt") },
    .{ .runFn = &@import("day02.zig").run, .input = @embedFile("day02.txt") },
    .{ .runFn = &@import("day03.zig").run, .input = @embedFile("day03.txt") },
    .{ .runFn = &@import("day04.zig").run, .input = "" },
    .{ .runFn = &@import("day05.zig").run, .input = @embedFile("day05.txt") },
    .{ .runFn = &@import("day06.zig").run, .input = @embedFile("day06.txt") },
    .{ .runFn = &@import("day07.zig").run, .input = @embedFile("day07.txt") },
    .{ .runFn = &@import("day08.zig").run, .input = @embedFile("day08.txt") },
    .{ .runFn = &@import("day09.zig").run, .input = @embedFile("day09.txt") },
    .{ .runFn = &@import("day10.zig").run, .input = @embedFile("day10.txt") },
    .{ .runFn = &@import("day11.zig").run, .input = @embedFile("day11.txt") },
    .{ .runFn = &@import("day12.zig").run, .input = "" },
    .{ .runFn = &@import("day13.zig").run, .input = @embedFile("day13.txt") },
    .{ .runFn = &@import("day14.zig").run, .input = @embedFile("day14.txt") },
    .{ .runFn = &@import("day15.zig").run, .input = @embedFile("day15.txt") },
    .{ .runFn = &@import("day16.zig").run, .input = @embedFile("day16.txt") },
    .{ .runFn = &@import("day17.zig").run, .input = @embedFile("day17.txt") },
    .{ .runFn = &@import("day18.zig").run, .input = @embedFile("day18.txt") },
    .{ .runFn = &@import("day19.zig").run, .input = @embedFile("day19.txt") },
    .{ .runFn = &@import("day20.zig").run, .input = @embedFile("day20.txt") },
    .{ .runFn = &@import("day21.zig").run, .input = @embedFile("day21.txt") },
    .{ .runFn = &@import("day22.zig").run, .input = @embedFile("day22.txt") },
    .{ .runFn = &@import("day23.zig").run, .input = @embedFile("day23.txt") },
    .{ .runFn = &@import("day24.zig").run, .input = "" },
    .{ .runFn = &@import("day25.zig").run, .input = @embedFile("day25.txt") },
};

pub fn main() !void {
    var debug_allocator: std.heap.DebugAllocator(.{}) = .init;
    defer _ = debug_allocator.deinit();
    const gpa = debug_allocator.allocator();

    const io = std.Io.Threaded.global_single_threaded.io();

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
