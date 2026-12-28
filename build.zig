const std = @import("std");
const Step = std.Build.Step;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const tracy = b.option([]const u8, "tracy", "Enable Tracy integration. Supply path to Tracy source");
    const exe_options = b.addOptions();
    exe_options.addOption(bool, "enable_tracy", tracy != null);

    const Problem = struct {
        year: []const u8,
        day: []const u8,
    };
    const problems = [_]Problem{
        //.{ .year = "2026", .day = "day01" },
        .{ .year = "2026", .day = "alldays" }, // alldays in one exe
        .{ .year = "2025", .day = "alldays" }, // alldays in one exe
        .{ .year = "2024", .day = "alldays" }, // alldays in one exe
        .{ .year = "2023", .day = "alldays" }, // alldays in one exe
        //.{ .year = "2022", .day = "alldays" }, // alldays in one exe
        .{ .year = "2021", .day = "alldays" }, // alldays in one exe
        .{ .year = "2020", .day = "alldays" }, // alldays in one exe

        //.{ .year = "2019", .day = "day25" },
        // ....
        //.{ .year = "2019", .day = "day01" },
        .{ .year = "2019", .day = "alldays" }, // alldays in one exe

        .{ .year = "2018", .day = "day25" },
        .{ .year = "2018", .day = "day24" },
        .{ .year = "2018", .day = "day23" },
        .{ .year = "2018", .day = "day22" },
        .{ .year = "2018", .day = "day21_comptime" },
        .{ .year = "2018", .day = "day21_nocomptime" },
        .{ .year = "2018", .day = "day20" },
        .{ .year = "2018", .day = "day19" },
        .{ .year = "2018", .day = "day18" },
        .{ .year = "2018", .day = "day17" },
        .{ .year = "2018", .day = "day16" },
        .{ .year = "2018", .day = "day15" },
        .{ .year = "2018", .day = "day14" },
        .{ .year = "2018", .day = "day13" },
        .{ .year = "2018", .day = "day12" },
        .{ .year = "2018", .day = "day11" },
        .{ .year = "2018", .day = "day10" },
        .{ .year = "2018", .day = "day09" },
        .{ .year = "2018", .day = "day08" },
        .{ .year = "2018", .day = "day07" },
        .{ .year = "2018", .day = "day06" },
        .{ .year = "2018", .day = "day05" },
        .{ .year = "2018", .day = "day04" },
        .{ .year = "2018", .day = "day03" },
        .{ .year = "2018", .day = "day02" },
        .{ .year = "2018", .day = "day01" },

        .{ .year = "synacor", .day = "main" },
    };
    const years = [_][]const u8{ "2018", "2019", "2020", "2021", "2022", "2023", "2024", "2025", "2026", "synacor" };

    const run_step = b.step("run", "Run all the days");
    var runyear_step: [years.len]*Step = undefined;
    inline for (years, 0..) |year, i| {
        runyear_step[i] = b.step("run" ++ year, "Run days from " ++ year);
    }

    const tools_module_v2 = b.createModule(.{ .root_source_file = b.path("common/tools_v2.zig") });
    const tools_module_v1 = b.createModule(.{ .root_source_file = b.path("common/tools.zig") });
    tools_module_v2.addOptions("build_options", exe_options);

    for (problems) |pb| {
        const path = b.fmt("{s}/{s}.zig", .{ pb.year, pb.day });

        const exe = b.addExecutable(.{
            .name = pb.day,
            .root_module = b.createModule(.{
                .root_source_file = b.path(path),
                .target = target,
                .optimize = optimize,
            }),
        });
        exe.root_module.addOptions("build_options", exe_options);

        if (std.mem.eql(u8, pb.year, "2018") or std.mem.eql(u8, pb.year, "2019") or std.mem.eql(u8, pb.year, "2020")) {
            exe.root_module.addImport("tools", tools_module_v1);
        } else {
            exe.root_module.addImport("tools", tools_module_v2);
        }

        if (tracy) |tracy_path| {
            const client_cpp = std.fs.path.join(
                b.allocator,
                &[_][]const u8{ tracy_path, "public/TracyClient.cpp" },
            ) catch unreachable;
            exe.root_module.addIncludePath(.{ .cwd_relative = tracy_path });
            exe.root_module.addCSourceFile(.{ .file = .{ .cwd_relative = client_cpp }, .flags = &[_][]const u8{ "-DTRACY_ENABLE=1", "-fno-sanitize=undefined" } });
            exe.root_module.link_libcpp = true;
        }

        b.installArtifact(exe);

        const run_cmd = b.addRunArtifact(exe);

        if (!std.mem.eql(u8, pb.year, "synacor")) {
            run_step.dependOn(&run_cmd.step);
        }
        for (runyear_step, 0..) |s, i| {
            if (std.mem.eql(u8, years[i], pb.year))
                s.dependOn(&run_cmd.step);
        }
    }

    const test_step = b.step("test", "Test all days of 2020, 2021, 2022, 2023, 2024, 2025, 2026");
    {
        const test_cmd20 = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("2020/alldays.zig"),
                .target = target,
                .optimize = optimize,
            }),
        });
        test_cmd20.root_module.addImport("tools", tools_module_v1);

        const test_cmd21 = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("2021/alldays.zig"),
                .target = target,
                .optimize = optimize,
            }),
        });
        test_cmd21.root_module.addImport("tools", tools_module_v2);

        const test_cmd23 = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("2023/alldays.zig"),
                .target = target,
                .optimize = optimize,
            }),
        });
        test_cmd23.root_module.addImport("tools", tools_module_v2);

        const test_cmd24 = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("2024/alldays.zig"),
                .target = target,
                .optimize = optimize,
            }),
        });
        test_cmd24.root_module.addImport("tools", tools_module_v2);

        const test_cmd25 = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("2025/alldays.zig"),
                .target = target,
                .optimize = optimize,
            }),
        });
        test_cmd25.root_module.addImport("tools", tools_module_v2);

        const test_cmd26 = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("2026/alldays.zig"),
                .target = target,
                .optimize = optimize,
            }),
        });
        test_cmd26.root_module.addImport("tools", tools_module_v2);

        const test_tools = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("common/tools_v2.zig"),
                .target = target,
                .optimize = optimize,
            }),
        });

        _ = .{ test_tools, test_cmd20, test_cmd21, test_cmd23, test_cmd24, test_cmd25, test_cmd26 };
        inline for (.{ test_tools, test_cmd20, test_cmd21, test_cmd23, test_cmd24, test_cmd25, test_cmd26 }) |cmd| {
            const run_cmd = b.addRunArtifact(cmd);
            test_step.dependOn(&cmd.step);
            test_step.dependOn(&run_cmd.step);
        }
    }

    // To run a single day (from the repo root):
    //   for 2021:    `zig run --dep tools -Mroot=2021/day03.zig -Mtools=common/tools_v2.zig`
    //   older years: `zig run --dep tools -Mroot=2018/day10.zig -Mtools=common/tools.zig`
    //
    // 2019 intcode bench: (best year by far!)
    //   `zig run -Ofast --dep tools -Mroot=2019/intcode_bench.zig -Mtools=common/tools.zig`
    //
}
