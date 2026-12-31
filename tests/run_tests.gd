extends SceneTree
## Headless test suite.
##   godot --headless --path . --script tests/run_tests.gd
## TEST_PART=0/3 (then 1/3, 2/3) runs a third of the sections, to split them over processes.
## Exit code 0 = all passed.

var passed := 0
var failed := 0
var rng := RandomNumberGenerator.new()


func ok(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  FAIL: ", name)


func _init() -> void:
	rng.seed = 20261208
	var t0 := Time.get_ticks_msec()
	_section("tables", _test_tables)
	_section("solver", _test_solver)
	_section("full grids", _test_full_grids)
	_section("generator", _test_generator)
	_section("logic soundness", _test_logic_soundness)
	_section("transform", _test_transform)
	_section("puzzle bank", _test_bank)
	_section("session basics", _test_session)
	_section("session undo/notes", _test_session_undo_notes)
	_section("session hints", _test_session_hints)
	_section("session modes", _test_session_modes)
	_section("session save", _test_session_save)
	_section("dates", _test_dates)
	_section("share codes", _test_share_codes)
	_section("letter sudoku", _test_letters)
	_section("kids levels", _test_kids)
	_section("puzzle library", _test_library)
	_section("killer engine", _test_killer)
	_section("killer generator", _test_killer_generator)
	_section("killer session", _test_killer_session)
	_section("seasonal events", _test_events)
	_section("medals", _test_medals)
	_section("avatars", _test_avatars)
	print("\n%d passed, %d failed  (%d ms)" % [passed, failed, Time.get_ticks_msec() - t0])
	quit(1 if failed > 0 else 0)


var _n := -1


func _section(name: String, f: Callable) -> void:
	_n += 1
	var part := OS.get_environment("TEST_PART").split("/")
	if part.size() == 2 and _n % int(part[1]) != int(part[0]):
		return
	var before := failed
	var t := Time.get_ticks_msec()
	f.call()
	print("%-20s %s  %d ms" % [name, "ok" if failed == before else "FAILED", Time.get_ticks_msec() - t])


const KNOWN := "53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79"
const KNOWN_SOL := "534678912672195348198342567859761423426853791713924856961537284287419635345286179"


func _test_tables() -> void:
	ok(Sudoku.PEERS.size() == 81, "81 peer lists")
	var all20 := true
	for p in Sudoku.PEERS:
		if p.size() != 20:
			all20 = false
	ok(all20, "each cell has 20 peers")
	ok(Sudoku.UNITS.size() == 27, "27 units")
	ok(Sudoku.BITS[0x3FE] == 9 and Sudoku.DIGIT[1 << 7] == 7, "bit tables")
	ok(Sudoku.BOX[80] == 8 and Sudoku.BOX[30] == 4, "box index")


func _test_solver() -> void:
	var s := SudokuSolver.new()
	var p := Sudoku.from_string(KNOWN)
	ok(s.solve(p) == Sudoku.from_string(KNOWN_SOL), "solves classic puzzle")
	ok(s.count_solutions(p, 2) == 1, "classic puzzle unique")
	ok(s.count_solutions(Sudoku.empty(), 2) == 2, "empty grid has many solutions")
	var bad := p.duplicate()
	bad[2] = 5   # duplicate 5 in row 0
	ok(s.count_solutions(bad, 2) == 0, "invalid grid has no solution")
	var holes := Sudoku.from_string(KNOWN_SOL)
	for i in [0, 1, 9, 10]:   # remove a 2x2 deadly-pattern-prone set
		holes[i] = 0
	ok(s.count_solutions(holes, 2) >= 1, "partially erased solution solvable")


func _test_full_grids() -> void:
	var s := SudokuSolver.new()
	var all_ok := true
	var distinct := {}
	for k in 25:
		var g := s.random_full(rng)
		if not Sudoku.is_complete_solution(g):
			all_ok = false
		distinct[Sudoku.to_string_grid(g)] = true
	ok(all_ok, "25 random full grids valid")
	ok(distinct.size() == 25, "random grids are distinct")


func _test_generator() -> void:
	var logic := LogicSolver.new()
	for d in ["beginner", "easy", "medium", "hard", "expert", "master"]:
		var good := true
		for k in 4:
			var r := SudokuGenerator.generate(d, rng)
			if r.is_empty():
				good = false
				print("    generator gave up on ", d)
				break
			if not SudokuGenerator.validate(r.puzzle, r.solution):
				good = false
				print("    invalid/non-unique ", d)
			if SudokuGenerator.classify(logic.rate(r.puzzle)) != d:
				good = false
				print("    misclassified ", d)
		ok(good, "generate %s x4 unique + classified" % d)


func _test_logic_soundness() -> void:
	var s := SudokuSolver.new()
	var logic := LogicSolver.new()
	var problems := 0
	var dist := {}
	for k in 60:
		var full := s.random_full(rng)
		var p := SudokuGenerator._carve_minimal(full, rng, s, k % 2 == 0)
		var err := logic.audit(p, full)
		if err != "":
			problems += 1
			if problems <= 3:
				print("    audit: ", err, "  ", Sudoku.to_string_grid(p))
		var c := SudokuGenerator.classify(logic.rate(p))
		dist[c] = dist.get(c, 0) + 1
	ok(problems == 0, "no technique ever makes a wrong deduction (60 puzzles)")
	print("    minimal-puzzle distribution: ", dist)
	# The classic puzzle is singles-only.
	ok(logic.rate(Sudoku.from_string(KNOWN)).level == 1, "classic puzzle rated singles")


func _test_transform() -> void:
	var logic := LogicSolver.new()
	var p := Sudoku.from_string(KNOWN)
	var s := Sudoku.from_string(KNOWN_SOL)
	var good := true
	for k in 20:
		var t := Sudoku.transform(p, s, rng)
		if not SudokuGenerator.validate(t[0], t[1]):
			good = false
		if logic.rate(t[0]).level != 1 or Sudoku.clue_count(t[0]) != Sudoku.clue_count(p):
			good = false
	ok(good, "20 transforms stay valid, unique and same difficulty")


func _test_bank() -> void:
	if not FileAccess.file_exists(PuzzleBank.BANK_PATH):
		print("    (bank file not generated yet — skipped)")
		return
	var bank := PuzzleBank.load_bank()
	var logic := LogicSolver.new()
	var total := 0
	var bad := 0
	for d in bank.keys():
		for entry in bank[d]:
			total += 1
			var pair := PuzzleBank.decode(entry)
			if not SudokuGenerator.validate(pair[0], pair[1]):
				bad += 1
			elif SudokuGenerator.classify(logic.rate(pair[0])) != d:
				bad += 1
	ok(total >= 500, "bank has 500+ puzzles (%d)" % total)
	ok(bad == 0, "every bank puzzle unique + correctly graded (%d bad)" % bad)
	var a := PuzzleBank.daily("2026-12-08")
	var b := PuzzleBank.daily("2026-12-08")
	var c := PuzzleBank.daily("2026-12-09")
	ok(a.puzzle == b.puzzle and a.puzzle != c.puzzle, "daily puzzle deterministic per date")
	ok(SudokuGenerator.validate(a.puzzle, a.solution), "daily puzzle valid")


func _session() -> GameSession:
	return GameSession.create(Sudoku.from_string(KNOWN), Sudoku.from_string(KNOWN_SOL), "easy", "classic")


func _test_session() -> void:
	var g := _session()
	ok(g.input(0, 9, false).kind == "ignored", "givens are locked")
	var r := g.input(2, 4, false)
	ok(r.kind == "placed" and g.values[2] == 4, "correct digit placed")
	r = g.input(3, 1, false)
	ok(r.kind == "wrong" and g.mistakes == 1, "wrong digit counts mistake")
	ok(g.shows_error(3), "wrong digit flagged")
	ok(g.max_mistakes == 5, "classic puzzles start with 5 lives")
	g.input(3, 2, false)
	g.input(3, 3, false)
	g.input(3, 4, false)
	ok(not g.finished_flag, "4 mistakes leaves one life")
	g.input(3, 5, false)
	ok(g.finished_flag and not g.won, "losing all 5 lives ends game")
	# Completion
	var w := _session()
	var sol := Sudoku.from_string(KNOWN_SOL)
	var fin := [false]
	w.finished.connect(func(won): fin[0] = won)
	for i in 81:
		if not w.is_given(i):
			w.input(i, sol[i], false)
	ok(w.won and fin[0], "filling the solution wins")
	ok(w.input(2, 1, false).kind == "ignored", "no input after finish")


func _test_session_undo_notes() -> void:
	var g := _session()
	g.input(2, 1, true)
	g.input(2, 2, true)
	ok(g.notes[2] == (1 << 1) | (1 << 2), "notes toggle on")
	g.input(2, 2, true)
	ok(g.notes[2] == 1 << 1, "notes toggle off")
	g.input(3, 4, true)   # note 4 in a peer of cell 2
	g.input(2, 4, false)  # correct 4 → peer note 4 removed, own notes cleared
	ok(g.values[2] == 4 and g.notes[2] == 0 and g.notes[3] & (1 << 4) == 0, "placing clears notes + peer notes")
	g.undo()
	ok(g.values[2] == 0 and g.notes[2] == 1 << 1 and g.notes[3] & (1 << 4), "undo restores notes")
	g.redo()
	ok(g.values[2] == 4 and g.notes[3] & (1 << 4) == 0, "redo reapplies")
	g.erase(2)
	ok(g.values[2] == 0, "erase clears digit")
	g.undo()
	ok(g.values[2] == 4, "undo erase")
	ok(not g.erase(0), "cannot erase a given")
	g.fill_notes()
	ok(g.notes[5] == Sudoku.candidates(g.values, 5), "auto notes = legal candidates")


func _test_session_hints() -> void:
	var g := _session()
	g.input(2, 9, false)  # wrong
	var h := g.hint()
	ok(h.technique == "Correction" and g.values[2] == 4, "hint fixes wrong digit first")
	h = g.hint()
	ok(not h.is_empty() and g.values[h.index] == g.solution[h.index], "hint places a correct digit")
	ok(g.hints_used == 2, "hint counter")
	ok(not g.erase(h.index), "hinted cells are locked")
	var guard := 0
	while not g.finished_flag and guard < 90:
		g.hint()
		guard += 1
	ok(g.won, "repeated hints solve the puzzle")


func _test_session_modes() -> void:
	var p := Sudoku.from_string(KNOWN)
	var s := Sudoku.from_string(KNOWN_SOL)
	var mf := GameSession.create(p, s, "easy", "mistake_free")
	mf.input(2, 1, false)
	ok(mf.finished_flag and not mf.won, "mistake-free ends on first mistake")
	var ta := GameSession.create(p, s, "easy", "time_attack")
	ok(ta.time_limit > 0, "time attack has a limit")
	var bt := GameSession.create(p, s, "beginner", "time_attack")
	ok(bt.time_limit >= bt.empty_count() * 15.0, "beginner time attack leaves 15 s or more per empty cell")
	var old := bt.to_dict()
	old["time_limit"] = 300.0
	ok(GameSession.from_dict(old).time_limit == bt.time_limit, "a saved short clock is extended")
	ta.input(2, 4, false)
	ok(ta.time_bonus == 5.0, "correct entry adds bonus time")
	ta.tick(ta.time_limit + 6.0)
	ok(ta.finished_flag and not ta.won, "time attack expires")
	var nc := GameSession.create(p, s, "easy", "classic")
	nc.auto_check = false
	ok(nc.input(2, 1, false).kind == "placed" and nc.mistakes == 0, "auto-check off: no mistake counted")


func _test_session_save() -> void:
	var g := _session()
	g.input(2, 4, false)
	g.input(3, 5, true)
	g.input(4, 1, false)
	g.hint()
	g.elapsed = 123.5
	var d := g.to_dict()
	var r := GameSession.from_dict(JSON.parse_string(JSON.stringify(d)))
	ok(r != null, "deserialises")
	ok(r.values == g.values and r.notes == g.notes and r.mistakes == g.mistakes, "values/notes/mistakes round-trip")
	ok(is_equal_approx(r.elapsed, 123.5) and r.hinted.size() == 1, "timer + hinted round-trip")
	ok(GameSession.from_dict({"puzzle": KNOWN, "solution": KNOWN}) == null, "rejects corrupt save")


func _test_dates() -> void:
	ok(DateUtil.add_days("2026-12-31", 1) == "2027-01-01", "add_days rollover")
	ok(DateUtil.add_days("2024-03-01", -1) == "2024-02-29", "leap day")
	ok(DateUtil.weekday("2026-12-07") == 0, "2026-12-07 is Monday")
	ok(DateUtil.iso_week_key("2026-12-08") == "2026-W50", "ISO week 50")
	ok(DateUtil.iso_week_key("2027-01-01") == "2026-W53", "ISO week spans year end")
	ok(DateUtil.days_in_month(2028, 2) == 29, "Feb 2028 has 29 days")


func _test_share_codes() -> void:
	var p := Sudoku.from_string(KNOWN)
	var code := ShareCode.encode(p, "hard")
	ok(code.begins_with("SM-H-") and code.length() == 86, "code has prefix, level and 81 digits")
	var d := ShareCode.decode("Try this one:\n" + code + " thanks")
	ok(not d.is_empty() and d.difficulty == "hard", "code decodes from a pasted message")
	ok(d.get("puzzle", PackedInt32Array()) == p, "decoded clues match")
	ok(d.get("solution", PackedInt32Array()) == Sudoku.from_string(KNOWN_SOL), "solution is rebuilt")
	ok(ShareCode.decode(code.replace("SM-H-", "SM-H-").to_lower()).size() > 0, "lower-case codes work")
	ok(ShareCode.decode("SM-E-" + "0".repeat(81)).is_empty(), "an empty grid is rejected")
	var two := p.duplicate()
	var removed := 0
	for i in 81:
		if two[i] != 0 and removed < 30:
			two[i] = 0
			removed += 1
	ok(ShareCode.decode(ShareCode.encode(two, "easy")).is_empty() or SudokuSolver.new().count_solutions(two, 2) == 1, "puzzles without a unique solution are rejected")
	ok(ShareCode.decode("hello").is_empty(), "text without a code is rejected")
	var s := GameSession.create(p, Sudoku.from_string(KNOWN_SOL), "hard", "shared")
	var back := GameSession.from_dict(s.to_dict())
	ok(back != null and back.mode == "shared", "shared games save and resume")


func _test_kids() -> void:
	var all_ok := true
	for lv in KidsLevels.LEVELS.size():
		for rep in 3:
			var p := KidsLevels.make(lv)
			var L: Dictionary = KidsLevels.LEVELS[lv]
			var gaps: int = p.values.count(0)
			var valid := true
			for u in p.units:
				var seen := {}
				for j in u:
					seen[p.solution[j]] = true
				valid = valid and seen.size() == p.n
			for i in p.values.size():
				if p.values[i] != 0 and p.values[i] != p.solution[i]:
					valid = false
			if not valid or gaps != int(L.gaps) or not KidsLevels.solvable_by_singles(p.values, p.units, p.n):
				all_ok = false
				print("  kids level %d bad: gaps %d/%d valid %s" % [lv, gaps, L.gaps, valid])
	ok(all_ok, "every kids level: valid grid, exact gaps, solvable by singles")
	ok(KidsLevels.stars_for(0) == 3 and KidsLevels.stars_for(2) == 2 and KidsLevels.stars_for(3) == 1, "kids stars: 0→3, ≤2→2, else 1")


func _test_letters() -> void:
	Sudoku.letters = false
	ok(Sudoku.sym(5) == "5", "digits by default")
	Sudoku.letters = true
	ok(Sudoku.sym(1) == "A" and Sudoku.sym(9) == "I", "letters A to I")
	Sudoku.letters = false



# ---------------------------------------------------------------- library

func _test_library() -> void:
	var lib := PuzzleLibrary.load_library()
	ok(not lib.is_empty(), "library file loads")
	ok(PuzzleLibrary.total() >= 10000, "library has 10,000+ puzzles (%d)" % PuzzleLibrary.total())
	var all := {}
	var every_level := true
	for d in Stats_DIFFS:
		if PuzzleLibrary.count(d) < 1000:
			every_level = false
		for s in lib.get(d, []):
			all[s] = true
	ok(every_level, "every difficulty has 1,000+ puzzles")
	ok(all.size() == PuzzleLibrary.total(), "all library puzzles are distinct")
	# Sample across each list: unique solution + graded into its difficulty.
	var solver := SudokuSolver.new()
	var logic := LogicSolver.new()
	var bad := 0
	var checked := 0
	for d in Stats_DIFFS:
		var n := PuzzleLibrary.count(d)
		for k in 12:
			var num := 1 + int(k * (n - 1) / 11.0)
			var p := Sudoku.from_string(PuzzleLibrary.clues(d, num))
			checked += 1
			if solver.count_solutions(p, 2) != 1 or SudokuGenerator.classify(logic.rate(p)) != d:
				bad += 1
				print("    library %s #%d bad" % [d, num])
	ok(bad == 0, "%d sampled library puzzles: unique solution + right difficulty" % checked)
	var a := PuzzleLibrary.get_puzzle("hard", 1234)
	var b := PuzzleLibrary.get_puzzle("hard", 1234)
	ok(not a.is_empty() and a.puzzle == b.puzzle and a.number == 1234, "puzzle #n is deterministic")
	ok(SudokuGenerator.validate(a.puzzle, a.solution), "library puzzle solution is rebuilt correctly")
	ok(PuzzleLibrary.get_puzzle("hard", 0).is_empty() and PuzzleLibrary.get_puzzle("hard", 999999).is_empty(), "out-of-range numbers rejected")
	ok(PuzzleLibrary.next_unsolved("easy", [1, 2, 4]) == 3, "next unsolved number")
	var solved: Array = range(1, PuzzleLibrary.count("easy"))
	ok(PuzzleLibrary.random_number("easy", rng, solved) == PuzzleLibrary.count("easy"), "random pick prefers unsolved")


const Stats_DIFFS := ["beginner", "easy", "medium", "hard", "expert", "master"]


# ---------------------------------------------------------------- killer

func _test_killer() -> void:
	ok(Array(Killer.combos(3, 2)) == [(1 << 1) | (1 << 2)], "combos: 3 in two cells = {1,2}")
	ok(Array(Killer.combos(17, 2)) == [(1 << 8) | (1 << 9)], "combos: 17 in two cells = {8,9}")
	ok(Killer.combos(45, 9).size() == 1 and Killer.combos(46, 9).is_empty(), "combos: 45 in nine cells")
	ok(Killer.union_of(10, 2, 1 << 1) == ((1 << 2) | (1 << 3) | (1 << 4) | (1 << 6) | (1 << 7) | (1 << 8)), "union without a used digit")
	ok(Killer.inter_of(24, 3, 0) == ((1 << 7) | (1 << 8) | (1 << 9)), "24 in three cells needs 7, 8, 9")
	var vals := Sudoku.empty()
	var cage := {"sum": 15, "cells": PackedInt32Array([0, 1])}
	ok(Killer.cage_options(vals, cage) == [[6, 9], [7, 8]], "cage helper lists digit sets")
	vals[0] = 7
	ok(Killer.cage_options(vals, cage) == [[7, 8]], "cage helper keeps sets with placed digits")
	# Solver: rows as cages, no givens -> many solutions; a bad sum -> none.
	var rows: Array = []
	for r in 9:
		var cells := PackedInt32Array()
		for c in 9:
			cells.append(r * 9 + c)
		rows.append({"sum": 45, "cells": cells})
	var ks := KillerSolver.new()
	ok(ks.count_solutions(Sudoku.empty(), rows, 2) == 2, "killer solver: loose cages have many solutions")
	rows[0] = {"sum": 44, "cells": rows[0].cells}
	ok(ks.count_solutions(Sudoku.empty(), rows, 2) == 0, "killer solver: impossible cage sum has none")
	# Bank.
	var counts_ok := true
	var bad := 0
	for d in Killer.DIFFICULTIES:
		if Killer.bank_count(d) < 100:
			counts_ok = false
		for num in [1, Killer.bank_count(d) / 2, Killer.bank_count(d)]:
			var p := Killer.from_bank(d, num)
			if p.is_empty() or not Killer.validate(p.puzzle, p.solution, p.cages) or not _killer_level_ok(p, d):
				bad += 1
				print("    killer bank %s #%d bad" % [d, num])
	ok(counts_ok, "killer bank has 100+ puzzles per difficulty")
	ok(bad == 0, "sampled killer bank puzzles: one solution, valid cages, right level")
	var e := Killer.from_bank("medium", 5)
	var back := Killer.decode_entry(Killer.encode_entry(e), "medium")
	ok(back.puzzle == e.puzzle and back.solution == e.solution and Killer.encode_cages(back.cages) == Killer.encode_cages(e.cages), "killer entry round-trip")


func _killer_level_ok(p: Dictionary, d: String) -> bool:
	var cfg: Dictionary = Killer.LEVELS[d]
	var g := Sudoku.clue_count(p.puzzle)
	return Killer.largest_cage(p.cages) <= int(cfg.max_cage) and g >= int(cfg.min_givens) \
		and g <= int(cfg.max_givens) and Killer.single_count(p.cages) <= int(cfg.max_single)


func _test_killer_generator() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	for d in Killer.DIFFICULTIES:
		var good := true
		for k in (2 if d != "hard" else 1):
			var p := Killer.generate(d, r)
			if p.is_empty():
				good = false
				print("    killer generator gave up on ", d)
				break
			if not Killer.validate(p.puzzle, p.solution, p.cages) or not _killer_level_ok(p, d):
				good = false
				print("    killer %s invalid or wrong level" % d)
		ok(good, "killer generator: %s is unique and fits its level" % d)
	ok(Killer.LEVELS.hard.max_givens == 0 and Killer.LEVELS.easy.min_givens > 0, "levels: hard has no givens, easy has some")


func _test_killer_session() -> void:
	var p := Killer.from_bank("easy", 3)
	var g := GameSession.create(p.puzzle, p.solution, "easy", "killer")
	g.set_cages(p.cages)
	ok(g.is_killer() and g.cage_index(0) >= 0, "session knows its cages")
	# Put a wrong digit that repeats another digit of the same cage.
	var cage: Dictionary = {}
	for c in p.cages:
		var empty := 0
		for i in c.cells:
			if p.puzzle[i] == 0:
				empty += 1
		if c.cells.size() >= 2 and empty == c.cells.size():
			cage = c
			break
	var a: int = cage.cells[0]
	var b: int = cage.cells[1]
	g.auto_check = false
	g.input(a, p.solution[a], false)
	g.input(b, p.solution[a], false)
	ok(g.cage_conflict(b) and g.shows_error(b), "repeat inside a cage is flagged")
	g.erase(b)
	ok(g.cage_notes(b), "cage notes fill the cage")
	var sets := Killer.cage_options(g.values, cage)
	var allowed := 0
	for s in sets:
		for d in s:
			allowed |= 1 << d
	ok(g.notes[b] != 0 and g.notes[b] & ~allowed == 0 and g.notes[b] & (1 << p.solution[b]), "cage notes keep only digits the sum allows")
	var back := GameSession.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	ok(back != null and back.is_killer() and back.cages.size() == p.cages.size(), "killer game saves and resumes with cages")
	var h := GameSession.create(p.puzzle, p.solution, "easy", "killer")
	h.set_cages(p.cages)
	var guard := 0
	while not h.finished_flag and guard < 90:
		h.hint()
		guard += 1
	ok(h.won, "hints solve a killer puzzle")


# ---------------------------------------------------------------- events

func _test_events() -> void:
	ok(Seasons.active("2026-12-21").get("key", "") == "winter-2026", "Dec 21: Christmas & New Year event")
	ok(Seasons.active("2027-01-03").get("key", "") == "winter-2026", "event window crosses New Year")
	ok(Seasons.active("2027-01-15").get("id", "") == "pongal", "Jan 15: Pongal")
	ok(Seasons.active("2026-05-10").get("id", "") == "summer", "May 10: Summer")
	ok(Seasons.active("2026-11-08").get("id", "") == "deepavali" and Seasons.active("2026-11-20").is_empty(), "Deepavali window follows the festival date")
	ok(Seasons.active("2026-03-01").is_empty(), "no event in early March")
	ok(Seasons.upcoming("2026-03-01").get("id", "") == "summer", "next event after March is Summer")
	ok(Seasons.days_between("2026-12-21", "2027-01-06") == 16, "days left")
	var specs := Seasons.puzzle_specs("winter-2026")
	ok(specs.size() == Seasons.PUZZLES_PER_EVENT, "12 puzzles per event")
	ok(specs == Seasons.puzzle_specs("winter-2026") and specs != Seasons.puzzle_specs("winter-2027"), "event puzzles fixed per event key")
	var kinds := {}
	var good := true
	for sp in specs:
		kinds[sp.kind] = true
		var pz := Seasons.make_puzzle(sp)
		if pz.is_empty():
			good = false
		elif sp.kind == "killer":
			good = good and Sudoku.matches_solution(pz.puzzle, pz.solution) and Killer.cage_map(pz.cages).find(-1) == -1
		else:
			good = good and SudokuGenerator.validate(pz.puzzle, pz.solution)
	ok(good, "every event puzzle builds and is valid")
	ok(kinds.has("killer") and kinds.has("classic"), "events mix classic and killer puzzles")


func _test_medals() -> void:
	var T := Seasons.EVENT_THRESHOLDS
	ok(Seasons.medal_for(3, T) == "" and Seasons.medal_for(4, T) == "bronze" and Seasons.medal_for(8, T) == "silver" and Seasons.medal_for(12, T) == "gold", "event medal thresholds 4/8/12")
	var medals := {}
	ok(Seasons.award(medals, "event:x", "silver") and not Seasons.award(medals, "event:x", "bronze") and medals["event:x"] == "silver", "medals only upgrade")
	var events := {"winter-2026": {}}
	for k in 8:
		events["winter-2026"][str(k)] = {"time": 100}
	var daily := {}
	for d in range(3, 12):     # Dec 3..11: nine days in a row, solved on the day
		var date := "2026-12-%02d" % d
		daily[date] = {"stars": 3, "solved_on": date}
	daily["2026-12-20"] = {"stars": 3, "solved_on": "2026-12-21"}   # catch-up: doesn't count
	daily["2026-11-01"] = {"stars": 2}                               # old save, no solved_on
	var m := {}
	var won := Seasons.refresh_medals(m, events, daily)
	ok(m.get("event:winter-2026", "") == "silver", "8 event puzzles = silver")
	ok(m.get("month:2026-12", "") == "bronze", "9-day daily run in a month = bronze")
	ok(not m.has("month:2026-11"), "a single day earns no monthly medal")
	ok(won.size() == 2 and Seasons.refresh_medals(m, events, daily).is_empty(), "medals are reported once")
	ok(Seasons.month_streak(daily, 2026, 12) == 9, "catch-up solves don't extend a run")
	ok(Seasons.medal_title("event:winter-2026") == "Christmas & New Year 2026" and Seasons.medal_title("month:2026-12") == "December 2026", "medal titles")


func _test_avatars() -> void:
	var ids := Profile.ids()
	var uniq := {}
	for id in ids:
		uniq[id] = true
	ok(ids.size() >= 10 and uniq.size() == ids.size(), "10+ distinct avatars (%d)" % ids.size())
	var src := FileAccess.get_file_as_string("res://ui/avatar.gd")
	var drawn := true
	for id in ids:
		if not src.contains("func _%s(" % id) or not src.contains("\"%s\": _%s(c, s)" % [id, id]):
			drawn = false
	ok(drawn, "every avatar has its own drawing code")
	ok(Profile.is_valid("owl") and not Profile.is_valid("dragon"), "avatar ids validated")
	var m := Profile.merge("fox", 100, "owl", 200)
	ok(m.id == "owl" and m.changed, "newer cloud avatar wins")
	m = Profile.merge("cat", 300, "owl", 200)
	ok(m.id == "cat" and not m.changed, "newer local avatar is kept")
	m = Profile.merge("cat", 0, "dragon", 999)
	ok(m.id == "cat" and not m.changed, "unknown cloud avatar ignored")
