class_name ShareCode
## Puzzle codes for sharing with friends: "SM-<level letter>-<81 digits, 0 = empty>".
## Codes carry only the clues; the solution is worked out again on import, and a code is
## accepted only when its puzzle has exactly one solution.

const PREFIX := "SM"
const LEVELS := {"beginner": "B", "easy": "E", "medium": "M", "hard": "H", "expert": "X", "master": "Z"}


static func encode(puzzle: PackedInt32Array, difficulty: String) -> String:
	var s := ""
	for v in puzzle:
		s += str(v)
	return "%s-%s-%s" % [PREFIX, LEVELS.get(difficulty, "E"), s]


## Returns {puzzle, solution, difficulty} or {} when the text holds no valid code.
## Spaces, dots for empties and surrounding text (e.g. a pasted message) are tolerated.
static func decode(text: String) -> Dictionary:
	var t := text.strip_edges().to_upper()
	var re := RegEx.new()
	re.compile("SM-([BEMHXZ])-([0-9.]{81})")
	var m := re.search(t.replace(" ", ""))
	if m == null:
		return {}
	var diff := "easy"
	for k in LEVELS:
		if LEVELS[k] == m.get_string(1):
			diff = k
	var p := PackedInt32Array()
	p.resize(81)
	var digits := m.get_string(2)
	var clues := 0
	for i in 81:
		var ch := digits[i]
		p[i] = 0 if ch == "." else int(ch)
		if p[i] != 0:
			clues += 1
	if clues < 17:
		return {}
	var solver := SudokuSolver.new()
	if solver.count_solutions(p, 2) != 1:
		return {}
	return {"puzzle": p, "solution": solver.solve(p), "difficulty": diff}
