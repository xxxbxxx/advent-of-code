const std = @import("std");

const with_trace = false;

const assert = std.debug.assert;
fn trace(comptime fmt: []const u8, args: anytype) void {
    if (with_trace) std.debug.print(fmt, args);
}

pub fn main() anyerror!void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.fs.File.stdout().writer(&stdout_buffer);
    const stdout = &stdout_writer.interface;

    const io = std.Io.Threaded.global_single_threaded.io();

    const text = try std.Io.Dir.cwd().readFileAlloc(io, "day1.txt", allocator, .limited(1024 * 1024));

    var floor: i32 = 0;
    for (text, 0..) |c, i| {
        if (c == '(') floor += 1;
        if (c == ')') floor -= 1;
        if (floor == -1) {
            try stdout.print("{}\n", i + 1);
            try stdout.flush();
            break;
        }
    }

    try stdout.print("{}\n", floor);
    try stdout.flush();

    //    return error.SolutionNotFound;
}
