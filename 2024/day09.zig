const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day09.txt", run);

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const ans1 = ans: {
        var disk_ids = std.array_list.Managed(u16).init(allocator);
        defer disk_ids.deinit();
        try disk_ids.ensureTotalCapacity(input.len * 9);

        const GAP: u16 = 65535;
        for (input, 0..) |digit, idx| {
            if (digit < '0' or digit > '9') continue;
            const is_gap = idx & 1 != 0;
            const len = digit - '0';
            @memset(try disk_ids.addManyAsSlice(len), if (is_gap) GAP else @intCast(idx / 2));
        }

        var i: usize = 0;
        var j: usize = disk_ids.items.len - 1;
        while (i < j) {
            if (disk_ids.items[i] == GAP) {
                if (disk_ids.items[j] == GAP) {
                    j -= 1;
                } else {
                    disk_ids.items[i] = disk_ids.items[j];
                    j -= 1;
                    i += 1;
                }
            } else {
                i += 1;
            }
        }
        disk_ids.shrinkRetainingCapacity(j + 1);

        var crc: u64 = 0;
        for (disk_ids.items, 0..) |id, idx| {
            if (id == GAP) continue;
            crc += id * idx;
        }
        break :ans crc;
    };

    const ans2 = ans: {
        const Span = struct { id: u16, len: u8 };

        var files = std.array_list.Managed(Span).init(allocator);
        defer files.deinit();
        try files.ensureTotalCapacity(input.len);

        const GAP: u16 = 65535;
        for (input, 0..) |digit, idx| {
            if (digit < '0' or digit > '9') continue;
            const is_gap = idx & 1 != 0;
            const len = digit - '0';
            if (len == 0) continue;
            if (is_gap and files.items[files.items.len - 1].id == GAP) {
                files.items[files.items.len - 1].len += len;
            } else {
                files.appendAssumeCapacity(.{ .id = if (is_gap) GAP else @intCast(idx / 2), .len = len });
            }
        }
        // std.debug.print("initial disk {any}\n ", .{files.items});

        {
            var j: usize = files.items.len - 1;
            while (j > 0) : (j -= 1) {
                if (files.items[j].id == GAP) {
                    continue;
                }

                //   std.debug.print("moving {}: ", .{files.items[j]});

                var i: usize = 0;
                while (i < j) : (i += 1) {
                    if (files.items[i].id != GAP) continue;
                    if (files.items[i].len < files.items[j].len) continue;

                    const leftover = files.items[i].len - files.items[j].len;
                    files.items[i] = files.items[j];
                    files.items[j].id = GAP;
                    if (leftover > 0) {
                        if (files.items[i + 1].id == GAP) {
                            files.items[i + 1].len += leftover;
                        } else {
                            try files.insert(i + 1, .{ .id = GAP, .len = leftover });
                            j += 1;
                        }
                    }
                    break;
                }

                // for (files.items) |file| {
                //     for (0..file.len) |_| {
                //         std.debug.print("{c}", .{@as(u8, if (file.id == GAP) '.' else @intCast('0' + file.id))});
                //     }
                // }
                // std.debug.print("\n", .{});
                //std.debug.print("disk {any}\n", .{files.items});
            }
        }

        //for (files.items) |file| {
        //    for (0..file.len) |_| {
        //        std.debug.print("{c}", .{@as(u8, if (file.id == GAP) '.' else @intCast('0' + file.id))});
        //    }
        //}
        //std.debug.print("\n", .{});

        var crc: u64 = 0;
        var idx: usize = 0;
        for (files.items) |file| {
            if (file.id != GAP) {
                for (0..file.len) |i|
                    crc += file.id * (idx + i);
            }
            idx += file.len;
        }
        break :ans crc;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\2333133121414131402
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("1928", res_a[0]);
    try std.testing.expectEqualStrings("2858", res_a[1]);
}
