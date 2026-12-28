const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain("2025/day05.txt", run);

const BinTree = struct {
    arena: std.heap.ArenaAllocator,
    root: ?*Node,
    const leaf: *Node = @ptrFromInt(8);
    const Node = struct { val: u64, inf: ?*Node, sup: ?*Node };
    pub fn init(gpa: std.mem.Allocator) BinTree {
        return .{ .arena = .init(gpa), .root = null };
    }
    pub fn deinit(tree: *BinTree) void {
        tree.arena.deinit();
    }

    pub fn isIncluded(tree: *const BinTree, v: u64) bool {
        var n = tree.root;
        while (n != null and n != leaf) {
            n = if (v < n.?.val) n.?.inf else n.?.sup;
        }
        return n == leaf;
    }

    pub fn add(tree: *BinTree, min: u64, max: u64) !void {
        return addInner(tree.arena.allocator(), &tree.root, min, max);
    }
    fn addInner(arena: std.mem.Allocator, node: *?*Node, min: u64, max: u64) !void {
        if (node.* == leaf) return;
        if (node.* == null) {
            const nodes = try arena.alloc(Node, 2);
            nodes[0].val = min;
            nodes[0].inf = null;
            nodes[0].sup = &nodes[1];

            nodes[1].val = max + 1;
            nodes[1].inf = leaf;
            nodes[1].sup = null;

            node.* = &nodes[0];
            return;
        }

        const n = node.*.?;

        if (n.val > max) {
            try addInner(arena, &n.inf, min, max);
        } else if (n.val <= min) {
            try addInner(arena, &n.sup, min, max);
        } else {
            if (min < n.val)
                try addInner(arena, &n.inf, min, n.val - 1);
            try addInner(arena, &n.sup, n.val, max);
        }

        // trim down obviously useless nodes
        if (n.sup != null and n.sup != leaf and n.sup.?.val == n.val) {
            n.sup = n.sup.?.sup;
        }
        if (n.sup != null and n.sup != leaf and n.sup.?.inf == n.inf) {
            n.val = n.sup.?.val;
            n.sup = n.sup.?.sup;
        }
    }

    pub fn population(tree: *const BinTree) u64 {
        return populationInner(tree.root, 0, std.math.maxInt(u64));
    }
    fn populationInner(node: ?*const Node, min: u64, max: u64) u64 {
        assert(min <= max);
        if (node == null) return 0;
        if (node == leaf) return 1 + max - min;

        const n = node.?;
        //std.debug.print("pop inner: node={}, {}, {}\n", .{ n.val, min, max });
        const left: u64 = if (n.val > min) populationInner(n.inf, min, n.val - 1) else 0;
        const right: u64 = if (n.val <= max) populationInner(n.sup, n.val, max) else 0;
        return left + right;
    }

    fn print(node: ?*const Node, indent: u32) void {
        std.debug.print("{s}", .{"                                                                          "[0..indent]});
        if (node == null) {
            std.debug.print("out\n", .{});
            return;
        }
        if (node == leaf) {
            std.debug.print("in\n", .{});
            return;
        }
        std.debug.print("{}\n", .{node.?.val});
        print(node.?.inf, indent + 2);
        print(node.?.sup, indent + 2);
    }
    test "BinTree" {
        var ranges: BinTree = .init(std.testing.allocator);
        defer ranges.deinit();

        const expect = std.testing.expect;
        try expect(!ranges.isIncluded(0));
        try expect(!ranges.isIncluded(5));
        try expect(!ranges.isIncluded(10));
        try expect(0 == ranges.population());

        try ranges.add(11, 20);
        //BinTree.print(ranges.root, 0);
        try expect(!ranges.isIncluded(0));
        try expect(!ranges.isIncluded(5));
        try expect(!ranges.isIncluded(10));
        try expect(10 == ranges.population());

        try ranges.add(0, 4);
        //BinTree.print(ranges.root, 0);
        try expect(ranges.isIncluded(0));
        try expect(!ranges.isIncluded(5));
        try expect(!ranges.isIncluded(10));
        try expect(15 == ranges.population());

        try ranges.add(5, 6);
        //BinTree.print(ranges.root, 0);
        try expect(ranges.isIncluded(0));
        try expect(ranges.isIncluded(5));
        try expect(!ranges.isIncluded(10));
        try expect(17 == ranges.population());

        try ranges.add(3, 13);
        //BinTree.print(ranges.root, 0);
        try expect(ranges.isIncluded(0));
        try expect(ranges.isIncluded(5));
        try expect(ranges.isIncluded(10));
        try expect(21 == ranges.population());

        try expect(!ranges.isIncluded(21));
    }
};

pub fn run(input: []const u8, allocator: std.mem.Allocator) ![2][]const u8 {
    //var arena_alloc = std.heap.ArenaAllocator.init(allocator);
    //defer arena_alloc.deinit();
    //const arena = arena_alloc.allocator();

    var values: std.ArrayList(u64) = .empty;
    defer values.deinit(allocator);

    var ranges: BinTree = .init(allocator);
    defer ranges.deinit();

    {
        var it = std.mem.tokenizeAny(u8, input, "\n\r");
        while (it.next()) |line| {
            if (tools.match_pattern("{}-{}", line)) |vals| {
                try ranges.add(@intCast(vals[0].imm), @intCast(vals[1].imm));
            } else if (tools.match_pattern("{}", line)) |vals| {
                try values.append(allocator, @intCast(vals[0].imm));
            }
        }
    }

    //std.mem.sortUnstable(u32, left.items, {}, std.sort.asc(u32));
    //BinTree.print(ranges.root, 0);

    const ans1 = ans: {
        var ans: u32 = 0;
        for (values.items) |v| ans += @intFromBool(ranges.isIncluded(v));
        break :ans ans;
    };

    const ans2: u64 = ranges.population();

    return [_][]const u8{
        try std.fmt.allocPrint(allocator, "{}", .{ans1}),
        try std.fmt.allocPrint(allocator, "{}", .{ans2}),
    };
}

test {
    const res_a = try run(
        \\3-5
        \\10-14
        \\16-20
        \\12-18
        \\
        \\1
        \\5
        \\8
        \\11
        \\17
        \\32
    , std.testing.allocator);
    defer std.testing.allocator.free(res_a[0]);
    defer std.testing.allocator.free(res_a[1]);
    try std.testing.expectEqualStrings("3", res_a[0]);
    try std.testing.expectEqualStrings("14", res_a[1]);
}
