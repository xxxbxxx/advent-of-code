const std = @import("std");

const with_trace = true;

const assert = std.debug.assert;
fn trace(comptime fmt: []const u8, args: anytype) void {
    if (with_trace) std.debug.print(fmt, args);
}

pub fn main() anyerror!void {
    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.fs.File.stdout().writer(&stdout_buffer);
    const stdout = &stdout_writer.interface;
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const io = std.Io.Threaded.global_single_threaded.io();

    const text = try std.Io.Dir.cwd().readFileAlloc(io, "day1.txt", allocator, .limited(1024 * 1024));
    defer allocator.free(text);

    assert(text.len % 2 == 0);
    var sum: u32 = 0;
    for (text, 0..) |c, i| {
        assert(c >= '0' and c <= '9');
        const n = c - '0';
        if (c == text[(i + text.len / 2) % text.len])
            sum += n;
    }
    try stdout.print("sum= {}\n", .{sum});
    try stdout.flush();

    //    return error.SolutionNotFound;
}
