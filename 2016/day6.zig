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

    const text = try std.Io.Dir.cwd().readFileAlloc(io, "day6.txt", allocator, .limited(1024 * 1024));
    defer allocator.free(text);

    var counts: [8][26]u16 = @splat(@splat(0));
    {
        var it = std.mem.tokenizeScalar(u8, text, '\n');
        while (it.next()) |line_full| {
            const line = std.mem.trim(u8, line_full, " \n\r\t");
            if (line.len == 0)
                continue;
            for (line, 0..) |c, i| {
                counts[i][c - 'a'] += 1;
            }
        }
    }

    var word: [8]u8 = undefined;
    for (counts, 0..) |col, i| {
        var best: u32 = 999;
        for (col, 0..) |count, c| {
            //trace("'{c}'={}\n", .{ @intCast(u8, c) + 'a', count });
            if (count > 0 and count < best) {
                best = count;
                word[i] = @as(u8, @intCast(c)) + 'a';
            }
        }
    }

    try stdout.print("answer='{}'\n", .{&word});
    try stdout.flush();

    //    return error.SolutionNotFound;
}
