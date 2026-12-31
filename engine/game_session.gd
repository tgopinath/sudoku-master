class_name GameSession
extends RefCounted
## One puzzle being played: values, notes, mistakes, timer, undo/redo,
## hints, completion. Pure model — no UI — so it is unit-testable.

signal board_changed
signal mistake_made(index: int)
signal units_completed(units: Array)
signal finished(won: bool)

var puzzle := PackedInt32Array()     # givens (0 = empty)
var solution := PackedInt32Array()
var values := PackedInt32Array()     # givens + player digits
var notes := PackedInt32Array()      # candidate bitmasks
var hinted := {}                     # index -> true, cells filled by hints
var cages: Array = []                # Killer Sudoku: [{sum, cells}] (empty = classic)
var label := ""                      # e.g. "Hard #1234" or an event puzzle's title
var _cmap := PackedInt32Array()      # cell -> cage index (Killer)

var difficulty := "easy"
var mode := "classic"
var key := ""                        # daily date / weekly key / "" for random
var elapsed := 0.0
var time_limit := 0.0                # Time Attack: seconds (0 = none)
var time_bonus := 0.0
var mistakes := 0
var max_mistakes := 5                # lives per puzzle (0 = unlimited)
var hints_used := 0
var used_notes := false
var auto_check := true
var auto_remove_notes := true
var finished_flag := false
var won := false
var started := false                 # first input made (stats counted)

var _undo: Array = []                # each entry: Array of [i, old_v, old_n, new_v, new_n]
var _redo: Array = []


## Time Attack clock in seconds, before the 5 s earned per right digit.
## Beginner allows about 25 s for each of its ~40 empty cells.
const TIME_LIMITS := {"beginner": 900.0, "easy": 1080.0, "medium": 1500.0, "hard": 2100.0,
	"expert": 2700.0, "master": 3600.0}


static func create(p: PackedInt32Array, s: PackedInt32Array, diff: String, game_mode: String) -> GameSession:
	var g := GameSession.new()
	g.puzzle = p.duplicate()
	g.solution = s.duplicate()
	g.values = p.duplicate()
	g.notes = PackedInt32Array()
	g.notes.resize(81)
	g.difficulty = diff
	g.mode = game_mode
	match game_mode:
		"mistake_free":
			g.max_mistakes = 1
		"time_attack":
			g.time_limit = TIME_LIMITS.get(diff, 1200.0)
	return g


func set_cages(c: Array) -> void:
	cages = c
	_cmap = Killer.cage_map(c) if not c.is_empty() else PackedInt32Array()


# ---------------- queries ----------------

func is_killer() -> bool:
	return not cages.is_empty()


func cage_index(i: int) -> int:
	return _cmap[i] if is_killer() and i >= 0 and i < 81 else -1


func cage_at(i: int) -> Dictionary:
	var k := cage_index(i)
	return cages[k] if k >= 0 else {}


func cage_conflict(i: int) -> bool:
	## Killer: the digit repeats inside its cage, or the cage is full and its
	## digits don't add up to the cage sum (or already go over it).
	var k := cage_index(i)
	if k < 0 or values[i] == 0:
		return false
	var total := 0
	var full := true
	for j in cages[k].cells:
		if values[j] == 0:
			full = false
		else:
			total += values[j]
			if j != i and values[j] == values[i]:
				return true
	return total > int(cages[k].sum) or (full and total != int(cages[k].sum))


func candidates_at(i: int) -> int:
	## Legal digits for an empty cell (Killer: narrowed by the cage sum).
	if is_killer():
		return Killer.cell_candidates(values, cages, _cmap, i)
	return Sudoku.candidates(values, i)


func is_given(i: int) -> bool:
	return puzzle[i] != 0


func is_wrong(i: int) -> bool:
	return values[i] != 0 and values[i] != solution[i]


func shows_error(i: int) -> bool:
	## Red digit: wrong vs solution (auto-check on) or breaks a Sudoku rule.
	if values[i] == 0 or is_given(i):
		return false
	if auto_check and is_wrong(i):
		return true
	return Sudoku.conflicts_at(values, i) or cage_conflict(i)


func digit_count(d: int) -> int:
	## Correctly placed copies of d (drives the keypad "remaining" state).
	var n := 0
	for i in 81:
		if values[i] == d and solution[i] == d:
			n += 1
	return n


func empty_count() -> int:
	var n := 0
	for i in 81:
		if values[i] == 0:
			n += 1
	return n


func progress() -> float:
	var givens := Sudoku.clue_count(puzzle)
	var correct := 0
	for i in 81:
		if not is_given(i) and values[i] == solution[i]:
			correct += 1
	return float(correct) / maxf(1.0, 81.0 - givens)


func time_left() -> float:
	return maxf(0.0, time_limit + time_bonus - elapsed) if time_limit > 0 else 0.0


func can_undo() -> bool:
	return not _undo.is_empty() and not finished_flag


func can_redo() -> bool:
	return not _redo.is_empty() and not finished_flag


# ---------------- actions ----------------

func tick(delta: float) -> void:
	if finished_flag:
		return
	elapsed += delta
	if time_limit > 0 and time_left() <= 0.0:
		_finish(false)


func input(i: int, d: int, note_mode: bool) -> Dictionary:
	## Returns {kind: "ignored"|"note"|"placed"|"wrong", units: [...]}.
	if finished_flag or i < 0 or i > 80 or is_given(i) or d < 1 or d > 9:
		return {"kind": "ignored"}
	started = true
	if note_mode:
		if values[i] != 0:
			return {"kind": "ignored"}
		used_notes = true
		_commit([[i, values[i], notes[i], 0, notes[i] ^ (1 << d)]])
		return {"kind": "note"}
	if values[i] == d:
		return {"kind": "ignored"}
	var changes: Array = [[i, values[i], notes[i], d, 0]]
	var correct := d == solution[i]
	if auto_remove_notes and (correct or not auto_check):
		var bit := 1 << d
		for p in Sudoku.PEERS[i]:
			if values[p] == 0 and notes[p] & bit:
				changes.append([p, 0, notes[p], 0, notes[p] & ~bit])
	_commit(changes)
	var result := {"kind": "placed", "units": []}
	if not correct and auto_check:
		mistakes += 1
		result.kind = "wrong"
		mistake_made.emit(i)
		if max_mistakes > 0 and mistakes >= max_mistakes:
			_finish(false)
			return result
	if correct:
		if time_limit > 0:
			time_bonus += 5.0
		result.units = _completed_units_at(i)
		if not result.units.is_empty():
			units_completed.emit(result.units)
	_check_complete()
	return result


func erase(i: int) -> bool:
	if finished_flag or is_given(i):
		return false
	if values[i] == 0 and notes[i] == 0:
		return false
	if hinted.has(i):
		return false
	_commit([[i, values[i], notes[i], 0, 0]])
	return true


func undo() -> bool:
	if not can_undo():
		return false
	var entry: Array = _undo.pop_back()
	for ch in entry:
		values[ch[0]] = ch[1]
		notes[ch[0]] = ch[2]
	_redo.append(entry)
	board_changed.emit()
	return true


func redo() -> bool:
	if not can_redo():
		return false
	var entry: Array = _redo.pop_back()
	for ch in entry:
		values[ch[0]] = ch[3]
		notes[ch[0]] = ch[4]
	_undo.append(entry)
	board_changed.emit()
	_check_complete()
	return true


func hint(selected := -1) -> Dictionary:
	## Fills one cell. Priority: fix a wrong digit → logical single
	## (prefer the selected cell) → reveal the most constrained cell.
	if finished_flag:
		return {}
	var info := {}
	for i in 81:
		if not is_given(i) and is_wrong(i):
			info = {"index": i, "digit": solution[i], "technique": "Correction",
				"text": "This digit was wrong — here is the correct one."}
			break
	if info.is_empty() and selected >= 0 and values[selected] == 0:
		var logic := LogicSolver.new()
		var step := logic.hint_step(values)
		if not step.is_empty() and step.index == selected:
			info = step
	if info.is_empty():
		info = LogicSolver.new().hint_step(values)
	if info.is_empty() or solution[info.index] != info.digit:
		var best := -1
		var best_n := 10
		for i in 81:
			if values[i] == 0:
				var n := Sudoku.BITS[candidates_at(i)]
				if n < best_n or (n == best_n and i == selected):
					best_n = n
					best = i
		if best < 0:
			return {}
		info = {"index": best, "digit": solution[best], "technique": "Reveal",
			"text": "This cell is the most constrained one — it is %s." % Sudoku.sym(solution[best])}
		if is_killer():
			var cage := cage_at(best)
			if best_n == 1:
				info.technique = "Cage sum"
				info.text = "Only %s fits here: the row, column, box and the %d-cage leave nothing else." % [Sudoku.sym(solution[best]), cage.sum]
			else:
				info.text = "In the %d-cage of %d cells this cell has the fewest options — it is %s." % [cage.sum, cage.cells.size(), Sudoku.sym(solution[best])]
	var i: int = info.index
	var d: int = info.digit
	var changes: Array = [[i, values[i], notes[i], d, 0]]
	var bit := 1 << d
	for p in Sudoku.PEERS[i]:
		if values[p] == 0 and notes[p] & bit:
			changes.append([p, 0, notes[p], 0, notes[p] & ~bit])
	for ch in changes:
		values[ch[0]] = ch[3]
		notes[ch[0]] = ch[4]
	# Hints are permanent: clear history so undo can't step into a broken state.
	_undo.clear()
	_redo.clear()
	hinted[i] = true
	hints_used += 1
	started = true
	info["units"] = _completed_units_at(i)
	board_changed.emit()
	_check_complete()
	return info


func fill_notes() -> void:
	## Auto-fill every empty cell with its legal candidates (undoable).
	var changes: Array = []
	for i in 81:
		if values[i] == 0:
			var m := candidates_at(i)
			if m != notes[i]:
				changes.append([i, 0, notes[i], 0, m])
	if not changes.is_empty():
		used_notes = true
		_commit(changes)


func cage_notes(i: int) -> bool:
	## Killer cage helper: fill the notes of every empty cell in the cage of
	## cell i with the digits its cage sum still allows (undoable).
	var k := cage_index(i)
	if k < 0 or finished_flag:
		return false
	var changes: Array = []
	for j in cages[k].cells:
		if values[j] == 0:
			var m := candidates_at(j)
			if m != notes[j]:
				changes.append([j, 0, notes[j], 0, m])
	if changes.is_empty():
		return false
	used_notes = true
	_commit(changes)
	return true


func restart() -> void:
	values = puzzle.duplicate()
	notes = PackedInt32Array()
	notes.resize(81)
	hinted.clear()
	_undo.clear()
	_redo.clear()
	elapsed = 0.0
	time_bonus = 0.0
	mistakes = 0
	hints_used = 0
	finished_flag = false
	won = false
	board_changed.emit()


# ---------------- internals ----------------

func _commit(changes: Array) -> void:
	for ch in changes:
		values[ch[0]] = ch[3]
		notes[ch[0]] = ch[4]
	_undo.append(changes)
	if _undo.size() > 500:
		_undo.pop_front()
	_redo.clear()
	board_changed.emit()


func _completed_units_at(i: int) -> Array:
	var out: Array = []
	for u in Sudoku.CELL_UNITS[i]:
		var ok := true
		for j in Sudoku.UNITS[u]:
			if values[j] != solution[j]:
				ok = false
				break
		if ok:
			out.append(u)
	return out


func _check_complete() -> void:
	if finished_flag:
		return
	for i in 81:
		if values[i] != solution[i]:
			return
	_finish(true)


func board_full_but_wrong() -> bool:
	return empty_count() == 0 and not won


func _finish(w: bool) -> void:
	finished_flag = true
	won = w
	finished.emit(w)


# ---------------- persistence ----------------

func to_dict() -> Dictionary:
	return {
		"puzzle": Sudoku.to_string_grid(puzzle), "solution": Sudoku.to_string_grid(solution),
		"values": Sudoku.to_string_grid(values), "notes": Array(notes),
		"hinted": hinted.keys(), "difficulty": difficulty, "mode": mode, "key": key,
		"elapsed": elapsed, "time_limit": time_limit, "time_bonus": time_bonus,
		"mistakes": mistakes, "max_mistakes": max_mistakes, "hints_used": hints_used,
		"used_notes": used_notes, "started": started,
		"cages": Killer.encode_cages(cages), "label": label,
	}


static func from_dict(d: Dictionary) -> GameSession:
	for k in ["puzzle", "solution", "values"]:
		if not d.has(k) or typeof(d[k]) != TYPE_STRING or String(d[k]).length() != 81:
			return null
	var g := GameSession.new()
	g.puzzle = Sudoku.from_string(d.puzzle)
	g.solution = Sudoku.from_string(d.solution)
	g.values = Sudoku.from_string(d.values)
	g.notes = PackedInt32Array(d.get("notes", []))
	if g.notes.size() != 81:
		g.notes.resize(81)
	for k in d.get("hinted", []):
		g.hinted[int(k)] = true
	g.difficulty = d.get("difficulty", "easy")
	g.mode = d.get("mode", "classic")
	g.key = d.get("key", "")
	g.elapsed = float(d.get("elapsed", 0.0))
	g.time_limit = float(d.get("time_limit", 0.0))
	if g.time_limit > 0:   # games saved with the older, shorter clocks get the new one
		g.time_limit = maxf(g.time_limit, TIME_LIMITS.get(g.difficulty, 0.0))
	g.time_bonus = float(d.get("time_bonus", 0.0))
	g.mistakes = int(d.get("mistakes", 0))
	g.max_mistakes = int(d.get("max_mistakes", 3))
	g.hints_used = int(d.get("hints_used", 0))
	g.used_notes = bool(d.get("used_notes", false))
	g.started = bool(d.get("started", false))
	g.label = String(d.get("label", ""))
	if not Sudoku.is_complete_solution(g.solution) or not Sudoku.matches_solution(g.puzzle, g.solution):
		return null
	var cg := Killer.decode_cages(d.get("cages", []))
	if not cg.is_empty():
		var covered := 0
		for c in cg:
			covered += c.cells.size()
		if covered != 81:
			return null
		g.set_cages(cg)
	return g
