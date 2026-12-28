const std = @import("std");

const with_trace = true;

const assert = std.debug.assert;
fn trace(comptime fmt: []const u8, args: anytype) void {
    if (with_trace) std.debug.print(fmt, args);
}

fn abs(x: i32) u32 {
    return if (x > 0) @as(u32, @intCast(x)) else @as(u32, @intCast(-x));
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

    const V = struct {
        x: i32,
        y: i32,
    };
    const dirs = [_]V{
        .{ .x = 0, .y = -1 },
        .{ .x = 1, .y = 0 },
        .{ .x = 0, .y = 1 },
        .{ .x = -1, .y = 0 },
    };

    var map: [1000 * 1000]u1 = @splat(0);
    var p = V{ .x = 500, .y = 500 };
    var edir: u2 = 0;

    var it = std.mem.tokenizeAny(u8, text, " ,\n");
    blk: while (it.next()) |insn| {
        var d: i32 = std.fmt.parseInt(i32, insn[1..], 10) catch unreachable;
        switch (insn[0]) {
            'L' => edir -%= 1,
            'R' => edir +%= 1,
            else => unreachable,
        }

        while (d > 0) : (d -= 1) {
            map[@as(usize, @intCast(p.x + 1000 * p.y))] = 1;
            p.x += dirs[edir].x;
            p.y += dirs[edir].y;
            if (map[@as(usize, @intCast(p.x + 1000 * p.y))] != 0) {
                try stdout.print("pos= {}  d= {}\n", .{ p, abs(p.x) + abs(p.y) });
                try stdout.flush();

                break :blk;
            }
        }
    }

    p.x -= 500;
    p.y -= 500;
    try stdout.print("pos= {}  d= {}\n", .{ p, abs(p.x) + abs(p.y) });
    try stdout.flush();

    //    return error.SolutionNotFound;
}
