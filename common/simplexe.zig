// cf https://fr.wikipedia.org/wiki/Algorithme_du_simplexe
// https://www.phpsimplex.com/fr/theorie_methode_simplexe.htm
// pour suivre, cf: https://www.pmcalculators.com/simplex-method-calculator/

const std = @import("std");
const assert = std.debug.assert;
const print = std.debug.print;

const EPS = 0.0000001;
const dbg_trace = false;

pub const SimplexError = error{Unbounded};

/// minimise objectif x0*k0+x1*k1...
/// sous contrainte x0,x1...>= 0
/// et b0 = x0*a00+x1*a01+...
///    b1 = x0*a10+x1*a11+...
pub fn solveSimplexe(gpa: std.mem.Allocator, objectives_coefs: []const f64, constaints_coefs: []const f64, constaints_vals: []const f64, solution: []f64) !?f64 {
    assert(objectives_coefs.len * constaints_vals.len == constaints_coefs.len);
    assert(solution.len == objectives_coefs.len);

    var arena_alloc: std.heap.ArenaAllocator = .init(gpa);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    const nb_vars = objectives_coefs.len;
    const nb_constraints = constaints_vals.len;

    // ajoute les varaibles artificielles
    const table_values = try arena.alloc(f64, nb_constraints * (nb_vars + nb_constraints + 1));
    const table = try arena.alloc([]f64, nb_constraints);
    for (table, 0..) |*line, row| {
        line.* = table_values[row * (nb_vars + nb_constraints + 1) .. (row + 1) * (nb_vars + nb_constraints + 1)];
    }

    for (table, 0..) |line, row| {
        line[0] = constaints_vals[row];
        @memcpy(line[1 .. 1 + nb_vars], constaints_coefs[row * nb_vars .. (row + 1) * nb_vars]);
        // le simplexe exige b >= 0 : on inverse la ligne si besoin (l'égalité reste équivalente)
        if (line[0] < 0) {
            for (line[0 .. 1 + nb_vars]) |*v| v.* = -v.*;
        }
        @memset(line[1 + nb_vars ..][0..nb_constraints], 0);
        line[1 + nb_vars + row] = 1;
    }
    const costs = try arena.alloc(f64, nb_vars + nb_constraints);
    @memset(costs[0..nb_vars], 0);
    @memset(costs[nb_vars..], 1);

    const basis = try arena.alloc(usize, nb_constraints);
    for (basis, nb_vars..) |*it, idx| it.* = idx;

    const indicators = try arena.alloc(f64, 1 + nb_vars + nb_constraints);

    if (dbg_trace) {
        print(
            \\init:
            \\costs={any}
            \\table={any}
            \\basis={any}
            \\
        , .{ costs, table, basis });
    }

    const phase1cost = phase1: while (true) {
        // Phase 1 ne peut pas être non bornée : son objectif est une somme de variables
        // artificielles bornée inférieurement par 0.
        const res = try simplexeStep(costs, table, basis, indicators);
        if (res) |z| break :phase1 z;

        if (dbg_trace) {
            print(
                \\table={any}
                \\basis={any}
                \\
            , .{ table, basis });
        }
    };

    if (@abs(phase1cost) > EPS) return null; // pas de sol

    // enlève les variables artificielles encore dans la base (forcément à 0, cas dégénéré).
    // On ne peut pas juste supprimer la ligne : c'est une vraie contrainte. On pivote sur n'importe
    // quelle variable d'origine de coef non nul (la ligne vaut 0 donc la base reste réalisable).
    // Si toute la ligne est nulle sur les variables d'origine, la contrainte est redondante -> on la retire.
    for (table, basis, 0..) |line, *b, row| {
        if (b.* < nb_vars) continue; // c'est une variable artificielle
        if (@abs(line[0]) >= EPS) return null; // pas de solution
        for (line[1 .. 1 + nb_vars], 1..) |v, col| {
            if (@abs(v) > EPS) {
                pivotOn(table, basis, row, col);
                break;
            }
        }
    }
    const basis2, const table2 = blk: {
        var new_row: usize = 0;
        for (table, basis) |line, b| {
            if (b >= nb_vars) continue; // ligne redondante
            table[new_row] = line;
            basis[new_row] = b;
            new_row += 1;
        }
        break :blk .{ basis[0..new_row], table[0..new_row] };
    };

    // phase2: utilise la solution valide ainsi trouvée comme base pour initialiser le vrai simplex qu'on veut.
    for (table2) |*line| {
        line.* = line.*[0 .. nb_vars + 1];
    }

    @memset(solution, 0);
    for (basis2, table2) |b, line| solution[b] = line[0];
    assert(checkValid(constaints_coefs, constaints_vals, solution));

    const costs2 = costs[0..nb_vars];
    for (costs2, objectives_coefs) |*c, o| c.* = o;

    const indicators2 = indicators[0 .. nb_vars + 1];

    if (dbg_trace) {
        print(
            \\Phase2:
            \\costs={any}
            \\table={any}
            \\basis={any}
            \\
        , .{ costs2, table2, basis2 });
    }

    while (true) {
        if (try simplexeStep(costs2, table2, basis2, indicators2)) |z| {
            @memset(solution, 0);
            for (basis2, table2) |b, line| solution[b] = line[0];
            assert(checkValid(constaints_coefs, constaints_vals, solution));
            return z;
        }

        if (dbg_trace) {
            print(
                \\table={any}
                \\basis={any}
                \\
            , .{ table, basis });
        }
    }
}

const max_int_vars = 32;
const Bound = struct { lo: i32 = 0, hi: i32 = std.math.maxInt(i32) };
const Bounds = [max_int_vars]Bound;

/// Branch and bound : minimise objectif en entiers >= 0, sous contraintes d'égalité.
pub fn solveSimplexeInt(gpa: std.mem.Allocator, objectives_coefs: []const i32, constaints_coefs: []const i32, constaints_vals: []const i32, solution: []u32) !?i32 {
    assert(objectives_coefs.len <= max_int_vars);

    const objectives_coefs_float = try gpa.alloc(f64, objectives_coefs.len);
    defer gpa.free(objectives_coefs_float);
    const constaints_coefs_float = try gpa.alloc(f64, constaints_coefs.len);
    defer gpa.free(constaints_coefs_float);
    const constaints_vals_float = try gpa.alloc(f64, constaints_vals.len);
    defer gpa.free(constaints_vals_float);

    for (objectives_coefs, objectives_coefs_float) |i, *f| f.* = @floatFromInt(i);
    for (constaints_coefs, constaints_coefs_float) |i, *f| f.* = @floatFromInt(i);
    for (constaints_vals, constaints_vals_float) |i, *f| f.* = @floatFromInt(i);

    var best_so_far: ?f64 = null;
    const best_solution_so_far = try gpa.alloc(f64, solution.len);
    defer gpa.free(best_solution_so_far);

    try solveSimplexeIntInner(gpa, objectives_coefs_float, constaints_coefs_float, constaints_vals_float, @splat(.{}), &best_so_far, best_solution_so_far);
    if (best_so_far == null) return null;
    for (best_solution_so_far, solution) |f, *i| i.* = @intFromFloat(@round(f));
    return @intFromFloat(@round(best_so_far.?));
}

/// Résout la relaxation linéaire avec les bornes `bounds` (exprimées par des variables d'écart),
/// puis branche sur une variable fractionnaire : x <= floor ou x >= ceil.
/// `best_solution` n'est écrite que lorsqu'une solution entière meilleure que `best_so_far` est trouvée.
fn solveSimplexeIntInner(gpa: std.mem.Allocator, objectives_coefs: []const f64, constaints_coefs: []const f64, constaints_vals: []const f64, bounds: Bounds, best_so_far: *?f64, best_solution_so_far: []f64) !void {
    const nb_vars = objectives_coefs.len;
    const nb_constraints = constaints_vals.len;

    // une contrainte + une variable d'écart par borne active
    var nb_extra: usize = 0;
    for (bounds[0..nb_vars]) |b| {
        if (b.lo > b.hi) return; // infaisable
        if (b.lo > 0) nb_extra += 1;
        if (b.hi != std.math.maxInt(i32)) nb_extra += 1;
    }
    const tot_vars = nb_vars + nb_extra;
    const tot_constraints = nb_constraints + nb_extra;

    var arena_alloc: std.heap.ArenaAllocator = .init(gpa);
    defer arena_alloc.deinit();
    const arena = arena_alloc.allocator();

    const objs = try arena.alloc(f64, tot_vars);
    @memcpy(objs[0..nb_vars], objectives_coefs);
    @memset(objs[nb_vars..], 0);

    const coefs = try arena.alloc(f64, tot_constraints * tot_vars);
    const vals = try arena.alloc(f64, tot_constraints);
    @memset(coefs, 0);
    for (0..nb_constraints) |row| {
        @memcpy(coefs[row * tot_vars ..][0..nb_vars], constaints_coefs[row * nb_vars ..][0..nb_vars]);
        vals[row] = constaints_vals[row];
    }
    var row = nb_constraints;
    for (bounds[0..nb_vars], 0..) |b, idx| {
        if (b.lo > 0) { // x - s = lo
            coefs[row * tot_vars + idx] = 1;
            coefs[row * tot_vars + nb_vars + (row - nb_constraints)] = -1;
            vals[row] = @floatFromInt(b.lo);
            row += 1;
        }
        if (b.hi != std.math.maxInt(i32)) { // x + s = hi
            coefs[row * tot_vars + idx] = 1;
            coefs[row * tot_vars + nb_vars + (row - nb_constraints)] = 1;
            vals[row] = @floatFromInt(b.hi);
            row += 1;
        }
    }
    assert(row == tot_constraints);

    const lp_sol = try arena.alloc(f64, tot_vars);
    const cost = try solveSimplexe(gpa, objs, coefs, vals, lp_sol) orelse return;

    if (dbg_trace) {
        print("B&B node: cost={d} sol={any}\n", .{ cost, lp_sol[0..nb_vars] });
    }

    // élagage : le coût LP est une borne inférieure ; l'objectif est entier aux points entiers
    if (best_so_far.*) |bsf| {
        if (@ceil(cost - EPS) >= bsf) return;
    }

    // cherche une variable pas entière sur laquelle brancher
    var float_idx: ?usize = null;
    for (lp_sol[0..nb_vars], 0..) |sol, idx| {
        if (@abs(sol - @round(sol)) >= EPS) {
            float_idx = idx;
            break;
        }
    }

    if (float_idx == null) {
        if (dbg_trace) {
            print("int solution: {d} = {any}\n", .{ cost, lp_sol[0..nb_vars] });
        }
        assert(checkValid(constaints_coefs, constaints_vals, lp_sol[0..nb_vars]));
        best_so_far.* = cost;
        for (best_solution_so_far, lp_sol[0..nb_vars]) |*s, v| s.* = @round(v);
        return;
    }

    const idx = float_idx.?;
    const sol = lp_sol[idx];

    var b_floor = bounds;
    b_floor[idx].hi = @intFromFloat(@floor(sol));
    try solveSimplexeIntInner(gpa, objectives_coefs, constaints_coefs, constaints_vals, b_floor, best_so_far, best_solution_so_far);

    var b_ceil = bounds;
    b_ceil[idx].lo = @intFromFloat(@ceil(sol));
    try solveSimplexeIntInner(gpa, objectives_coefs, constaints_coefs, constaints_vals, b_ceil, best_so_far, best_solution_so_far);
}

fn simplexeStep(costs: []const f64, table: []const []f64, basis: []usize, indicator: []f64) SimplexError!?f64 {
    for (indicator, 0..) |*z, col| {
        var sum: f64 = 0;
        for (table, basis) |line, b| sum += costs[b] * line[col];
        z.* = sum - (if (col >= 1) costs[col - 1] else 0);
    }
    if (dbg_trace) {
        print("step: Z = {any}\n", .{indicator});
    }

    // Choix de la colonne entrante : règle de Dantzig (plus grand indicateur).
    const entering_col = 1 + std.mem.findMax(f64, indicator[1..]);
    if (indicator[entering_col] <= EPS) return indicator[0];

    // Choix de la ligne sortante : plus petit ratio, départagé par Bland (plus petit
    // indice de base) pour éviter le cyclage sur les problèmes dégénérés.
    var best_row: ?usize = null;
    var best_ratio: f64 = std.math.floatMax(f64);
    for (table, 0..) |line, row| {
        if (line[entering_col] <= EPS) continue;
        const ratio = line[0] / line[entering_col];
        if (ratio < best_ratio - EPS or
            (ratio < best_ratio + EPS and best_row != null and basis[row] < basis[best_row.?]))
        {
            best_row = row;
            best_ratio = ratio;
        }
    }
    const leaving_row = best_row orelse return error.Unbounded;

    pivotOn(table, basis, leaving_row, entering_col);

    return null;
}

fn pivotOn(table: []const []f64, basis: []usize, leaving_row: usize, entering_col: usize) void {
    const pivot_line = table[leaving_row];
    const pivot = pivot_line[entering_col];
    if (dbg_trace) {
        print("\npivot: [{}][{}] = {}\n", .{ leaving_row, entering_col, pivot });
    }

    for (pivot_line) |*a| {
        a.* /= pivot;
    }
    for (table, 0..) |line, row| {
        if (row == leaving_row) continue;
        const ref = line[entering_col];
        for (line, 0..) |*val, col| {
            val.* -= ref * pivot_line[col];
        }
    }

    basis[leaving_row] = entering_col - 1;
}

fn checkValid(constaints_coefs: []const f64, constaints_vals: []const f64, solution: []const f64) bool {
    var good = true;
    for (solution) |sol| good = good and sol >= -EPS;
    if (!good) return false;
    for (constaints_vals, 0..) |val, idx| {
        var sum: f64 = 0;
        const line = constaints_coefs[idx * solution.len .. (idx + 1) * solution.len];
        for (solution, line) |sol, k| sum += k * sol;
        if (@abs(sum - val) > EPS) {
            //print("bad sol: {any} * {any} = {} != {}\n", .{ solution, line, sum, val });
            return false;
        }
    }
    return true;
}

fn checkValidInt(gpa: std.mem.Allocator, constaints_coefs: []const i32, constaints_vals: []const i32, solution: []const u32) bool {
    _ = gpa;
    for (constaints_vals, 0..) |val, idx| {
        var sum: i64 = 0;
        const line = constaints_coefs[idx * solution.len .. (idx + 1) * solution.len];
        for (solution, line) |sol, k| sum += k * @as(i64, sol);
        if (@abs(sum - val) > 0) {
            print("bad sol: {any} * {any} = {} != {}\n", .{ solution, line, sum, val });
            return false;
        }
    }
    return true;
}

test "example0" {
    const constaints_coefs: []const i32 = &.{
        0, 0, 0, 0, 1, 1, //
        0, 1, 0, 0, 0, 1, //
        0, 0, 1, 1, 1, 0, //
        1, 1, 0, 1, 0, 0, //
    };
    const constaints_vals: []const i32 = &.{ 3, 5, 4, 7 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const cost = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(10, cost.?);
}

test "example1" {
    const constaints_coefs: []const i32 = &.{ 1, 0, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 0, 1, 1, 1, 1, 0, 0, 1, 1, 0, 1, 0, 1 };
    const constaints_vals: []const i32 = &.{ 7, 5, 12, 7, 2 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const cost = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(12, cost.?);
}

test "example2" {
    const constaints_coefs: []const i32 = &.{ 1, 1, 1, 0, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 0, 0, 0, 1, 0 };
    const constaints_vals: []const i32 = &.{ 10, 11, 11, 5, 10, 5 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const cost = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(11, cost.?);
}

test "un" {
    const constaints_coefs: []const i32 = &.{ 0, 1, 0, 1, 0, 0, 1, 1, 1, 0, 0, 0, 0, 0, 1, 1, 0, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 1, 0, 1, 1, 1, 1, 0, 0, 1, 1, 0, 1, 0, 0, 1, 0, 0, 1, 1, 0, 0, 0, 0, 1, 1, 0, 0, 1, 0, 0, 1, 1, 1, 1, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1, 0, 0, 0, 0, 1, 0 };
    const constaints_vals: []const i32 = &.{ 34, 38, 37, 53, 64, 18, 40, 47, 57, 23 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const cost = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(77, cost.?);
}

test "deux" {
    const constaints_coefs: []const i32 = &.{ 1, 1, 1, 1, 0, 0, 1, 0, 1, 1, 1, 1, 1, 0, 0, 1, 0, 0, 1, 0, 1, 1, 1, 1, 1, 0, 1, 1, 0, 0, 1, 1, 1, 0, 1 };
    const constaints_vals: []const i32 = &.{ 34, 30, 18, 29, 46, 5, 30 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const cost = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(46, cost.?);
}

test "trois" {
    const constaints_coefs: []const i32 = &.{
        0, 1, 0, 0, 1, 1, //
        1, 0, 1, 0, 0, 1, //
        0, 1, 0, 1, 1, 1, //
        1, 0, 1, 1, 0, 0, //
        0, 0, 0, 0, 1, 1, //
        1, 1, 0, 1, 0, 0, //
    };
    const constaints_vals: []const i32 = &.{ 44, 25, 63, 29, 33, 40 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const cost = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(73, cost.?);
}
test "quatre" {
    const constaints_coefs: []const i32 = &.{
        1, 0, 1, 1, 0, 0, 0, //
        1, 0, 1, 1, 1, 1, 1, //
        0, 0, 1, 1, 0, 1, 0, //
        1, 1, 1, 0, 0, 0, 0, //
        0, 1, 0, 1, 0, 1, 1, //
    };
    const constaints_vals: []const i32 = &.{ 29, 62, 39, 28, 57 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const constaints_coefs_float: []const f64 = &.{
        1, 0, 1, 1, 0, 0, 0, //
        1, 0, 1, 1, 1, 1, 1, //
        0, 0, 1, 1, 0, 1, 0, //
        1, 1, 1, 0, 0, 0, 0, //
        0, 1, 0, 1, 0, 1, 1, //
    };
    const constaints_vals_float: []const f64 = &.{ 29, 62, 39, 28, 57 };
    const objectives_coefs_float: []const f64 = &.{ 1, 1, 1, 1, 1, 1, 1 };
    var solution_float: [objectives_coefs.len]f64 = undefined;

    const cost = try solveSimplexe(std.testing.allocator, objectives_coefs_float, constaints_coefs_float, constaints_vals_float, &solution_float);
    try std.testing.expect(checkValid(constaints_coefs_float, constaints_vals_float, &solution_float));
    try std.testing.expectEqual(73.5, cost.?);
    const costInt = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(74, costInt.?);
}

test "cinq" {
    const constaints_coefs: []const i32 = &.{ 1, 1, 1, 1, 1, 1, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1, 0, 0, 1, 0, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 0, 0, 1, 1, 1, 0, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 0, 1, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 0, 1, 0, 1, 1, 1 };
    const constaints_vals: []const i32 = &.{ 81, 65, 69, 56, 44, 72, 39, 33, 63, 58 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1, 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const costInt = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(95, costInt.?);
}

test "six" {
    const objectives_coefs = [_]i32{ 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const constaints_coefs = [_]i32{
        0, 1, 0, 1, 0, 1, 1, 0, 0, 0, 1, 1, 0, // 234
        0, 1, 1, 0, 0, 1, 1, 0, 1, 1, 0, 0, 0, // 68
        1, 0, 0, 1, 0, 0, 1, 0, 1, 1, 0, 1, 0, // 67
        0, 1, 0, 1, 0, 1, 0, 0, 1, 1, 1, 1, 0, // 267
        0, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 1, 1, // 70
        0, 0, 0, 0, 0, 1, 0, 1, 0, 1, 1, 1, 1, // 239
        0, 0, 1, 1, 0, 1, 0, 1, 1, 1, 1, 1, 1, // 278
        0, 1, 0, 1, 1, 1, 0, 1, 0, 0, 1, 0, 1, // 236
        0, 1, 1, 0, 1, 0, 0, 0, 1, 1, 1, 1, 0, // 297
        1, 0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1, // 233
    };
    const constaints_vals = [_]i32{ 234, 68, 67, 267, 70, 239, 278, 236, 297, 233 };

    const objectives_coefs_float = [_]f64{ 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 };
    var solution_float: [objectives_coefs_float.len]f64 = undefined;

    const pinned_constaints_coefs = constaints_coefs ++ [_]f64{
        0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, // 15
        0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, // 6
        0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, // 19
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, // 199
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, // 16
        0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, // 20
    };
    const pinned_constaints_vals = constaints_vals ++ [_]f64{ 15, 6, 19, 199, 16, 20 };

    const cost = try solveSimplexe(std.testing.allocator, &objectives_coefs_float, &pinned_constaints_coefs, &pinned_constaints_vals, &solution_float);
    try std.testing.expect(checkValid(&pinned_constaints_coefs, &pinned_constaints_vals, &solution_float));
    try std.testing.expectEqual(313, cost.?);

    const costInt = try solveSimplexeInt(std.testing.allocator, &objectives_coefs, &constaints_coefs, &constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, &constaints_coefs, &constaints_vals, &solution));
    try std.testing.expectEqual(313, costInt.?);
}

test "sept" {
    const constaints_coefs: []const i32 = &.{ 1, 1, 1, 0, 1, 1, 0, 0, 0, 1, 0, 0, 1, 1, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 1, 0, 1, 1, 1, 1, 1, 0, 1, 0, 1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 1, 0, 0, 1, 1, 1, 0, 1, 0, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 1, 0, 1, 0, 1, 1, 1, 0, 0, 0, 0, 1, 0, 0, 1, 0, 1, 1, 1, 0, 0, 0, 1, 0, 0, 1, 1, 0 };
    const constaints_vals: []const i32 = &.{ 96, 61, 54, 102, 80, 57, 67, 62, 61, 84 };
    const objectives_coefs: []const i32 = &.{ 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 };
    var solution: [objectives_coefs.len]u32 = undefined;

    const costInt = try solveSimplexeInt(std.testing.allocator, objectives_coefs, constaints_coefs, constaints_vals, &solution);
    try std.testing.expect(checkValidInt(std.testing.allocator, constaints_coefs, constaints_vals, &solution));
    try std.testing.expectEqual(143, costInt.?);
}
