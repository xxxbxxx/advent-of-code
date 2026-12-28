# advent-of-code
https://adventofcode.com/ solutions in zig for fun.

needs latest zig master.

* `zig build test`  runs all days from all years with the example inputs (and some more unit tests)\

* `zig build run`  runs all days from 2018, 2019, 2020, 2021, 2023, 2024, 2025, 2026\
older years not included in the build script - and may not even compile with latest zig version.
(need ${inputs}.txt that are not included.)

* `zib build run2020` for a specific year

* manually run a single day:
   - for 2021:\
     `zig run --dep tools -Mroot=2021/day03.zig -Mtools=common/tools_v2.zig`
   - older years:\
	   `zig run --dep tools -Mroot=2018/day10.zig -Mtools=common/tools.zig`

* 2019 intcode bench: (best year by far! )\
   `zig run -Ofast --dep tools -Mroot=2019/intcode_bench.zig -Mtools=common/tools.zig`

```
benching 'sum-of-primes'...
...ok. 15ms:q
benching 'ackermann'...
...ok. 9ms
benching 'isqrt'...
...ok. 36µs
benching 'divmod'...
...ok. 39µs
benching 'factor1'...
...ok. 36ms
benching 'factor2'...
...ok. 94ms
```
