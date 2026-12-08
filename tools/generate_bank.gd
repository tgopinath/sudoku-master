extends SceneTree
## Builds data/puzzles.json: N unique, graded puzzles per difficulty.
##   godot --headless --path . --script tools/generate_bank.gd
## Every puzzle is checked for exactly one solution and re-graded.

const PER_DIFF := 100
const OUT := "res://data/puzzles.json"


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7_2026
	var solver := SudokuSolver.new()
	var logic := LogicSolver.new()
	var bank := {}
	for d in ["beginner", "easy", "medium", "hard", "expert", "master"]:
		bank[d] = []
	var seen := {}
	var t0 := Time.get_ticks_msec()

	# Beginner / Easy: targeted singles-only carving.
	for d in ["beginner", "easy"]:
		while bank[d].size() < PER_DIFF:
			var r := SudokuGenerator.generate(d, rng)
			_add(bank, seen, d, r.puzzle, r.solution)

	# Medium+: minimal puzzles, sorted into buckets by grade.
	var n := 0
	while true:
		var need := false
		for d in ["medium", "hard", "expert", "master"]:
			if bank[d].size() < PER_DIFF:
				need = true
		if not need:
			break
		n += 1
		var full := solver.random_full(rng)
		var p := SudokuGenerator._carve_minimal(full, rng, solver, n % 3 != 0)
		var rating := logic.rate(p)
		var d := SudokuGenerator.classify(rating)
		var band: Array = SudokuGenerator.BANDS[d]
		if d in ["medium", "hard", "expert", "master"] and bank[d].size() < PER_DIFF \
				and rating.clues >= band[2] and rating.clues <= band[3]:
			_add(bank, seen, d, p, full)
		if n % 100 == 0:
			var sizes := {}
			for k in bank.keys():
				sizes[k] = bank[k].size()
			print("%d candidates, %d s: %s" % [n, (Time.get_ticks_msec() - t0) / 1000, sizes])

	# Final validation pass.
	var total := 0
	for d in bank.keys():
		for e in bank[d]:
			var pair := PuzzleBank.decode(e)
			assert(SudokuGenerator.validate(pair[0], pair[1]))
			total += 1
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"version": 1,
		"generated": Time.get_datetime_string_from_system(),
		"note": "puzzle|solution, 81 chars each, '.' = empty. All unique-solution, graded by LogicSolver.",
		"puzzles": bank,
	}, "", false))
	f.close()
	print("wrote %d puzzles in %d s" % [total, (Time.get_ticks_msec() - t0) / 1000])
	quit()


func _add(bank: Dictionary, seen: Dictionary, d: String, p: PackedInt32Array, s: PackedInt32Array) -> void:
	var key := Sudoku.to_string_grid(p)
	if seen.has(key):
		return
	seen[key] = true
	bank[d].append(key + "|" + Sudoku.to_string_grid(s))
