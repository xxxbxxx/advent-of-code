const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day11.txt", run);

const Pred = union(enum) {
    none: void,
    lt: i64,
    gt: i64,
};
const Op = union(enum) {
    add: i64,
    sub: i64,
};
const Insn = struct {
    op: Op,
    pred: Pred,
};

const Range = struct { min: i64, max: i64 };
const full_range: Range = .{ .min = std.math.minInt(i64), .max = std.math.maxInt(i64) };
//const full_range: Range = .{ .min = std.math.minInt(i32), .max = std.math.maxInt(i32) };

const Node = union(enum) {
    node: struct { val: i64, left: *Node, right: *Node },
    leaf: struct { count: u64 },
};

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    var insns: std.ArrayList(Insn) = .empty;
    defer insns.deinit(gpa);

    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            const insn: Insn = i: {
                if (tools.match_pattern("acc = acc + {} if acc < {}", line)) |vals| {
                    break :i .{ .op = .{ .add = vals[0].imm }, .pred = .{ .lt = vals[1].imm } };
                } else if (tools.match_pattern("acc = acc + {} if acc > {}", line)) |vals| {
                    break :i .{ .op = .{ .add = vals[0].imm }, .pred = .{ .gt = vals[1].imm } };
                } else if (tools.match_pattern("acc = acc + {}", line)) |vals| {
                    break :i .{ .op = .{ .add = vals[0].imm }, .pred = .none };
                } else if (tools.match_pattern("acc = {} - acc if acc < {}", line)) |vals| {
                    break :i .{ .op = .{ .sub = vals[0].imm }, .pred = .{ .lt = vals[1].imm } };
                } else if (tools.match_pattern("acc = {} - acc if acc > {}", line)) |vals| {
                    break :i .{ .op = .{ .sub = vals[0].imm }, .pred = .{ .gt = vals[1].imm } };
                } else if (tools.match_pattern("acc = {} - acc", line)) |vals| {
                    break :i .{ .op = .{ .sub = vals[0].imm }, .pred = .none };
                }
                std.debug.print("line = '{s}'\n", .{line});
                @panic("unsupported");
            };
            try insns.append(gpa, insn);
        }
    }
    const ans1 = ans: {
        var acc: i64 = 2026;
        next_insn: for (insns.items) |insn| {
            switch (insn.pred) {
                .none => {},
                .lt => |v| if (acc >= v) continue :next_insn,
                .gt => |v| if (acc <= v) continue :next_insn,
            }
            switch (insn.op) {
                .add => |v| acc += v,
                .sub => |v| acc = v - acc,
            }
        }
        break :ans acc;
    };

    const ans2 = ans: {
        var tree_arena = std.heap.ArenaAllocator.init(gpa);
        defer tree_arena.deinit();
        var root = tree_arena.allocator().create(Node) catch @panic("OOM");
        root.* = .{ .leaf = .{ .count = 1 } };

        //var ranges : [2]std.ArrayList(Rle) = .{ .empty,  .empty};
        //try ranges[0].append(gpa, .{.len= std.math.maxInt(u64), .count = 1});
        //var pingpong: u8 = 0;

        for (insns.items, 0..) |insn, insn_idx| {
            _ = insn_idx;
            //std.debug.print("[{}/{}]-> {}\n", .{ insn_idx, insns.items.len, insn });

            var next_tree_arena = std.heap.ArenaAllocator.init(gpa);
            const next = next_tree_arena.allocator().create(Node) catch @panic("OOM");
            next.* = .{ .leaf = .{ .count = 0 } };

            update_bintree(insn, full_range, root.*, next, next_tree_arena.allocator());
            tree_arena.deinit();
            tree_arena = next_tree_arena;

            //  print_tree(full_range, next.*, 0);

            root = next;
        }
        break :ans getCount(root.*, 2026);
    };

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{}", .{ans2}),
    };
}

fn addRange(root: *Node, cur: Range, range_to_add: Range, count_to_add: u64, arena: std.mem.Allocator) void {
    //std.debug.print("addRange={} {}\n", .{ cur, range_to_add });

    assert(range_to_add.min <= range_to_add.max);
    assert(range_to_add.min >= cur.min and range_to_add.max <= cur.max);

    switch (root.*) {
        .leaf => |leaf| {
            const cnt = leaf.count;

            if (cur.min < range_to_add.min) {
                const left = arena.create(Node) catch @panic("OOM");
                const right = arena.create(Node) catch @panic("OOM");
                left.* = .{ .leaf = .{ .count = cnt } };
                right.* = .{ .leaf = .{ .count = cnt } };
                root.* = .{ .node = .{
                    .left = left,
                    .right = right,
                    .val = range_to_add.min,
                } };
                //std.debug.print("   padleft={}\n", .{root.node.val});

                return addRange(right, .{ .min = range_to_add.min, .max = cur.max }, range_to_add, count_to_add, arena);
            }
            if (cur.max > range_to_add.max) {
                const left = arena.create(Node) catch @panic("OOM");
                const right = arena.create(Node) catch @panic("OOM");
                left.* = .{ .leaf = .{ .count = cnt } };
                right.* = .{ .leaf = .{ .count = cnt } };
                root.* = .{ .node = .{
                    .left = left,
                    .right = right,
                    .val = range_to_add.max + 1,
                } };

                //std.debug.print("   padright={}\n", .{root.node.val});

                return addRange(left, .{ .min = cur.min, .max = range_to_add.max }, range_to_add, count_to_add, arena);
            }

            assert(cur.min == range_to_add.min and cur.max == range_to_add.max);
            root.leaf.count = cnt + count_to_add;
        },
        .node => |*node| {
            assert(node.val >= cur.min and node.val <= cur.max);
            const left: Range = .{ .min = cur.min, .max = node.val - 1 };
            const left_add: Range = .{ .min = range_to_add.min, .max = @min(range_to_add.max, node.val - 1) };
            if (left_add.min <= left_add.max)
                addRange(node.left, left, left_add, count_to_add, arena);

            const right: Range = .{ .min = node.val, .max = cur.max };
            const right_add: Range = .{ .min = @max(range_to_add.min, node.val), .max = range_to_add.max };
            if (right_add.min <= right_add.max)
                addRange(node.right, right, right_add, count_to_add, arena);

            return;
        },
    }
}

fn apply_insn_to_range(insn: Insn, from: Range) [2]?Range {
    var apply: ?Range = null;
    var pass: ?Range = null;
    switch (insn.pred) {
        .none => {
            apply = from;
        },
        .lt => |v| {
            const r1: Range = .{ .min = from.min, .max = @min(from.max, v -| 1) };
            const r2: Range = .{ .min = @max(from.min, v), .max = from.max };
            if (r1.min <= r1.max) apply = r1;
            if (r2.min <= r2.max) pass = r2;
        },
        .gt => |v| {
            const r1: Range = .{ .min = from.min, .max = @min(from.max, v) };
            const r2: Range = .{ .min = @max(from.min, v +| 1), .max = from.max };
            if (r1.min <= r1.max) pass = r1;
            if (r2.min <= r2.max) apply = r2;
        },
    }

    if (apply) |r| {
        const to: Range = switch (insn.op) {
            .add => |v| .{ .min = r.min +| v, .max = r.max +| v },
            .sub => |v| .{ .min = v -| r.max, .max = v -| r.min },
        };
        apply = if (to.min <= to.max) to else null;
    }

    if (apply) |r| {
        apply = .{ .min = @max(full_range.min, r.min), .max = @min(full_range.max, r.max) };
        if (apply.?.min > apply.?.max) apply = null;
    }
    if (pass) |r| {
        pass = .{ .min = @max(full_range.min, r.min), .max = @min(full_range.max, r.max) };
        if (pass.?.min > pass.?.max) pass = null;
    }

    return .{ pass, apply };
}

fn print_tree(cur: Range, root: Node, depth: u8) void {
    const prefix = "                                                                                                                            "[0..depth];

    switch (root) {
        .leaf => |leaf| {
            std.debug.print("{s} {}={}\n", .{ prefix, cur, leaf.count });
        },
        .node => |node| {
            std.debug.print("{s}-{}\n", .{ prefix, node.val });
            assert(cur.max >= node.val);
            assert(cur.min < node.val);
            const left: Range = .{ .min = cur.min, .max = node.val - 1 };
            const right: Range = .{ .min = node.val, .max = cur.max };
            print_tree(left, node.left.*, depth + 1);
            print_tree(right, node.right.*, depth + 1);
        },
    }
}

fn getCount(root: Node, val: i64) u64 {
    switch (root) {
        .leaf => |leaf| {
            return leaf.count;
        },
        .node => |node| {
            if (val < node.val) return getCount(node.left.*, val);
            return getCount(node.right.*, val);
        },
    }
}

fn update_bintree(insn: Insn, cur: Range, root: Node, new_root: *Node, arena: std.mem.Allocator) void {
    switch (root) {
        .leaf => |leaf| {
            const cnt = leaf.count;

            //std.debug.print("leaf range {} = {}\n", .{ cur, cnt });
            const r1, const r2 = apply_insn_to_range(insn, cur);

            // std.debug.print("=== adding range 1 {?}\n", .{r1});
            if (r1) |r| addRange(new_root, full_range, r, cnt, arena);
            //  std.debug.print("=== adding range 2 {?}\n", .{r2});
            if (r2) |r| addRange(new_root, full_range, r, cnt, arena);
        },
        .node => |node| {
            //assert(node.val >= cur.min and node.val < cur.max);
            const left: Range = .{ .min = cur.min, .max = node.val - 1 };
            const right: Range = .{ .min = node.val, .max = cur.max };
            update_bintree(insn, left, node.left.*, new_root, arena);
            update_bintree(insn, right, node.right.*, new_root, arena);
        },
    }
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();
    const res_a = try run(
        \\acc = acc + 48 if acc < 460
        \\acc = 1538 - acc
        \\acc = 2109 - acc if acc > 1055
        \\acc = acc + 513
        \\acc = acc + -8 if acc > 1554
        \\acc = 3937 - acc
        \\acc = 4773 - acc if acc > 2385
        \\acc = acc + 1 if acc > 2380
        \\acc = 4765 - acc if acc < 2382
        \\acc = acc + -1 if acc < 2384
        \\acc = 4769 - acc if acc < 2385
        \\acc = acc + -359
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("3545", res_a[0]);
    try std.testing.expectEqualStrings("40", res_a[1]);
}
