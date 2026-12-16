class_name LogicSolver
extends RefCounted
## Human-style solver used to grade puzzles and to produce hints.
## It only applies deductions a person can make (no guessing), so the
## hardest technique needed tells us how hard a puzzle feels.
##
## Technique levels:
##   1  singles (full house, hidden single, naked single)
##   2  locked candidates (pointing / claiming)
##   3  naked & hidden pairs
##   4  naked & hidden triples
##   5  X-Wing, Swordfish, XY-Wing
##   9  not solvable with the above (requires chains / trial) — "Master"

const TECH := {
	"full_house": {"level": 1, "score": 1, "name": "Last digit"},
	"hidden_single": {"level": 1, "score": 2, "name": "Hidden single"},
	"naked_single": {"level": 1, "score": 3, "name": "Naked single"},
	"locked": {"level": 2, "score": 12, "name": "Locked candidates"},
	"naked_pair": {"level": 3, "score": 20, "name": "Naked pair"},
	"hidden_pair": {"level": 3, "score": 25, "name": "Hidden pair"},
	"naked_triple": {"level": 4, "score": 35, "name": "Naked triple"},
	"hidden_triple": {"level": 4, "score": 40, "name": "Hidden triple"},
	"x_wing": {"level": 5, "score": 60, "name": "X-Wing"},
	"xy_wing": {"level": 5, "score": 70, "name": "XY-Wing"},
	"swordfish": {"level": 5, "score": 80, "name": "Swordfish"},
}

var v := PackedInt32Array()   # values
var c := PackedInt32Array()   # candidate masks
var max_level := 0
var score := 0
var used := {}
var contradiction := false

var _U: Array = Sudoku.UNITS
var _P: Array = Sudoku.PEERS
var _BITS := Sudoku.BITS


func _init_from(grid: PackedInt32Array) -> void:
	v = grid.duplicate()
	c = PackedInt32Array()
	c.resize(81)
	for i in 81:
		c[i] = Sudoku.candidates(v, i) if v[i] == 0 else 0
	max_level = 0
	score = 0
	used = {}
	contradiction = false


func _use(t: String) -> void:
	used[t] = int(used.get(t, 0)) + 1
	max_level = maxi(max_level, TECH[t].level)
	score += TECH[t].score


func _place(i: int, d: int) -> void:
	v[i] = d
	c[i] = 0
	var nb := ~(1 << d)
	for p in _P[i]:
		c[p] &= nb


func _remaining() -> int:
	var n := 0
	for x in v:
		if x == 0:
			n += 1
	return n


# ---------------- grading ----------------

func rate(grid: PackedInt32Array) -> Dictionary:
	_init_from(grid)
	while _remaining() > 0 and not contradiction:
		if not _step():
			break
	var solved := _remaining() == 0 and not contradiction
	return {
		"solved": solved,
		"level": max_level if solved else 9,
		"score": score if solved else score + 400,
		"used": used,
		"clues": Sudoku.clue_count(grid),
	}


func _step() -> bool:
	return _singles() or _locked() or _naked_subset(2) or _hidden_subset(2) \
		or _naked_subset(3) or _hidden_subset(3) or _fish(2) or _xy_wing() or _fish(3)


func audit(grid: PackedInt32Array, solution: PackedInt32Array) -> String:
	## Test helper: applies techniques one at a time and checks that no step
	## ever places a wrong digit or eliminates the true candidate.
	_init_from(grid)
	while _remaining() > 0 and not contradiction:
		var before := used.duplicate()
		if not _step():
			break
		for i in 81:
			if v[i] != 0 and v[i] != solution[i]:
				return "wrong placement at %d after %s" % [i, _diff_used(before)]
			if v[i] == 0 and not (c[i] & (1 << solution[i])):
				return "removed true candidate at %d after %s" % [i, _diff_used(before)]
	if contradiction:
		return "contradiction"
	return ""


func _diff_used(before: Dictionary) -> String:
	for k in used.keys():
		if int(used[k]) != int(before.get(k, 0)):
			return k
	return "?"


func singles_solvable(grid: PackedInt32Array) -> bool:
	_init_from(grid)
	while _remaining() > 0 and not contradiction:
		if not _singles():
			break
	return _remaining() == 0 and not contradiction


# ---------------- techniques ----------------

func _singles() -> bool:
	# Full house / hidden single per unit (boxes first: easiest to spot).
	for ui in [18, 19, 20, 21, 22, 23, 24, 25, 26, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]:
		var unit: PackedInt32Array = _U[ui]
		var placed := 0
		var empties := 0
		for i in unit:
			if v[i]:
				placed |= 1 << v[i]
			else:
				empties += 1
		if empties == 0:
			continue
		for d in range(1, 10):
			var bit := 1 << d
			if placed & bit:
				continue
			var pos := -1
			var n := 0
			for i in unit:
				if c[i] & bit:
					n += 1
					pos = i
					if n > 1:
						break
			if n == 0:
				contradiction = true
				return false
			if n == 1:
				_use("full_house" if empties == 1 else "hidden_single")
				_place(pos, d)
				return true
	for i in 81:
		if v[i] == 0:
			var n := _BITS[c[i]]
			if n == 0:
				contradiction = true
				return false
			if n == 1:
				_use("naked_single")
				_place(i, Sudoku.DIGIT[c[i]])
				return true
	return false


func _locked() -> bool:
	var R := Sudoku.ROW
	var C := Sudoku.COL
	var B := Sudoku.BOX
	for d in range(1, 10):
		var bit := 1 << d
		# Pointing: candidates in a box confined to one row/col.
		for b in 9:
			var unit: PackedInt32Array = _U[18 + b]
			var row := -1
			var col := -1
			var n := 0
			var same_r := true
			var same_c := true
			for i in unit:
				if c[i] & bit:
					if n == 0:
						row = R[i]; col = C[i]
					else:
						if R[i] != row: same_r = false
						if C[i] != col: same_c = false
					n += 1
			if n < 2:
				continue
			var line := -1
			if same_r:
				line = row
			elif same_c:
				line = 9 + col
			if line >= 0:
				var hit := false
				for j in _U[line]:
					if B[j] != b and c[j] & bit:
						c[j] &= ~bit
						hit = true
				if hit:
					_use("locked")
					return true
		# Claiming: candidates in a row/col confined to one box.
		for li in 18:
			var box := -1
			var n := 0
			var same := true
			for i in _U[li]:
				if c[i] & bit:
					if n == 0:
						box = B[i]
					elif B[i] != box:
						same = false
					n += 1
			if n < 2 or not same:
				continue
			var hit := false
			for j in _U[18 + box]:
				var in_line := (R[j] == li) if li < 9 else (C[j] == li - 9)
				if not in_line and c[j] & bit:
					c[j] &= ~bit
					hit = true
			if hit:
				_use("locked")
				return true
	return false


func _naked_subset(k: int) -> bool:
	for unit in _U:
		var cells: Array = []
		for i in unit:
			if v[i] == 0 and _BITS[c[i]] >= 2 and _BITS[c[i]] <= k:
				cells.append(i)
		if cells.size() < k:
			continue
		for combo in _combos(cells.size(), k):
			var union := 0
			for idx in combo:
				union |= c[cells[idx]]
			if _BITS[union] != k:
				continue
			var members := {}
			for idx in combo:
				members[cells[idx]] = true
			var hit := false
			for j in unit:
				if v[j] == 0 and not members.has(j) and c[j] & union:
					c[j] &= ~union
					hit = true
			if hit:
				_use("naked_pair" if k == 2 else "naked_triple")
				return true
	return false


func _hidden_subset(k: int) -> bool:
	for unit in _U:
		var digits: Array = []
		var pos := {}
		for d in range(1, 10):
			var m := []
			for i in unit:
				if c[i] & (1 << d):
					m.append(i)
			if m.size() >= 2 and m.size() <= k:
				digits.append(d)
				pos[d] = m
		if digits.size() < k:
			continue
		for combo in _combos(digits.size(), k):
			var cellset := {}
			var dmask := 0
			for idx in combo:
				var d: int = digits[idx]
				dmask |= 1 << d
				for i in pos[d]:
					cellset[i] = true
			if cellset.size() != k:
				continue
			var hit := false
			for i in cellset.keys():
				if c[i] & ~dmask:
					c[i] &= dmask
					hit = true
			if hit:
				_use("hidden_pair" if k == 2 else "hidden_triple")
				return true
	return false


func _fish(k: int) -> bool:
	# Rows as base sets (cover columns), then columns as base sets.
	for orient in 2:
		for d in range(1, 10):
			var bit := 1 << d
			var bases: Array = []
			var masks := {}
			for li in 9:
				var m := 0
				for pos in 9:
					var i := li * 9 + pos if orient == 0 else pos * 9 + li
					if c[i] & bit:
						m |= 1 << pos
				var n := _BITS[m << 1] if m < 512 else 0
				if n >= 2 and n <= k:
					bases.append(li)
					masks[li] = m
			if bases.size() < k:
				continue
			for combo in _combos(bases.size(), k):
				var union := 0
				var base_set := {}
				for idx in combo:
					union |= masks[bases[idx]]
					base_set[bases[idx]] = true
				if _BITS[union << 1] != k:
					continue
				var hit := false
				for pos in 9:
					if not (union & (1 << pos)):
						continue
					for li in 9:
						if base_set.has(li):
							continue
						var i := li * 9 + pos if orient == 0 else pos * 9 + li
						if c[i] & bit:
							c[i] &= ~bit
							hit = true
				if hit:
					_use("x_wing" if k == 2 else "swordfish")
					return true
	return false


func _xy_wing() -> bool:
	for pivot in 81:
		if v[pivot] != 0 or _BITS[c[pivot]] != 2:
			continue
		var pm := c[pivot]
		var wings: Array = []
		for p in _P[pivot]:
			if v[p] == 0 and _BITS[c[p]] == 2 and _BITS[c[p] & pm] == 1:
				wings.append(p)
		for a in wings.size():
			for b in range(a + 1, wings.size()):
				var w1: int = wings[a]
				var w2: int = wings[b]
				if (c[w1] & pm) == (c[w2] & pm):
					continue
				var z := c[w1] & c[w2] & ~pm
				if _BITS[z] != 1:
					continue
				var hit := false
				for j in _P[w1]:
					if j != pivot and j != w2 and v[j] == 0 and c[j] & z and _P[w2].has(j):
						c[j] &= ~z
						hit = true
				if hit:
					_use("xy_wing")
					return true
	return false


static var _combo_cache := {}

static func _combos(n: int, k: int) -> Array:
	var key := n * 10 + k
	if _combo_cache.has(key):
		return _combo_cache[key]
	var out: Array = []
	if k == 2:
		for a in n:
			for b in range(a + 1, n):
				out.append([a, b])
	else:
		for a in n:
			for b in range(a + 1, n):
				for d in range(b + 1, n):
					out.append([a, b, d])
	_combo_cache[key] = out
	return out


# ---------------- hints ----------------

func hint_step(values: PackedInt32Array) -> Dictionary:
	## Next placement a human could find, with an explanation.
	## Returns {} if no single is available.
	_init_from(values)
	var unit_names := ["row", "column", "box"]
	# Full houses and hidden singles, boxes first.
	for ui in [18, 19, 20, 21, 22, 23, 24, 25, 26, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]:
		var unit: PackedInt32Array = _U[ui]
		var placed := 0
		var empties := 0
		for i in unit:
			if v[i]:
				placed |= 1 << v[i]
			else:
				empties += 1
		if empties == 0:
			continue
		var kind: String = unit_names[ui / 9]
		for d in range(1, 10):
			var bit := 1 << d
			if placed & bit:
				continue
			var pos := -1
			var n := 0
			for i in unit:
				if c[i] & bit:
					n += 1
					pos = i
			if n == 1:
				if empties == 1:
					return {"index": pos, "digit": d, "unit": ui, "technique": "Last digit",
						"text": "This is the only empty cell in its %s — it must be %s." % [kind, Sudoku.sym(d)]}
				return {"index": pos, "digit": d, "unit": ui, "technique": "Hidden single",
					"text": "In this %s, %s can only go in this cell." % [kind, Sudoku.sym(d)]}
	for i in 81:
		if v[i] == 0 and _BITS[c[i]] == 1:
			var d := Sudoku.DIGIT[c[i]]
			return {"index": i, "digit": d, "unit": -1, "technique": "Naked single",
				"text": "Every other one already appears in this cell's row, column or box, so it must be %s." % Sudoku.sym(d)}
	return {}
