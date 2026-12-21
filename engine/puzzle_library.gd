class_name PuzzleLibrary
## The numbered puzzle library: 10,000 distinct puzzles (data/library.json,
## built by tools/generate_library.gd). Each difficulty has its own numbers,
## so "Hard #1234" is always the same puzzle on every device. Only clues are
## stored; the solution is rebuilt with the solver when a puzzle is opened.
##
## Every puzzle has exactly one solution and was graded by LogicSolver into
## the same bands as the rest of the game.

const PATH := "res://data/library.json"

static var _lib := {}


static func load_library() -> Dictionary:
	if _lib.is_empty() and FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_lib = parsed.get("puzzles", {})
	return _lib


static func count(diff: String) -> int:
	return load_library().get(diff, []).size()


static func total() -> int:
	var n := 0
	for d in load_library().keys():
		n += count(d)
	return n


static func clues(diff: String, number: int) -> String:
	## Puzzle #number (1-based) as an 81-char string, or "" if out of range.
	var list: Array = load_library().get(diff, [])
	if number < 1 or number > list.size():
		return ""
	return list[number - 1]


static func get_puzzle(diff: String, number: int) -> Dictionary:
	## {puzzle, solution, difficulty, number} or {} when out of range.
	var s := clues(diff, number)
	if s == "":
		return {}
	var p := Sudoku.from_string(s)
	var sol := SudokuSolver.new().solve(p)
	if sol.is_empty():
		return {}
	return {"puzzle": p, "solution": sol, "difficulty": diff, "number": number}


static func random_number(diff: String, rng: RandomNumberGenerator, solved: Array = []) -> int:
	## A random puzzle number, preferring ones not solved yet.
	var n := count(diff)
	if n == 0:
		return 0
	var done := {}
	for x in solved:
		done[int(x)] = true
	if done.size() >= n:
		return rng.randi_range(1, n)
	for tries in 64:
		var k := rng.randi_range(1, n)
		if not done.has(k):
			return k
	for k in range(1, n + 1):
		if not done.has(k):
			return k
	return 1


static func next_unsolved(diff: String, solved: Array) -> int:
	var done := {}
	for x in solved:
		done[int(x)] = true
	for k in range(1, count(diff) + 1):
		if not done.has(k):
			return k
	return 1
