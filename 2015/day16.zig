const std = @import("std");

const with_trace = true;

const assert = std.debug.assert;
fn trace(comptime fmt: []const u8, args: anytype) void {
    if (with_trace) std.debug.print(fmt, args);
}

const Attribs = enum(u8) {
    children,
    cats,
    samoyeds,
    pomeranians,
    akitas,
    vizslas,
    goldfish,
    trees,
    cars,
    perfumes,

    const asString = comptime blk: {
        var names: [@memberCount(Attribs)][]const u8 = @splat("");
        for (names, 0..) |*n, i| {
            n.* = @memberName(Attribs, i);
        }
        break :blk names;
    };
};
const Aunt = struct {
    name: []const u8,
    att: [@memberCount(Attribs)]?u32,
};

fn parse_line(line: []const u8) Aunt {
    // Sue 279: perfumes: 9, cars: 8, vizslas: 2
    var aunt = Aunt{ .name = undefined, .att = @splat(null) };

    var slice = line;
    var sep = std.mem.indexOf(u8, slice, ": ");
    aunt.name = slice[0..sep.?];
    slice = slice[sep.? + 2 ..];

    while (slice.len > 0) {
        sep = std.mem.indexOf(u8, slice, ": ");
        const atrribute = slice[0..sep.?];
        slice = slice[sep.? + 2 ..];

        sep = std.mem.indexOf(u8, slice, ", ");
        const value = if (sep) |s| slice[0..s] else slice;
        slice = if (sep) |s| slice[s + 2 ..] else slice[0..0];

        var found = false;
        for (aunt.att, 0..) |*att, i| {
            if (std.mem.eql(u8, atrribute, Attribs.asString[i])) {
                found = true;
                att.* = std.fmt.parseInt(u32, value, 10) catch unreachable;
            }
        }
        assert(found);
    }

    return aunt;
}

pub fn main() anyerror!void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const io = std.Io.Threaded.global_single_threaded.io();

    const text = try std.Io.Dir.cwd().readFileAlloc(io, "day16.txt", allocator, .limited(1024 * 1024));

    var clues: [@memberCount(Attribs)]u32 = undefined;
    clues[@backingInt(Attribs.children)] = 3;
    clues[@backingInt(Attribs.cats)] = 7;
    clues[@backingInt(Attribs.samoyeds)] = 2;
    clues[@backingInt(Attribs.pomeranians)] = 3;
    clues[@backingInt(Attribs.akitas)] = 0;
    clues[@backingInt(Attribs.vizslas)] = 0;
    clues[@backingInt(Attribs.goldfish)] = 5;
    clues[@backingInt(Attribs.trees)] = 3;
    clues[@backingInt(Attribs.cars)] = 2;
    clues[@backingInt(Attribs.perfumes)] = 1;

    var it = std.mem.tokenizeScalar(u8, text, '\n');
    var combi: u32 = 1;
    while (it.next()) |line| {
        const aunt = parse_line(line);

        var ok = true;
        for (aunt.att, 0..) |att, i| {
            const e = @as(Attribs, @fromBackingInt(i));
            if (att) |a| {
                ok = ok and switch (e) {
                    .cats, .trees => (a > clues[i]),
                    .pomeranians, .goldfish => (a < clues[i]),
                    else => (a == clues[i]),
                };
            }
        }
        if (ok)
            trace("{}\n", aunt);
    }

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.fs.File.stdout().writer(&stdout_buffer);
    const out = &stdout_writer.interface;

    try out.print("pass = {} \n", text.len);
    try out.flush();

    //    return error.SolutionNotFound;
}
