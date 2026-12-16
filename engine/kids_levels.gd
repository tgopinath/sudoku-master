class_name KidsLevels
## Kids mode: a level path that grows from "one missing number" to a full Sudoku.
##
## Every level is a small grid of R×C cells holding the digits 1..N, with a set of
## rules (units): rows, columns and/or boxes that must hold each digit once.
## Gaps are chosen so the grid can always be finished with simple steps only
## (a cell with one possible digit, or a digit with one possible cell), so a child
## never has to guess. Progress: 2 stars on a level opens the next one in its
## world; passing `need` levels of a world opens the next world.

## kind: "row" / "col" = one line of N; "box" = one box of N; "square" = N×N where
## rows and columns hold every number once (no boxes); "grid" = full N×N Sudoku.
## need = levels a child must pass (2+ stars) in the world before to open this one.
const WORLDS := [
	{"name": "Number Line", "color": "f9c74f", "need": 0, "tip": "Every number shows up once. Find the one that's missing!"},
	{"name": "Little Box", "color": "90be6d", "need": 5, "tip": "A box holds every number once, just like the line."},
	{"name": "Number Square", "color": "f28482", "need": 4, "tip": "Each row and each column holds every number once."},
	{"name": "Mini Sudoku", "color": "4cc9f0", "need": 4, "tip": "Now rows, columns and boxes all need every number once."},
	{"name": "Bigger Sudoku", "color": "f8961e", "need": 5, "tip": "Six numbers now. Look along the row, then down the column."},
	{"name": "Real Sudoku", "color": "b388eb", "need": 5, "tip": "The real thing! Numbers 1 to 9. You've trained for this."},
	{"name": "Sudoku Champion", "color": "43aa8b", "need": 5, "tip": "Lots of gaps. Find the easy ones first, then the rest get easier."},
]

static var LEVELS: Array = _build_levels()


static func _build_levels() -> Array:
	var out := []
	# A single line or box can only have one gap, or it would have two answers.
	for spec in [["row", 3], ["row", 4], ["row", 5], ["col", 5], ["row", 6], ["col", 7], ["row", 8], ["row", 9]]:
		out.append({"world": 0, "kind": spec[0], "n": spec[1], "gaps": 1})
	for b in [[2, 2], [2, 3], [3, 2], [3, 3], [3, 3], [3, 3]]:
		out.append({"world": 1, "kind": "box", "n": b[0] * b[1], "br": b[0], "bc": b[1], "gaps": 1})
	for q in [[3, 1], [3, 2], [3, 3], [3, 4], [4, 3], [4, 6]]:
		out.append({"world": 2, "kind": "square", "n": q[0], "br": 1, "bc": q[0], "gaps": q[1]})
	for g in [1, 2, 3, 4, 5, 6, 7, 8]:
		out.append({"world": 3, "kind": "grid", "n": 4, "br": 2, "bc": 2, "gaps": g})
	for g in [4, 6, 8, 10, 12, 14, 16, 18]:
		out.append({"world": 4, "kind": "grid", "n": 6, "br": 2, "bc": 3, "gaps": g})
	for g in [8, 12, 16, 20, 24, 28, 32, 36]:
		out.append({"world": 5, "kind": "grid", "n": 9, "br": 3, "bc": 3, "gaps": g})
	for g in [38, 40, 42, 44, 46, 48]:
		out.append({"world": 6, "kind": "grid", "n": 9, "br": 3, "bc": 3, "gaps": g})
	return out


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
	if not s.has("stars_v2"):   # v2: 7 worlds / 50 levels (v1 indexes no longer match)
		s["stars_v2"] = {}
	return s


static func stars(level: int) -> int:
	return int(_save().stars_v2.get(str(level), 0))


static func passed(level: int) -> bool:
	return stars(level) >= PASS_STARS


static func levels_in(world: int) -> Array:
	var out := []
	for i in LEVELS.size():
		if LEVELS[i].world == world:
			out.append(i)
	return out


static func passed_in(world: int) -> int:
	var n := 0
	for i in levels_in(world):
		if passed(i):
			n += 1
	return n


static func world_unlocked(world: int) -> bool:
	return world == 0 or passed_in(world - 1) >= int(WORLDS[world].need)


static func unlocked(level: int) -> bool:
	## A world opens after `need` passes in the world before; inside a world,
	## each level opens when the one before it has 2 stars.
	var w: int = LEVELS[level].world
	if not world_unlocked(w):
		return false
	return levels_in(w)[0] == level or passed(level - 1)


static func record(level: int, got: int) -> Dictionary:
	## Keeps the best result. Returns {next: level opened now or -1, world: world opened now or -1}.
	var worlds_before := []
	for w in WORLDS.size():
		worlds_before.append(world_unlocked(w))
	var next_before := level + 1 < LEVELS.size() and unlocked(level + 1)
	if got > stars(level):
		_save().stars_v2[str(level)] = got
		_store().mark_dirty()
	var out := {"next": -1, "world": -1}
	if level + 1 < LEVELS.size() and not next_before and unlocked(level + 1):
		out.next = level + 1
	for w in WORLDS.size():
		if not worlds_before[w] and world_unlocked(w):
			out.world = w
	return out


static func next_level(level: int) -> int:
	## Where "keep playing" goes after a pass: the next level, if it's open.
	if level + 1 < LEVELS.size() and unlocked(level + 1):
		return level + 1
	return -1


static func current_level() -> int:
	## The first open level that isn't passed yet (or the last open one).
	var last := 0
	for i in LEVELS.size():
		if unlocked(i):
			last = i
			if not passed(i):
				return i
	return last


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
		"col":
			p.rows = n
			p.cols = 1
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
	# Big levels: if this shuffle can't give that many easy gaps, try a new grid.
	var tries := 0
	while p.values.count(0) < int(L.gaps) and tries < 30 and L.kind in ["grid", "square"]:
		tries += 1
		p.solution = _full_grid(n, p.br, p.bc)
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
	if kind in ["row", "col", "box"]:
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
	if kind != "grid":   # a Number Square has rows and columns only
		return units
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
