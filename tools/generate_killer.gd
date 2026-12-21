extends SceneTree
## Builds data/killer.json: numbered Killer Sudoku puzzles per difficulty.
##   tools/build_killer.sh             # 10 workers, then merge + validate
## or by hand:
##   godot --headless --path . --script tools/generate_killer.gd -- worker <k> <n>
##   godot --headless --path . --script tools/generate_killer.gd -- merge <n>
## Every puzzle is re-checked with KillerSolver (exactly one solution).

const TARGET := {"easy": 200, "medium": 200, "hard": 200}
const TMP_DIR := "res://data/.killer_tmp"
const OUT := "res://data/killer.json"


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
	rng.seed = 41_000 + k * 104_729
	var got := {}
	var t0 := Time.get_ticks_msec()
	for d in TARGET:
		got[d] = []
		var want := int(ceil(TARGET[d] / float(n)))
		while got[d].size() < want:
			var p := Killer.generate(d, rng, 40, 8000)
			if not p.is_empty():
				got[d].append(Killer.encode_entry(p))
		print("worker %d: %s done, %d s" % [k, d, (Time.get_ticks_msec() - t0) / 1000])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))
	var f := FileAccess.open("%s/part_%d.json" % [TMP_DIR, k], FileAccess.WRITE)
	f.store_string(JSON.stringify(got))
	f.close()


func _merge(n: int) -> void:
	var bank := {}
	var seen := {}
	for d in TARGET:
		bank[d] = []
	for k in n:
		var part = JSON.parse_string(FileAccess.get_file_as_string("%s/part_%d.json" % [TMP_DIR, k]))
		for d in TARGET:
			for e in part.get(d, []):
				var key: String = e.split("|")[1] + e.split("|")[2]
				if bank[d].size() < TARGET[d] and not seen.has(key):
					seen[key] = true
					bank[d].append(e)
	var bad := 0
	for d in TARGET:
		for e in bank[d]:
			var p := Killer.decode_entry(e, d)
			if not Killer.validate(p.puzzle, p.solution, p.cages):
				bad += 1
		print("%-7s %d" % [d, bank[d].size()])
	if bad > 0:
		print("INVALID PUZZLES: %d — not written" % bad)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"version": 1,
		"note": "Killer Sudoku bank. Entry = givens|solution|cage id per cell|cage sums. Puzzle #n = index n-1. Unique solution (KillerSolver). Built by tools/generate_killer.gd.",
		"puzzles": bank,
	}, "", false))
	f.close()
	for k in n:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/part_%d.json" % [TMP_DIR, k]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_DIR))
	print("wrote killer bank")
