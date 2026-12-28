import "./day01.txt" as puzzle_input : Str

example_values = [57, 57, 55, 57, 76, 78, 57, 45, 43, 78, 43, 76, 43, 78, 57, 45, 57, 76, 43, 43, 76]

solve : List(U64) -> Str
solve = |values| {
	popcount = count_values(values)
	ans1 = match (popcount) {
		[(a, _), (b, _), (c, _), ..] => a * b * c
		_ => crash "unsupported input"
	}
	ans2 = match (popcount) {
		[.., (a, _), (b, _), (c, _)] => a * b * c
		_ => crash "unsupported input"
	}

	"ans1=${ans1.to_str()}, ans2=${ans2.to_str()}\n"
}

main! = |_args| {
	echo!(solve(example_values))
	echo!(solve(puzzle_input.trim().split_on("\n").map_try(U64.from_str) ?? crash "unsupported"))
	Ok({})
}

inc_pop = |pop, val| match (pop) {
	[(v, count), .. as tail] => if (val == v) tail.append((val, count + 1)) else inc_pop(tail, val).append((v, count))
	[] => [(val, 1)]
}

count_values = |list| list.fold([], inc_pop)
	|> List.sort_by_reversed(|(_, pop)| pop)
