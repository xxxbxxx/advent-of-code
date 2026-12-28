const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2024/day14.txt", run);

const Vec2 = [2]i32;

fn entropy(pos: []const Vec2, size: Vec2) f32 {
    // Diviser la surface en grille
    const grid_size = 8; // Nombre de cellules par côté
    var grid: [grid_size][grid_size]usize = @splat(@splat(0));

    // Compter les points dans chaque cellule
    var total_points: usize = 0;
    for (pos) |p| {
        const x: usize = @intFromFloat(@as(f32, @floatFromInt(p[0] * grid_size)) / @as(f32, @floatFromInt(size[0])));
        const y: usize = @intFromFloat(@as(f32, @floatFromInt(p[1] * grid_size)) / @as(f32, @floatFromInt(size[1])));
        if (x < grid_size and y < grid_size) {
            grid[y][x] += 1;
            total_points += 1;
        }
    }

    // Calculer l'entropie
    var ent: f32 = 0.0;
    const total_f: f32 = @floatFromInt(total_points);

    //std.debug.print("grid: {any}\n", .{grid});

    for (grid) |row| {
        for (row) |count| {
            if (count > 0) {
                const p: f32 = @as(f32, @floatFromInt(count)) / total_f;
                ent -= p * std.math.log(f32, 2, p);
            }
        }
    }

    // Normaliser l'entropie
    const max_entropy = std.math.log(f32, 2, @as(f32, @floatFromInt(grid_size * grid_size)));
    return if (max_entropy > 0) ent / max_entropy else 0;
}

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    const Robot = struct {
        p: Vec2,
        v: Vec2,
    };
    var robots = std.array_list.Managed(Robot).init(allocator);
    defer robots.deinit();

    var lines_it = std.mem.tokenizeAny(u8, input, "\n\r");
    while (lines_it.next()) |line| {
        if (tools.match_pattern("p={},{} v={},{}", line)) |vals| {
            try robots.append(.{
                .p = .{ @intCast(vals[0].imm), @intCast(vals[1].imm) },
                .v = .{ @intCast(vals[2].imm), @intCast(vals[3].imm) },
            });
        }
    }

    const size: [2]i32 = if (robots.items.len < 30) .{ 11, 7 } else .{ 101, 103 };

    const ans1 = ans: {
        var quads: [4]u32 = .{ 0, 0, 0, 0 };
        const t = 100;
        for (robots.items) |r| {
            const pos_at_t: Vec2 = .{
                @mod((r.p[0] + t * r.v[0]), size[0]),
                @mod((r.p[1] + t * r.v[1]), size[1]),
            };
            //std.debug.print("pos: {any}\n", .{pos_at_t});
            const qx0 = pos_at_t[0] < @divTrunc(size[0], 2);
            const qx1 = pos_at_t[0] > @divTrunc(size[0], 2);
            const qy0 = pos_at_t[1] < @divTrunc(size[1], 2);
            const qy1 = pos_at_t[1] > @divTrunc(size[1], 2);
            if ((!qx0 and !qx1) or (!qy0 and !qy1)) continue;
            quads[@as(u8, @intFromBool(qx1)) * 2 + @intFromBool(qy1)] += 1;
        }

        var ans: u64 = 1;
        for (quads) |it| ans *= it;
        break :ans ans;
    };

    const ans2: i32 = ans: {
        const pos_at_t: []Vec2 = try allocator.alloc(Vec2, robots.items.len);
        defer allocator.free(pos_at_t);

        var min: f32 = 10;
        var tmin: i32 = undefined;
        for (0..9999) |t0| {
            const t: i32 = @intCast(t0);
            for (robots.items, 0..) |r, i| {
                pos_at_t[i] = .{
                    @mod((r.p[0] + t * r.v[0]), size[0]),
                    @mod((r.p[1] + t * r.v[1]), size[1]),
                };
                //std.debug.print("pos: {any}\n", .{pos_at_t});
            }

            const e = entropy(pos_at_t, size);
            if (e < min) {
                tmin = t;
                min = e;
            }

            //std.debug.print("entropy: t={} -> {}   min: t={} -> {}    max: t={} -> {}\n", .{ t, e, tmin, min, tmax, max });
        }
        break :ans tmin;
    };

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\p=0,4 v=3,-3
        \\p=6,3 v=-1,-3
        \\p=10,3 v=-1,2
        \\p=2,0 v=2,-1
        \\p=0,0 v=1,3
        \\p=3,0 v=-2,-2
        \\p=7,6 v=-1,-3
        \\p=3,0 v=-1,-2
        \\p=9,3 v=2,3
        \\p=7,3 v=-1,2
        \\p=2,4 v=2,-3
        \\p=9,5 v=-3,-3
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("12", res_a[0]);
    try std.testing.expectEqualStrings("31", res_a[1]);
}
