extends SceneTree
## Builds the numbered puzzle library, data/library.json (10,000+ puzzles).
##
## Work is split across processes so it finishes in minutes:
##   tools/build_library.sh            # runs 10 workers, then merges
## or by hand:
##   godot --headless --path . --script tools/generate_library.gd -- worker <k> <n>
##   godot --headless --path . --script tools/generate_library.gd -- merge <n>
##
## Each worker k of n has its own fixed seed, so the output is reproducible.
## Every puzzle is checked for exactly one solution and graded by LogicSolver
## into the same bands as the main bank. The library stores clues only; the
## solution is rebuilt on the device when a puzzle is opened.

const TARGET := {
	"beginner": 1500, "easy": 1800, "medium": 1800,
	"hard": 1600, "expert": 1600, "master": 1700,
}
const TMP_DIR := "res://data/.library_tmp"
const OUT := "res://data/library.json"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3 and args[0] == "worker":
		_worker(int(args[1]), int(args[2]))
	elif args.size() >= 2 and args[0] == "merge":
		_merge(int(args[1]))
	else:
		print("usage: -- worker <k> <n> | -- merge <n>")
	quit()


func _worker(k: int, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90_000 + k * 7919
	var solver := SudokuSolver.new()
	var logic := LogicSolver.new()
	var want := {}
	var got := {}
	for d in TARGET:
		want[d] = int(ceil(TARGET[d] * 1.02 / n))   # 2% spare for cross-worker duplicates
		got[d] = []
	var seen := {}
	var t0 := Time.get_ticks_msec()
	for d in ["beginner", "easy"]:
		while got[d].size() < want[d]:
			var r := SudokuGenerator.generate(d, rng)
			if not r.is_empty():
				_add(got, seen, d, r.puzzle)
	var cand := 0
	while true:
		var need := false
		for d in ["medium", "hard", "expert", "master"]:
			if got[d].size() < want[d]:
				need = true
		if not need:
			break
		cand += 1
		var full := solver.random_full(rng)
		# Hard puzzles are rare among minimal ones, so when only Hard is
		# missing use the targeted generator (symmetric carving + retries).
		var only_hard: bool = got.hard.size() < want.hard
		for d in ["medium", "expert", "master"]:
			if got[d].size() < want[d]:
				only_hard = false
		if only_hard:
			var r := SudokuGenerator.generate("hard", rng, 50)
			if not r.is_empty():
				_add(got, seen, "hard", r.puzzle)
			continue
		var p := SudokuGenerator._carve_minimal(full, rng, solver, cand % 3 != 0)
		var rating := logic.rate(p)
		var d := SudokuGenerator.classify(rating)
		var band: Array = SudokuGenerator.BANDS[d]
		if got.has(d) and d not in ["beginner", "easy"] and got[d].size() < want[d] \
				and rating.clues >= band[2] and rating.clues <= band[3]:
			_add(got, seen, d, p)
		if cand % 500 == 0:
			var sizes := {}
			for x in got:
				sizes[x] = got[x].size()
			print("worker %d: %d candidates, %d s: %s" % [k, cand, (Time.get_ticks_msec() - t0) / 1000, sizes])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))
	var f := FileAccess.open("%s/part_%d.json" % [TMP_DIR, k], FileAccess.WRITE)
	f.store_string(JSON.stringify(got))
	f.close()
	print("worker %d done in %d s" % [k, (Time.get_ticks_msec() - t0) / 1000])


func _add(got: Dictionary, seen: Dictionary, d: String, p: PackedInt32Array) -> void:
	var key := Sudoku.to_string_grid(p)
	if not seen.has(key):
		seen[key] = true
		got[d].append(key)


func _merge(n: int) -> void:
	var lib := {}
	var seen := {}
	for d in TARGET:
		lib[d] = []
	for k in n:
		var path := "%s/part_%d.json" % [TMP_DIR, k]
		var part = JSON.parse_string(FileAccess.get_file_as_string(path))
		for d in TARGET:
			for s in part.get(d, []):
				if lib[d].size() < TARGET[d] and not seen.has(s):
					seen[s] = true
					lib[d].append(s)
	# Final validation of every puzzle: one solution, right grade.
	var solver := SudokuSolver.new()
	var logic := LogicSolver.new()
	var total := 0
	for d in TARGET:
		for s in lib[d]:
			var p := Sudoku.from_string(s)
			assert(solver.count_solutions(p, 2) == 1)
			assert(SudokuGenerator.classify(logic.rate(p)) == d)
			total += 1
		print("%-8s %d" % [d, lib[d].size()])
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"version": 1,
		"note": "Numbered puzzle library: clues only (81 chars, '.' = empty), puzzle #n = index n-1. Unique solution, graded by LogicSolver. Built by tools/generate_library.gd.",
		"puzzles": lib,
	}, "", false))
	f.close()
	for k in n:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/part_%d.json" % [TMP_DIR, k]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_DIR))
	print("wrote %d puzzles" % total)
