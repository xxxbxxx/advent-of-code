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

    const text = try std.Io.Dir.cwd().readFileAlloc(io, "day2.txt", allocator, .limited(1024 * 1024));
    defer allocator.free(text);

    var sum1: u32 = 0;
    var sum2: u32 = 0;
    var it = std.mem.splitScalar(u8, text, '\n');
    while (it.next()) |line| {
        var linevals: [100]u32 = undefined;
        var len: u32 = 0;
        var min: ?u32 = null;
        var max: ?u32 = null;
        var it2 = std.mem.tokenizeAny(u8, std.mem.trim(u8, line, " \n\t\r"), " \t");
        while (it2.next()) |field| {
            const val = try std.fmt.parseInt(u32, field, 10);
            linevals[len] = val;
            len += 1;
            min = if (min == null or val < min.?) val else min;
            max = if (max == null or val > max.?) val else max;
        }
        if (len == 0) continue;
        if (max != null and min != null)
            sum1 += (max.? - min.?);
        sum2 += blk: {
            for (linevals[0..len], 0..) |v1, i| {
                for (linevals[0..len], 0..) |v2, j| {
                    if (i != j and v2 % v1 == 0)
                        break :blk v2 / v1;
                }
            }
            unreachable;
        };
    }
    try stdout.print("sum_minmax={}\nsumdiv={}\n", .{ sum1, sum2 });
    try stdout.flush();

    //    return error.SolutionNotFound;
}
