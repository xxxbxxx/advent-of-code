const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

const Vec2 = tools.Vec2;

pub const main = tools.defaultMain2("2026/day06.txt", run);

const max_lights = 2048;

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    var wires: [max_lights][4]u16 = @splat(.{ 0, 0, 0, 0 });
    var it = std.mem.tokenizeAny(u8, input, " \t\n\r");
    while (it.next()) |line| {
        var it1 = std.mem.tokenizeScalar(u8, line, '-');
        const from = try std.fmt.parseInt(u32, it1.next() orelse @panic("unsupported"), 10);
        const list = it1.next().?;
        var it2 = std.mem.tokenizeScalar(u8, list, ',');
        while (it2.next()) |num| {
            const to = try std.fmt.parseInt(u32, num, 10);
            for (&wires[from]) |*conn| {
                if (conn.* == 0) {
                    conn.* = @intCast(to);
                    break;
                }
            } else @panic("not a grid");
            for (&wires[to]) |*conn| {
                if (conn.* == 0) {
                    conn.* = @intCast(from);
                    break;
                }
            } else @panic("not a grid");
        }
    }

    // trouve les coins:
    //  et  calcule les distances aux coins.
    var distances: [max_lights]u16 = @splat(65535);
    var corners: [4]u16 = undefined;
    var center_light: u16 = undefined;
    {
        var nb_undetermined: u64 = 0;

        var i: u8 = 0;
        for (0..max_lights) |light| {
            if (wires[light][0] == 0) continue;
            nb_undetermined += 1;
            var card: u8 = 0;
            for (wires[light]) |to| card += @intFromBool(to != 0);
            assert(card >= 2 and card <= 4);
            if (card == 2) {
                corners[i] = @intCast(light);
                distances[light] = 0;
                nb_undetermined -= 1;
                i += 1;
            }
        }
        assert(i == 4);

        var dist_from_corner: u16 = 0;
        while (nb_undetermined > 0) : (dist_from_corner += 1) {
            //std.debug.print("dist_from_corner={}, nb_undetermined={}\n", .{dist_from_corner, nb_undetermined});
            for (0..max_lights) |light| {
                if (wires[light][0] == 0) continue;
                if (distances[light] <= dist_from_corner) continue;

                const is_connected = for (wires[light]) |to| {
                    if (distances[to] <= dist_from_corner) break true;
                } else false;
                if (!is_connected) continue;

                distances[light] = dist_from_corner + 1;
                center_light = @intCast(light); // la dernière trouvée sera la plus loin des coins -> le centre.
                nb_undetermined -= 1;
            }
        }
    }

    const ans1 = center_light;

    const ans2 = ans: {
        const State = struct {
            pos: [max_lights]Vec2,
            placed: [max_lights]u16,
            nb: u32,
            fn Compare(_: void, a: *@This(), b: *@This()) std.math.Order {
                return std.math.order(a.nb, b.nb);
            }
        };

        const is_example = distances[center_light] < 10;

        const first_state = try arena.create(State);
        @memset(&first_state.pos, .{ 0xFFFF, 0xFFFF });
        if (is_example) {
            first_state.pos[1] = .{ 11, 20 };
            first_state.pos[2] = .{ 10, 22 };
            first_state.pos[3] = .{ 12, 20 };
        } else {
            first_state.pos[1] = .{ 47, 30 };
            first_state.pos[2] = .{ 29, 59 };
            first_state.pos[3] = .{ 56, 35 };
        }
        first_state.placed[0..3].* = .{ 1, 2, 3 };
        first_state.nb = 3;

        var pool: std.ArrayList(*State) = try .initCapacity(gpa, 100);
        defer pool.deinit(gpa);

        var agenda: std.PriorityDequeue(*State, void, State.Compare) = .empty;
        defer agenda.deinit(gpa);
        try agenda.ensureTotalCapacity(gpa, 100);
        try agenda.push(gpa, first_state);

        while (agenda.popMax()) |state| {
            //std.debug.print("node: {d} {any}\n", .{ state.nb, state.placed[0..state.nb] });
            //for (state.placed[0..state.nb]) |l| std.debug.print("{}, ", .{state.pos[l]});
            //std.debug.print("\n", .{});

            var light_to_place: ?u16 = null;
            var best_connex: u8 = 0;
            var best_dist: u32 = 0;
            for (0..max_lights) |l| {
                if (wires[l][0] == 0) continue;
                if (state.pos[l][0] != 0xFFFF) continue;

                var connex: u8 = 0;
                for (wires[l]) |neib| connex += @intFromBool(state.pos[neib][0] != 0xFFFF);
                if (connex <= best_connex) continue;
                if (distances[l] < best_dist) continue; // on s'éloigne progressivement du centre
                light_to_place = @intCast(l);
                best_connex = connex;
                best_dist = distances[l];
            }

            if (light_to_place) |l| {
                // on calcule les positions possibles pour l: elles sont connexes à tous le voisins déjà posés
                var next_pos: [4]Vec2 = undefined;
                var first = true;
                for (wires[l]) |neib| {
                    if (neib == 0) break;

                    const neib_p = state.pos[neib];
                    if (neib_p[0] == 0xFFFF) continue;

                    if (first) {
                        first = false;
                        for (tools.Vec.cardinal4_dirs, &next_pos) |d, *p| {
                            p.* = neib_p + d;
                        }
                        //std.debug.print("      .... {any}\n", .{next_pos});
                    } else {
                        var other: [4]Vec2 = undefined;
                        for (tools.Vec.cardinal4_dirs, &other) |d, *p| p.* = neib_p + d;
                        //std.debug.print("      inter {any}\n", .{other});
                        for (&next_pos) |*p| {
                            const possible = for (other) |o| {
                                if (@reduce(.And, o == p.*)) break true;
                            } else false;
                            if (!possible) p.* = .{ 0xFFFF, 0xFFFF };
                        }
                        //std.debug.print("      .... {any}\n", .{next_pos});
                    }
                }
                assert(!first);

                //std.debug.print("  -> {d} : {any} \n", .{ l, next_pos });

                for (next_pos) |p| {
                    if (p[0] == 0xFFFF) continue;

                    const occupied = for (state.pos) |pos| {
                        if (@reduce(.And, pos == p)) break true;
                    } else false;
                    if (occupied) {
                        //std.debug.print("  X {} \n", .{p});
                        continue;
                    }

                    var new: *State = pool.pop() orelse try arena.create(State);
                    new.nb = state.nb + 1;
                    @memcpy(new.placed[0..state.nb], state.placed[0..state.nb]);
                    new.placed[state.nb] = l;
                    @memcpy(&new.pos, &state.pos);
                    new.pos[l] = p;

                    // std.debug.print("  queuing {} {} \n", .{ l, p });
                    try agenda.push(gpa, new);
                }

                try pool.append(gpa, state);
            } else {
                break :ans state.pos[2026];
            }
        }

        @panic("failed");
    };

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{d},{d}", .{ ans2[0], ans2[1] }),
    };
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_a = try run(
        \\2026-8
        \\6-9,8
        \\1-4,6
        \\5-2026,6,2
        \\9-2,4
        \\3-1
        \\8-3
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("6", res_a[0]);
    try std.testing.expectEqualStrings("12,22", res_a[1]);
}
