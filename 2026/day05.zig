const std = @import("std");
const assert = std.debug.assert;
const tools = @import("tools");

pub const main = tools.defaultMain2("2026/day05.txt", run);

const Button = union(enum) {
    append: struct { digit: u8 },
    mul: struct { digit: u8 },
    div: struct { digit: u8 },
    repl: struct { from: u8, to: u8 },
    octal: void,
    delete: void,

    fn apply(self: @This(), val: u32) u32 {
        const r = self.apply_unsafe(val);
        if (r > 9999) return val;
        return r;
    }
    fn apply_unsafe(self: @This(), val: u32) u32 {
        switch (self) {
            .delete => return val / 10,
            .append => |key| return val * 10 + key.digit,
            .div => |key| return val / key.digit,
            .mul => |key| return val * key.digit,
            .octal => {
                var v = val;
                var o: u32 = 0;
                var rank: u32 = 1;
                while (v != 0) : (v /= 8) {
                    o += (v % 8) * rank;
                    rank *= 10;
                }
                return o;
            },
            .repl => |key| {
                var v = val;
                var r: u32 = 0;
                var rank: u32 = 1;
                if (v == 0 and key.from == 0) return key.to;
                while (v != 0) : (v /= 10) {
                    const digit = v % 10;
                    r += rank * (if (digit == key.from) key.to else digit);
                    rank *= 10;
                }
                return r;
            },
        }
    }
};

pub fn run(input_raw: []const u8, arena: std.mem.Allocator, gpa: std.mem.Allocator) ![2][]const u8 {
    const panel = keys: {
        var available_keys: std.ArrayList(Button) = try .initCapacity(arena, 10);
        var input = std.mem.trim(u8, input_raw, " \t\n\r");
        while (input.len > 0) {
            if (tools.match_pattern("[{}]{}", input)) |vals| {
                input = vals[1].lit;
                switch (vals[0]) {
                    .imm => |imm| available_keys.appendAssumeCapacity(.{ .append = .{ .digit = @intCast(imm) } }),
                    .lit => |payload| {
                        if (tools.match_pattern("bksp", payload)) |_| {
                            available_keys.appendAssumeCapacity(.delete);
                        } else if (tools.match_pattern("oct", payload)) |_| {
                            available_keys.appendAssumeCapacity(.octal);
                        } else if (tools.match_pattern("*{}", payload)) |operands| {
                            available_keys.appendAssumeCapacity(.{ .mul = .{ .digit = @intCast(operands[0].imm) } });
                        } else if (tools.match_pattern("/{}", payload)) |operands| {
                            available_keys.appendAssumeCapacity(.{ .div = .{ .digit = @intCast(operands[0].imm) } });
                        } else if (tools.match_pattern("{}->{}", payload)) |operands| {
                            available_keys.appendAssumeCapacity(.{ .repl = .{ .from = @intCast(operands[0].imm), .to = @intCast(operands[1].imm) } });
                        } else @panic("unsupported");
                    },
                }
            } else break;

            input = std.mem.trim(u8, input, " \t\n\r");
        }
        //std.debug.print("panel = {any}\n", .{available_keys.items});
        break :keys available_keys.items;
    };

    var value_set: std.AutoHashMapUnmanaged(u32, void) = .empty;
    defer value_set.deinit(gpa);
    try value_set.ensureUnusedCapacity(gpa, 10000);

    try value_set.put(gpa, 0, {});
    for (panel) |key1| {
        const val1 = key1.apply(0);
        try value_set.put(gpa, val1, {});
        for (panel) |key2| {
            const val2 = key2.apply(val1);
            try value_set.put(gpa, val2, {});
            for (panel) |key3| {
                const val3 = key3.apply(val2);
                //if (value_set.get(val3) == null)    std.debug.print("{d}: {} {} {}\n", .{ val3, key1, key2, key3 });
                try value_set.put(gpa, val3, {});
            }
        }
    }

    var ans1: usize = 0;
    {
        var it = value_set.iterator();
        while (it.next()) |v| ans1 += v.key_ptr.*;
    }

    // part 2 --------------
    var new_values: std.array_hash_map.Auto(u32, void) = .empty;
    try new_values.ensureUnusedCapacity(arena, @max(4096, value_set.count()));

    var values_to_process: std.ArrayList(u32) = try .initCapacity(arena, @max(4096, value_set.count()));
    {
        var it = value_set.iterator();
        while (it.next()) |v| values_to_process.appendAssumeCapacity(v.key_ptr.*);
    }

    var nb_presses: u32 = 3;
    while (values_to_process.items.len > 0) {
        new_values.clearRetainingCapacity();
        for (values_to_process.items) |base| {
            for (panel) |key| {
                const new = key.apply(base);
                if (try value_set.fetchPut(gpa, new, {}) != null) continue;
                try new_values.put(arena, new, {});
            }
        }
        nb_presses += 1;
        //std.debug.print("new after {d} presses,  {d} (total={d}): {any}\n", .{ nb_presses, new_values.count(), value_set.count(), new_values.keys() });

        values_to_process.clearRetainingCapacity();
        try values_to_process.appendSlice(arena, new_values.keys());
    }

    var ans2: usize = 0;
    {
        var it = value_set.iterator();
        while (it.next()) |v| ans2 += v.key_ptr.*;
    }

    return [_][]const u8{
        try std.fmt.allocPrint(arena, "{}", .{ans1}),
        try std.fmt.allocPrint(arena, "{}", .{ans2}),
    };
}

test {
    var arena_alloc = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_alloc.deinit();

    const res_a = try run("[9] [*9] [/2] [1->9] [oct] [bksp]", arena_alloc.allocator(), std.testing.allocator);
    try std.testing.expectEqualStrings("4268", res_a[0]);
    try std.testing.expectEqualStrings("35332647", res_a[1]);
}
