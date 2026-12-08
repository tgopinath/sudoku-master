class_name SudokuGenerator
## Builds puzzles with exactly one solution and classifies their difficulty.
##
## 1. Fill a random valid grid (randomised backtracking).
## 2. Carve clues away, keeping the puzzle uniquely solvable.
##    • Beginner / Easy: only remove a clue if the puzzle stays solvable
##      with singles alone, stopping at a target clue count.
##    • Medium+: remove clues while the solution stays unique (minimal puzzle).
## 3. Grade with LogicSolver and accept the puzzle only if it lands in the
##    requested difficulty band.

const BANDS := {
	# difficulty: [min_level, max_level, min_clues, max_clues]
	"beginner": [1, 1, 40, 46],
	"easy": [1, 1, 32, 38],
	"medium": [2, 2, 22, 34],
	"hard": [3, 4, 20, 32],
	"expert": [5, 5, 18, 30],
	"master": [9, 9, 17, 30],
}


static func classify(rating: Dictionary) -> String:
	var lvl: int = rating.level
	var clues: int = rating.clues
	if lvl == 9:
		return "master"
	if lvl == 5:
		return "expert"
	if lvl >= 3:
		return "hard"
	if lvl == 2:
		return "medium"
	return "beginner" if clues >= 40 else "easy"


static func generate(difficulty: String, rng: RandomNumberGenerator, max_attempts := 400) -> Dictionary:
	var solver := SudokuSolver.new()
	var logic := LogicSolver.new()
	var band: Array = BANDS[difficulty]
	for attempt in max_attempts:
		var full := solver.random_full(rng)
		var puzzle: PackedInt32Array
		if difficulty in ["beginner", "easy"]:
			puzzle = _carve_singles(full, rng.randi_range(band[2], band[2] + 3), rng, logic)
		else:
			puzzle = _carve_minimal(full, rng, solver, difficulty in ["expert", "master"])
		var rating := logic.rate(puzzle)
		if classify(rating) == difficulty and rating.clues >= band[2] and rating.clues <= band[3]:
			return {
				"puzzle": puzzle, "solution": full, "difficulty": difficulty,
				"level": rating.level, "score": rating.score, "clues": rating.clues,
				"attempts": attempt + 1,
			}
	return {}


static func _cell_order(rng: RandomNumberGenerator, symmetric: bool) -> Array:
	## Cells (or 180°-symmetric pairs) in random order.
	var order: Array = []
	if symmetric:
		for i in 41:
			order.append([i, 80 - i] if i != 40 else [40])
	else:
		for i in 81:
			order.append([i])
	Sudoku._shuffle(order, rng)
	return order


static func _carve_singles(full: PackedInt32Array, target: int, rng: RandomNumberGenerator, logic: LogicSolver) -> PackedInt32Array:
	var g := full.duplicate()
	var clues := 81
	for group in _cell_order(rng, true):
		if clues - group.size() < target:
			continue
		var saved := []
		for i in group:
			saved.append(g[i])
			g[i] = 0
		if logic.singles_solvable(g):
			clues -= group.size()
		else:
			for k in group.size():
				g[group[k]] = saved[k]
		if clues <= target:
			break
	return g


static func _carve_minimal(full: PackedInt32Array, rng: RandomNumberGenerator, solver: SudokuSolver, asymmetric: bool) -> PackedInt32Array:
	var g := full.duplicate()
	for group in _cell_order(rng, not asymmetric):
		var saved := []
		for i in group:
			saved.append(g[i])
			g[i] = 0
		if not solver.is_unique(g):
			for k in group.size():
				g[group[k]] = saved[k]
	return g


static func validate(puzzle: PackedInt32Array, solution: PackedInt32Array) -> bool:
	## Exactly one solution, equal to `solution`, consistent givens.
	if not Sudoku.is_complete_solution(solution) or not Sudoku.matches_solution(puzzle, solution):
		return false
	var s := SudokuSolver.new()
	if s.count_solutions(puzzle, 2) != 1:
		return false
	return s.solve(puzzle) == solution
