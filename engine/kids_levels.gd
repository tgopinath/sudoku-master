class_name KidsLevels
## Kids mode: a level path that grows from "one missing number" to a full Sudoku.
##
## Every level is a small grid of R×C cells holding the digits 1..N, with a set of
## rules (units): rows, columns and/or boxes that must hold each digit once.
## Gaps are chosen so the grid can always be finished with simple steps only
## (a cell with one possible digit, or a digit with one possible cell), so a child
## never has to guess. Progress: 2 stars on a level opens the next one.

## kind: "row" = one row of N; "box" = one box of N; "grid" = full N×N Sudoku.
const WORLDS := [
	{"name": "Number Line", "color": "f9c74f", "tip": "Every number shows up once. Find the one that's missing!"},
	{"name": "Little Box", "color": "90be6d", "tip": "A box holds every number once, just like the line."},
	{"name": "Mini Sudoku", "color": "4cc9f0", "tip": "Now each row, each column and each box needs every number once."},
	{"name": "Bigger Sudoku", "color": "f8961e", "tip": "Six numbers now. Look along the row, then down the column."},
	{"name": "Real Sudoku", "color": "b388eb", "tip": "The real thing! Numbers 1 to 9. You've trained for this."},
]

const LEVELS := [
	# Number Line (a single row or box can only have one gap, or it has two answers)
	{"world": 0, "kind": "row", "n": 3, "gaps": 1},
	{"world": 0, "kind": "row", "n": 4, "gaps": 1},
	{"world": 0, "kind": "row", "n": 6, "gaps": 1},
	{"world": 0, "kind": "row", "n": 9, "gaps": 1},
	# Little Box
	{"world": 1, "kind": "box", "n": 4, "br": 2, "bc": 2, "gaps": 1},
	{"world": 1, "kind": "box", "n": 6, "br": 2, "bc": 3, "gaps": 1},
	{"world": 1, "kind": "box", "n": 9, "br": 3, "bc": 3, "gaps": 1},
	# Mini Sudoku 4×4
	{"world": 2, "kind": "grid", "n": 4, "br": 2, "bc": 2, "gaps": 1},
	{"world": 2, "kind": "grid", "n": 4, "br": 2, "bc": 2, "gaps": 3},
	{"world": 2, "kind": "grid", "n": 4, "br": 2, "bc": 2, "gaps": 6},
	{"world": 2, "kind": "grid", "n": 4, "br": 2, "bc": 2, "gaps": 8},
	# 6×6 (boxes of 2 rows × 3 columns)
	{"world": 3, "kind": "grid", "n": 6, "br": 2, "bc": 3, "gaps": 5},
	{"world": 3, "kind": "grid", "n": 6, "br": 2, "bc": 3, "gaps": 9},
	{"world": 3, "kind": "grid", "n": 6, "br": 2, "bc": 3, "gaps": 13},
	{"world": 3, "kind": "grid", "n": 6, "br": 2, "bc": 3, "gaps": 17},
	# 9×9
	{"world": 4, "kind": "grid", "n": 9, "br": 3, "bc": 3, "gaps": 12},
	{"world": 4, "kind": "grid", "n": 9, "br": 3, "bc": 3, "gaps": 20},
	{"world": 4, "kind": "grid", "n": 9, "br": 3, "bc": 3, "gaps": 28},
	{"world": 4, "kind": "grid", "n": 9, "br": 3, "bc": 3, "gaps": 36},
]

const PASS_STARS := 2


static func stars_for(mistakes: int) -> int:
	## Friendly scoring: a perfect round is 3 stars, one or two slips still pass.
	if mistakes == 0:
		return 3
	if mistakes <= 2:
		return 2
	return 1


# ---------------------------------------------------------------- progress

static func _store() -> Node:
	# Looked up at runtime so this file also loads in the headless test runner.
	return (Engine.get_main_loop() as SceneTree).root.get_node("Store")


static func _save() -> Dictionary:
	var s: Dictionary = _store().section("kids")
	if not s.has("stars"):
		s["stars"] = {}
	return s


static func stars(level: int) -> int:
	return int(_save().stars.get(str(level), 0))


static func record(level: int, got: int) -> bool:
	## Keeps the best result. Returns true when this result opened a new level.
	var before := stars(level)
	if got > before:
		_save().stars[str(level)] = got
		_store().mark_dirty()
	return before < PASS_STARS and got >= PASS_STARS and level + 1 < LEVELS.size()


static func unlocked(level: int) -> bool:
	return level == 0 or stars(level - 1) >= PASS_STARS


static func current_level() -> int:
	## The first level that isn't passed yet (or the last one).
	for i in LEVELS.size():
		if stars(i) < PASS_STARS:
			return i
	return LEVELS.size() - 1


static func total_stars() -> int:
	var t := 0
	for i in LEVELS.size():
		t += stars(i)
	return t


static func tries(level: int) -> int:
	return int(_save().get("tries", {}).get(str(level), 0))


static func add_try(level: int) -> void:
	var s := _save()
	if not s.has("tries"):
		s["tries"] = {}
	s.tries[str(level)] = tries(level) + 1
	_store().mark_dirty()


# ---------------------------------------------------------------- puzzles

## Returns {rows, cols, n, br, bc, solution: Array, values: Array (0 = gap), units: Array}.
static func make(level: int) -> Dictionary:
	var L: Dictionary = LEVELS[level]
	var n: int = L.n
	var p := {"n": n, "br": int(L.get("br", 1)), "bc": int(L.get("bc", n))}
	match L.kind:
		"row":
			p.rows = 1
			p.cols = n
			p.solution = _shuffled(n)
		"box":
			p.rows = p.br
			p.cols = p.bc
			p.solution = _shuffled(n)
		_:
			p.rows = n
			p.cols = n
			p.solution = _full_grid(n, p.br, p.bc)
	p.units = _units(L.kind, p.rows, p.cols, p.br, p.bc)
	p.values = _carve(p.solution, p.units, n, int(L.gaps))
	return p


static func _shuffled(n: int) -> Array:
	var a := range(1, n + 1)
	a.shuffle()
	return a


static func _full_grid(n: int, br: int, bc: int) -> Array:
	# Pattern grid, then shuffles that keep it valid: rows inside a band, bands,
	# columns inside a stack, stacks, and relabelling the digits.
	var rows := []
	var bands := range(n / br)
	bands.shuffle()
	for b in bands:
		var inner := range(br)
		inner.shuffle()
		for r in inner:
			rows.append(b * br + r)
	var cols := []
	var stacks := range(n / bc)
	stacks.shuffle()
	for s in stacks:
		var inner := range(bc)
		inner.shuffle()
		for c in inner:
			cols.append(s * bc + c)
	var relabel := _shuffled(n)
	var out := []
	for r in n:
		for c in n:
			var rr: int = rows[r]
			var cc: int = cols[c]
			var v: int = (bc * (rr % br) + rr / br + cc) % n
			out.append(relabel[v])
	return out


static func _units(kind: String, rows: int, cols: int, br: int, bc: int) -> Array:
	var units := []
	if kind == "row" or kind == "box":
		units.append(range(rows * cols))
		return units
	for r in rows:
		var u := []
		for c in cols:
			u.append(r * cols + c)
		units.append(u)
	for c in cols:
		var u := []
		for r in rows:
			u.append(r * cols + c)
		units.append(u)
	for b0 in range(0, rows, br):
		for b1 in range(0, cols, bc):
			var u := []
			for r in br:
				for c in bc:
					u.append((b0 + r) * cols + b1 + c)
			units.append(u)
	return units


static func peers_of(units: Array, size: int) -> Array:
	## peers[i] = every other cell that shares a row, column or box with i.
	var peers := []
	for i in size:
		var seen := {}
		for u in units:
			if i in u:
				for j in u:
					if j != i:
						seen[j] = true
		peers.append(seen.keys())
	return peers


static func _carve(solution: Array, units: Array, n: int, gaps: int) -> Array:
	var values := solution.duplicate()
	var peers := peers_of(units, values.size())
	var order := range(values.size())
	order.shuffle()
	var made := 0
	for i in order:
		if made >= gaps:
			break
		var keep: int = values[i]
		values[i] = 0
		if solvable_by_singles(values, units, n, peers):
			made += 1
		else:
			values[i] = keep
	return values


static func _mask(v: Array, peers: Array, i: int, n: int) -> int:
	var m := ((1 << n) - 1) << 1
	for j in peers[i]:
		if v[j] != 0:
			m &= ~(1 << v[j])
	return m


static func candidates(values: Array, units: Array, i: int, n: int) -> Array:
	var m := _mask(values, peers_of(units, values.size()), i, n)
	var out := []
	for d in range(1, n + 1):
		if m & (1 << d):
			out.append(d)
	return out


static func solvable_by_singles(start: Array, units: Array, n: int, peers: Array = []) -> bool:
	## True if the gaps can be filled using only naked and hidden singles.
	if peers.is_empty():
		peers = peers_of(units, start.size())
	var v := start.duplicate()
	var progress := true
	while progress:
		progress = false
		var masks := []
		masks.resize(v.size())
		for i in v.size():
			masks[i] = _mask(v, peers, i, n) if v[i] == 0 else 0
		for i in v.size():
			var m: int = masks[i]
			if v[i] == 0 and m != 0 and (m & (m - 1)) == 0:
				v[i] = int(log(m) / log(2) + 0.5)
				progress = true
		if progress:
			continue
		for u in units:
			for d in range(1, n + 1):
				var bit := 1 << d
				var spot := -1
				var count := 0
				for j in u:
					if v[j] == d:
						count = -100
						break
					if v[j] == 0 and masks[j] & bit:
						count += 1
						spot = j
				if count == 1:
					v[spot] = d
					progress = true
	return not (0 in v)


static func next_easy_cell(values: Array, units: Array, n: int) -> Dictionary:
	## For the helper: a gap whose digit can be worked out right now, {i, d}.
	var peers := peers_of(units, values.size())
	for i in values.size():
		if values[i] == 0:
			var m := _mask(values, peers, i, n)
			if m != 0 and (m & (m - 1)) == 0:
				return {"i": i, "d": int(log(m) / log(2) + 0.5)}
	return {}
