const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day09.txt", run);

pub fn run(input: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    var init_pcb: Board = undefined;
    init_pcb.init(std.mem.trim(u8, input, " \t"));
    init_pcb.check();
    // init_pcb.print();

    const ans1 = ans: {
        _ = init_pcb.completeBoard();
        // init_pcb.print();
        break :ans init_pcb.computePrice();
    };

    const ans2 = ans: {
        const BFS = tools.BestFirstSearch(SearchState, void);
        var bfs: BFS = .init(gpa);
        defer bfs.deinit();

        // pour éviter de copier les boards, on les garde dans une arena.
        // mais on les libère jamais -> gaspillage... mais bon ça va. ~150Mo
        var boards_arena = std.heap.ArenaAllocator.init(gpa);
        defer boards_arena.deinit();
        const boards = boards_arena.allocator();

        const first_board = try boards.create(Board);
        first_board.* = init_pcb;

        try bfs.insert(.{ .rating = 200 * 200, .cost = 0, .state = .{ .board = first_board }, .trace = {} });
        var best_rating: i32 = 200 * 200;
        while (bfs.pop()) |node| {
            if (node.rating < best_rating) {
                //node.state.print();
                // std.debug.print("missing: {}  ({}, {})\n", .{ node.rating, bfs.agenda.count(), bfs.visited.count() });
                best_rating = node.rating;
            }

            var pcb = node.state.board.*;
            const nb_missing, const first_mising, const made_loop = pcb.completeBoard();
            if (made_loop <= 1 and nb_missing == 0) {
                // made_loop == 0 dans l'xemple 2 ou tout est ppres rempli, mais sinon c'est forcment une boucle vu la construction
                //   pcb.print();
                break :ans pcb.computePrice();
            } else if (made_loop > 0) {
                // pcb.print();
                continue; // ya déjà une boucle, en faire une autre dans les cases libres ne set ) rien.
            }

            assert(pcb.grid[first_mising.?].shape == .@"░");
            const x = first_mising.? % Board.stride;
            const y = first_mising.? / Board.stride;
            const up = if (y > 0) pcb.grid[(y - 1) * Board.stride + x].shape else .@"╳";
            const down = if (y + 1 < pcb.height) pcb.grid[(y + 1) * Board.stride + x].shape else .@"╳";
            const left = if (x > 0) pcb.grid[y * Board.stride + x - 1].shape else .@"╳";
            const right = if (x + 1 < pcb.width) pcb.grid[y * Board.stride + x + 1].shape else .@"╳";

            const can_block_up = (up == .@"░" or up == .@"╳" or up == .@"━" or up == .@"┛" or up == .@"┗");
            const can_block_down = (down == .@"░" or down == .@"╳" or down == .@"━" or down == .@"┓" or down == .@"┏");
            const can_block_left = (left == .@"░" or left == .@"╳" or left == .@"┃" or left == .@"┓" or left == .@"┛");
            const can_block_right = (right == .@"░" or right == .@"╳" or right == .@"┃" or right == .@"┏" or right == .@"┗");

            const can_connect_up = (up == .@"░" or up == .@"┃" or up == .@"┏" or up == .@"┓");
            const can_connect_down = (down == .@"░" or down == .@"┃" or down == .@"┗" or down == .@"┛");
            const can_connect_left = (left == .@"░" or left == .@"━" or left == .@"┏" or left == .@"┗");
            const can_connect_right = (right == .@"░" or right == .@"━" or right == .@"┛" or right == .@"┓");

            for ([_]Shape{ .@"━", .@"┃", .@"┏", .@"┓", .@"┗", .@"┛" }) |sq| {
                const possible = switch (sq) {
                    .@"┃" => can_connect_up and can_connect_down and can_block_left and can_block_right,
                    .@"━" => can_connect_right and can_connect_left and can_block_up and can_block_down,
                    .@"┏" => can_connect_right and can_connect_down and can_block_left and can_block_up,
                    .@"┓" => can_connect_left and can_connect_down and can_block_up and can_block_right,
                    .@"┗" => can_connect_up and can_connect_right and can_block_left and can_block_down,
                    .@"┛" => can_connect_up and can_connect_left and can_block_down and can_block_right,
                    else => unreachable,
                };

                if (!possible) continue;
                const new = try boards.create(Board);
                new.* = pcb;
                const closed_loop = new.connect(first_mising.?, sq);
                assert(!closed_loop); // en pratique c'est toujours la complétion qui finalise le chemin

                try bfs.insert(.{
                    .rating = @intCast(node.cost + nb_missing),
                    .cost = node.cost + 1,
                    .state = .{ .board = new },
                    .trace = {},
                });
            }
        }
        @panic("not found");
    };

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{}", .{ans2}),
    };
}

const Shape = enum(u3) {
    @"░",
    @"╳",
    @"━",
    @"┃",
    @"┏",
    @"┓",
    @"┗",
    @"┛",
};
const Square = bitpack struct(u16) {
    shape: Shape,
    tag: u13,
};

const Board = struct {
    const stride = 150;
    const untagged: u13 = ~@as(u13, 0);
    grid: [150 * 150]Square,
    tag_parents: [1 << 13]u13, // union-find des tags: tag_parents[t] == t si t est une racine
    hash: u64, // hash incrémental des shapes: XOR des mix par case, indépendant de l'ordre des mutations
    nb_tags: u16,
    width: u8,
    height: u8,

    fn init(board: *Board, input: []const u8) void {
        const width = std.mem.findScalar(u8, input, '\n') orelse @panic("unsupported");
        const height = @divCeil(input.len, (width + 1));
        assert(stride >= width and board.grid.len >= width * height);
        board.width = @intCast(width);
        board.height = @intCast(height);

        var tag: u13 = 0;
        for (0..height) |y| {
            for (board.grid[y * stride ..][0..width], input[y * (width + 1) ..][0..width]) |*out, in| {
                out.shape = switch (in) {
                    '|' => .@"┃",
                    '-' => .@"━",
                    'F' => .@"┏",
                    '7' => .@"┓",
                    'L' => .@"┗",
                    'J' => .@"┛",
                    '.' => .@"░",
                    '#' => .@"╳",
                    else => @panic("unsupported"),
                };
                if (in != '#' and in != '.') {
                    out.tag = tag;
                    board.tag_parents[tag] = tag;
                    tag += 1;
                } else {
                    out.tag = untagged;
                }
            }
        }

        board.nb_tags = tag;

        // hash initial des shapes (cases actives uniquement)
        var h: u64 = 0;
        for (0..height) |y| {
            for (board.grid[y * stride ..][0..width], 0..) |sq, x| {
                h ^= cellHash(y * stride + x, sq.shape);
            }
        }
        board.hash = h;

        var dirty = true;
        while (dirty) {
            dirty = false;

            for (0..height) |y| {
                for (board.grid[y * stride ..][0..width], 0..) |*sq, x| {
                    if (sq.shape == .@"░" or sq.shape == .@"╳")
                        continue;
                    const prev = sq.tag;
                    _ = board.connect(y * stride + x, sq.shape);
                    dirty = dirty or prev != sq.tag;
                }
            }
        }
    }

    fn print(b: *const Board) void {
        std.debug.print("Board with {} groups:\n", .{b.nb_tags});

        for (0..b.height) |y| {
            for (b.grid[y * stride ..][0..b.width]) |sq| {
                std.debug.print("{s}", .{@tagName(sq.shape)});
            }
            if (false) {
                std.debug.print("    ", .{});
                for (b.grid[y * stride ..][0..b.width]) |sq| {
                    if (sq.tag == untagged) {
                        std.debug.print("   ", .{});
                    } else {
                        std.debug.print("{d:2} ", .{sq.tag});
                    }
                }
            }
            std.debug.print("\n", .{});
        }
    }

    fn check(board: *const Board) void {
        for (board.grid, 0..) |sq, idx| {
            const x = idx % stride;
            const y = idx / stride;
            if (x >= board.width) continue;
            if (y >= board.height) break;

            const up = if (y > 0) board.grid[(y - 1) * stride + x].shape else .@"╳";
            const down = if (y + 1 < board.height) board.grid[(y + 1) * stride + x].shape else .@"╳";
            const left = if (x > 0) board.grid[y * stride + x - 1].shape else .@"╳";
            const right = if (x + 1 < board.width) board.grid[y * stride + x + 1].shape else .@"╳";

            const possible = switch (sq.shape) {
                .@"┃" => (up == .@"░" or up == .@"┃" or up == .@"┏" or up == .@"┓") and (down == .@"░" or down == .@"┃" or down == .@"┗" or down == .@"┛"),
                .@"━" => (right == .@"░" or right == .@"━" or right == .@"┛" or right == .@"┓") and (left == .@"░" or left == .@"━" or left == .@"┏" or left == .@"┗"),
                .@"┏" => (right == .@"░" or right == .@"━" or right == .@"┛" or right == .@"┓") and (down == .@"░" or down == .@"┃" or down == .@"┗" or down == .@"┛"),
                .@"┓" => (left == .@"░" or left == .@"━" or left == .@"┏" or left == .@"┗") and (down == .@"░" or down == .@"┃" or down == .@"┗" or down == .@"┛"),
                .@"┗" => (up == .@"░" or up == .@"┃" or up == .@"┏" or up == .@"┓") and (right == .@"░" or right == .@"━" or right == .@"┛" or right == .@"┓"),
                .@"┛" => (up == .@"░" or up == .@"┃" or up == .@"┏" or up == .@"┓") and (left == .@"░" or left == .@"━" or left == .@"┏" or left == .@"┗"),
                else => continue,
            };

            assert(possible);
        }
    }

    fn computePrice(b: *const Board) u64 {
        check(b);
        var price: u64 = 0;
        for (0..b.height) |y| {
            for (b.grid[y * stride ..][0..b.width], 0..) |sq, x| {
                const cost: usize = switch (sq.shape) {
                    .@"┃" => 2,
                    .@"━" => 3,
                    .@"┏" => 5,
                    .@"┓" => 7,
                    .@"┗" => 11,
                    .@"┛" => 13,
                    else => 0,
                };

                price += cost * (1 + y + 1000 * x);
            }
        }
        return price;
    }

    fn completeBoard(b: *Board) struct { usize, ?usize, usize } {
        var made_loops: usize = 0;
        var missing_square: ?usize = undefined;
        var nb_missing: usize = undefined;
        var dirty = true;
        while (dirty) {
            dirty = false;
            missing_square = null;
            nb_missing = 0;
            for (0..b.height) |y| {
                for (b.grid[y * stride ..][0..b.width], 0..) |*sq, x| {
                    if (sq.shape != .@"░") continue;

                    const up = if (y > 0) b.grid[(y - 1) * stride + x].shape else .@"╳";
                    const down = if (y + 1 < b.height) b.grid[(y + 1) * stride + x].shape else .@"╳";
                    const left = if (x > 0) b.grid[y * stride + x - 1].shape else .@"╳";
                    const right = if (x + 1 < b.width) b.grid[y * stride + x + 1].shape else .@"╳";

                    const block_up = (up == .@"╳" or up == .@"━" or up == .@"┛" or up == .@"┗");
                    const block_down = (down == .@"╳" or down == .@"━" or down == .@"┓" or down == .@"┏");
                    const block_left = (left == .@"╳" or left == .@"┃" or left == .@"┓" or left == .@"┛");
                    const block_right = (right == .@"╳" or right == .@"┃" or right == .@"┏" or right == .@"┗");

                    const connect_up = (up == .@"┃" or up == .@"┏" or up == .@"┓");
                    const connect_down = (down == .@"┃" or down == .@"┗" or down == .@"┛");
                    const connect_left = (left == .@"━" or left == .@"┏" or left == .@"┗");
                    const connect_right = (right == .@"━" or right == .@"┛" or right == .@"┓");

                    const cu = connect_up or (block_left and block_right) or (block_left and block_down) or (block_right and block_down);
                    const cd = connect_down or (block_left and block_right) or (block_left and block_up) or (block_right and block_up);
                    const cl = connect_left or (block_up and block_down) or (block_up and block_right) or (block_down and block_right);
                    const cr = connect_right or (block_up and block_down) or (block_up and block_left) or (block_down and block_left);

                    //const cnt_block = @as(u8, @intFromBool(block_up)) + @intFromBool(block_down) + @intFromBool(block_left) + @intFromBool(block_right);

                    var new: ?Shape = null;
                    if (cu and cd) new = .@"┃";
                    if (cl and cr) new = .@"━";
                    if (cu and cl) new = .@"┛";
                    if (cu and cr) new = .@"┗";
                    if (cd and cl) new = .@"┓";
                    if (cd and cr) new = .@"┏";
                    //if (cnt_block > 2) new = '#';

                    if (new) |n| {
                        if (sq.shape != n) {
                            dirty = true;
                            made_loops += @intFromBool(b.connect(y * stride + x, n));
                        }
                    } else {
                        nb_missing += 1;
                        if (nb_missing == 1)
                            missing_square = y * stride + x;
                    }
                }
            }
        }
        //check(b);

        return .{ nb_missing, missing_square, made_loops };
    }

    fn find(b: *Board, tag: u13) u13 {
        if (tag == untagged) return untagged;
        var root = tag;
        while (b.tag_parents[root] != root) root = b.tag_parents[root];

        // optim: au passage compresse l'arbre en rattachant directement la racine.
        var t = tag;
        while (t != root) {
            const next: u13 = b.tag_parents[t];
            b.tag_parents[t] = root;
            t = next;
        }

        return root;
    }

    fn connect(b: *Board, idx: usize, new: Shape) bool {
        const old_shape = b.grid[idx].shape;
        assert(old_shape == .@"░" or old_shape == new);
        b.grid[idx].shape = new;
        if (old_shape != new) b.hash ^= cellHash(idx, old_shape) ^ cellHash(idx, new);
        const oldtag1, const oldtag2 = switch (new) {
            .@"┃" => .{ b.grid[idx - stride].tag, b.grid[idx + stride].tag },
            .@"━" => .{ b.grid[idx - 1].tag, b.grid[idx + 1].tag },
            .@"┛" => .{ b.grid[idx - stride].tag, b.grid[idx - 1].tag },
            .@"┗" => .{ b.grid[idx - stride].tag, b.grid[idx + 1].tag },
            .@"┓" => .{ b.grid[idx + stride].tag, b.grid[idx - 1].tag },
            .@"┏" => .{ b.grid[idx + stride].tag, b.grid[idx + 1].tag },
            else => unreachable,
        };

        const root0 = b.find(b.grid[idx].tag);
        const root1 = b.find(oldtag1);
        const root2 = b.find(oldtag2);
        const made_loop = root1 != untagged and root1 == root2;

        const newroot: u13 = @min(root1, root2, root0);
        if (newroot == untagged) {
            // les trois sont libres: nouveau composant
            const t: u13 = @intCast(b.nb_tags);
            b.nb_tags += 1;
            b.tag_parents[t] = t;
            b.grid[idx].tag = t;
            return false;
        }

        // on rattache tous les tags à la plus petite racine
        if (root0 != untagged) b.tag_parents[root0] = newroot;
        if (root1 != untagged) b.tag_parents[root1] = newroot;
        if (root2 != untagged) b.tag_parents[root2] = newroot;
        b.grid[idx].tag = newroot;
        return made_loop;
    }
};

fn cellHash(idx: usize, shape: Shape) u64 {
    var h = (@as(u64, idx) +% 0x9E3779B97F4A7C15) *% 0xBF58476D1CE4E5B9;
    h ^= @as(u64, @backingInt(shape)) *% 0x94D049BB133111EB;
    h ^= h >> 27;
    h *%= 0x2545F4914F6CDD1D;
    h ^= h >> 31;
    return h;
}

const SearchState = struct {
    board: *const Board,

    pub const HashCtx = struct {
        pub fn hash(_: @This(), s: SearchState) u64 {
            return s.board.hash;
        }
        pub fn eql(_: @This(), a: SearchState, b: SearchState) bool {
            if (a.board.hash != b.board.hash) return false;
            const A = a.board;
            const B = b.board;
            assert(A.width == B.width and A.height == B.height);
            for (0..A.height) |y| {
                for (A.grid[y * Board.stride ..][0..A.width], B.grid[y * Board.stride ..][0..B.width]) |sa, sb| {
                    if (sa.shape != sb.shape) return false;
                }
            }
            return true;
        }
    };
};

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_a = try run(
        \\F-7#..
        \\......
        \\F...F.
        \\L..7..
        \\......
        \\...#..
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("290521", res_a[0]);
    try std.testing.expectEqualStrings("662985", res_a[1]);

    const res_b = try run(
        \\F-7
        \\|#|
        \\L-J
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("50104", res_b[0]);
    try std.testing.expectEqualStrings("50104", res_b[1]);

    const res_c = try run(
        \\..........
        \\.|.F..|...
        \\..|....-..
        \\...L.F-..J
        \\L...#...-.
        \\.....-...|
        \\..7#L..|..
        \\|.........
        \\..||..-.-.
        \\..........
    , arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("1853455", res_c[0]);
    try std.testing.expectEqualStrings("2663193", res_c[1]);
}
