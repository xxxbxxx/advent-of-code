const std = @import("std");

const with_trace = true;

const assert = std.debug.assert;
fn trace(comptime fmt: []const u8, args: anytype) void {
    if (with_trace) std.debug.print(fmt, args);
}

fn compute_uncompressed_len(text: []const u8) usize {
    var out: usize = 0;
    var in: usize = 0;
    while (in < text.len) : (in += 1) {
        const c = text[in];
        if (c == '(') {
            const end = blk: {
                var e = in;
                while (e < text.len) : (e += 1) {
                    if (text[e] == ')') break :blk e;
                }
                unreachable;
            };
            const x = blk: {
                var e = in;
                while (e < text.len) : (e += 1) {
                    if (text[e] == 'x') break :blk e;
                }
                unreachable;
            };

            const pattern_start = end + 1;
            const pattern_len = std.fmt.parseInt(u32, text[in + 1 .. x], 10) catch unreachable;
            const pattern_repeat = std.fmt.parseInt(u32, text[x + 1 .. end], 10) catch unreachable;

            out += pattern_repeat * compute_uncompressed_len(text[pattern_start .. pattern_start + pattern_len]);
            in = end + pattern_len;
        } else {
            if (c != ' ' and c != '\t' and c != '\n') {
                out += 1;
            }
        }
    }
    return out;
}

pub fn main() anyerror!void {
    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.fs.File.stdout().writer(&stdout_buffer);
    const stdout = &stdout_writer.interface;

    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    const io = std.Io.Threaded.global_single_threaded.io();

    const text = try std.Io.Dir.cwd().readFileAlloc(io, "day9.txt", allocator, .limited(1024 * 1024));
    defer allocator.free(text);

    const count = compute_uncompressed_len(text);

    try stdout.print("answer='{}'\n", .{count});
    try stdout.flush();
}
