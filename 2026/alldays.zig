const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");
const tracy = tools.tracy;

pub const std_options: std.Options = .{
    .networking = false,
};

const RunFn = *const fn (input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) tools.RunError![2][]const u8;

// @import(name);  -> marche pas. doit être un "string litteral"

const alldays = [_]struct { runFn: RunFn, input: []const u8 }{
    .{ .runFn = &@import("day01.zig").run, .input = @embedFile("day01.txt") },
    .{ .runFn = &@import("day02.zig").run, .input = @embedFile("day02.txt") },
    .{ .runFn = &@import("day03.zig").run, .input = @embedFile("day03.txt") },
    .{ .runFn = &@import("day04.zig").run, .input = @embedFile("day04.txt") },
    .{ .runFn = &@import("day05.zig").run, .input = @embedFile("day05.txt") },
    .{ .runFn = &@import("day06.zig").run, .input = @embedFile("day06.txt") },
    .{ .runFn = &@import("day07.zig").run, .input = @embedFile("day07.txt") },
    .{ .runFn = &@import("day08.zig").run, .input = @embedFile("day08.txt") },
    .{ .runFn = &@import("day09.zig").run, .input = @embedFile("day09.txt") },
    .{ .runFn = &@import("day10.zig").run, .input = @embedFile("day10.txt") },
    .{ .runFn = &@import("day11.zig").run, .input = @embedFile("day11.txt") },
    .{ .runFn = &@import("day12.zig").run, .input = @embedFile("day12.txt") },
};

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
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: std.Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout = &stdout_file_writer.interface;

    for (alldays, 0..) |it, day| {
        var arena_alloc = std.heap.ArenaAllocator.init(gpa);
        defer arena_alloc.deinit();

        var buf: [50]u8 = undefined;
        const day_name = try std.fmt.bufPrintSentinel(&buf, "Day {d:0>2}", .{day + 1}, 0);
        const zone = tracy.traceEx(@src(), .{ .name = day_name });
        defer zone.end();

        const answer = try it.runFn(it.input, arena_alloc.allocator(), gpa);

        try stdout.print("{s}:\n", .{day_name});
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
