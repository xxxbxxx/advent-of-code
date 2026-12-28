pattern = "roygbv"

example_problems = [("rybryb", 16, 32), ("vrvbvg", 21, 33), ("groovyyoyo", 37, 55), ("roygbvroygbvroygbv", 23, 103), ("obbvb", 16, 25), ("roygbv", 11, 31), ("vbgyor", 30, 31), ("vvvvvv", 35, 35)]

main! = |_args| {
	test_ans = example_problems.map(|(path, _, _)| solve1(path))
	test_expect = example_problems.map(|(_, res, _)| res)

	echo!("part1: ${Str.inspect(test_ans)} -> ${if (test_ans == test_expect) "OK" else "KO"}\n")
	Ok({})
}

advance : List(U8), U8 -> (U64, List(U8))
advance = |path, next_step| match (path) {
	[head, .. as tail] => if (head == next_step) (1, tail.append(next_step))
	else {
		(d, p) = advance(tail.append(head), next_step)
		(d + 1, p)
	}
	[] => crash "unreachable"
}

sumdist = |input, path| match (input) {
	[] => 0
	[n, .. as tail] => {
		(d, p) = advance(path, n)
		sumdist(tail, p) + d
	}
}

solve1 = |input| sumdist(input.to_utf8(), advance(pattern.to_utf8(), 'r').1)
