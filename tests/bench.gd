extends SceneTree
## Quick engine benchmark: godot --headless --script tests/bench.gd

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var counts := {}
	for d in ["beginner", "easy", "medium", "hard", "expert", "master"]:
		var t := Time.get_ticks_msec()
		var r := SudokuGenerator.generate(d, rng, 200)
		var ms := Time.get_ticks_msec() - t
		if r.is_empty():
			print("%-9s FAILED in %d ms" % [d, ms])
		else:
			var ok := SudokuGenerator.validate(r.puzzle, r.solution)
			print("%-9s clues=%d level=%d score=%d attempts=%d %d ms valid=%s" % [d, r.clues, r.level, r.score, r.attempts, ms, ok])
	# Distribution of minimal puzzles
	var t2 := Time.get_ticks_msec()
	var solver := SudokuSolver.new()
	var logic := LogicSolver.new()
	for k in 30:
		var full := solver.random_full(rng)
		var p := SudokuGenerator._carve_minimal(full, rng, solver, true)
		var c := SudokuGenerator.classify(logic.rate(p))
		counts[c] = counts.get(c, 0) + 1
	print("30 asym minimal: ", counts, " in ", Time.get_ticks_msec() - t2, " ms")
	quit()
