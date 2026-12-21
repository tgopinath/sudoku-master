extends SceneTree
## Killer generator benchmark: godot --headless --path . --script tests/killer_bench.gd

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for d in Killer.DIFFICULTIES:
		for k in 3:
			var t := Time.get_ticks_msec()
			var r := Killer.generate(d, rng)
			var ms := Time.get_ticks_msec() - t
			if r.is_empty():
				print("%-7s FAILED %d ms" % [d, ms])
			else:
				print("%-7s givens=%d cages=%d largest=%d singles=%d attempts=%d %d ms valid=%s" % [d,
					Sudoku.clue_count(r.puzzle), r.cages.size(), Killer.largest_cage(r.cages),
					Killer.single_count(r.cages), r.attempts, ms, Killer.validate(r.puzzle, r.solution, r.cages)])
	quit()
