class_name Killer
## Killer Sudoku: the grid is split into cages (orthogonally connected groups
## of cells). The digits in a cage add up to the cage's sum and never repeat.
## Normal Sudoku rules still apply.
##
## A cage is {"sum": int, "cells": PackedInt32Array}. A Killer puzzle is
## {puzzle (givens, often none), solution, cages, difficulty}.
##
## Generation: random full grid → random cages grown over it → KillerSolver
## counts solutions. While there are two, the generator looks at a cell where
## the two solutions differ and either adds that cell as a given (Easy and
## Medium, within a budget) or splits its cage (Hard and Expert, which keep
## zero givens). Finally spare givens are removed while the puzzle stays
## unique. Every puzzle returned has exactly one solution.

const DIFFICULTIES := ["easy", "medium", "hard"]
const NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const BANK_PATH := "res://data/killer.json"

## Per difficulty: cage sizes to draw from (repeats = weight), the largest
## cage, free givens to start with, the fewest / most givens in the final
## puzzle, and the most single-cell cages allowed.
##   Easy:   small cages (2-3 cells) and 8+ given digits.
##   Medium: cages up to 4 cells, at most 6 givens.
##   Hard:   cages up to 5 cells, no givens at all.
const LEVELS := {
	"easy":   {"sizes": [2, 2, 2, 3, 3], "max_cage": 3, "start_givens": 12, "min_givens": 8, "max_givens": 24, "max_single": 6},
	"medium": {"sizes": [2, 2, 3, 3, 3, 4], "max_cage": 4, "start_givens": 0, "min_givens": 0, "max_givens": 6, "max_single": 4},
	"hard":   {"sizes": [2, 3, 3, 4, 4, 5], "max_cage": 5, "start_givens": 0, "min_givens": 0, "max_givens": 0, "max_single": 3},
}

## COMBOS[size][sum] -> Array of digit masks (bit d = digit d) with `size`
## distinct digits 1-9 adding up to `sum`.
static var COMBOS: Array = []
static var _union_cache := {}
static var _inter_cache := {}


static func _static_init() -> void:
	for k in 10:
		var by_sum: Array = []
		for s in 46:
			by_sum.append(PackedInt32Array())
		COMBOS.append(by_sum)
	for m in range(0, 512):
		var mask := m << 1
		var n := 0
		var s := 0
		for d in range(1, 10):
			if mask & (1 << d):
				n += 1
				s += d
		COMBOS[n][s].append(mask)


static func combos(sum: int, size: int) -> PackedInt32Array:
	if size < 0 or size > 9 or sum < 0 or sum > 45:
		return PackedInt32Array()
	return COMBOS[size][sum]


static func union_of(rem_sum: int, rem_cells: int, used: int) -> int:
	## Digits that can still go in a cage with `rem_cells` empty cells that must
	## add up to `rem_sum`, given the digits `used` already placed in it.
	if rem_cells <= 0:
		return 0
	if rem_sum < 0 or rem_sum > 45 or rem_cells > 9:
		return 0
	var key := (used << 10) | (rem_cells << 6) | rem_sum
	var hit = _union_cache.get(key)
	if hit != null:
		return hit
	var u := 0
	for m in COMBOS[rem_cells][rem_sum]:
		if m & used == 0:
			u |= m
	_union_cache[key] = u
	return u


static func inter_of(rem_sum: int, rem_cells: int, used: int) -> int:
	## Digits that every remaining combination of the cage needs (0 if none fit).
	if rem_cells <= 0 or rem_sum < 0 or rem_sum > 45 or rem_cells > 9:
		return 0
	var key := (used << 10) | (rem_cells << 6) | rem_sum
	var hit = _inter_cache.get(key)
	if hit != null:
		return hit
	var x := 0x3FE
	var any := false
	for m in COMBOS[rem_cells][rem_sum]:
		if m & used == 0:
			x &= m
			any = true
	if not any:
		x = 0
	_inter_cache[key] = x
	return x


# ---------------------------------------------------------------- helpers

static func cage_map(cages: Array) -> PackedInt32Array:
	## cell -> cage index (-1 if the cell is in no cage).
	var out := PackedInt32Array()
	out.resize(81)
	out.fill(-1)
	for k in cages.size():
		for i in cages[k].cells:
			out[i] = k
	return out


static func cage_options(values: PackedInt32Array, cage: Dictionary) -> Array:
	## Cage-sum helper: the digit sets that can still fill this cage, given the
	## digits already in it. Returns Array of Arrays of digits, e.g. [[1,5,9],[2,4,9]].
	var placed := 0
	for i in cage.cells:
		if values[i] != 0:
			if placed & (1 << values[i]):
				return []
			placed |= 1 << values[i]
	var out: Array = []
	for m in combos(int(cage.sum), cage.cells.size()):
		if m & placed == placed:
			out.append(Sudoku.digits_of(m))
	out.sort_custom(func(a, b):
		for k in a.size():
			if a[k] != b[k]:
				return a[k] < b[k]
		return false)
	return out


static func cell_candidates(values: PackedInt32Array, cages: Array, cmap: PackedInt32Array, i: int) -> int:
	## Sudoku candidates of an empty cell, narrowed by its cage's sum.
	if values[i] != 0:
		return 0
	var m := Sudoku.candidates(values, i)
	var k := cmap[i] if cmap.size() == 81 else -1
	if k < 0:
		return m
	var cage: Dictionary = cages[k]
	var used := 0
	var rem: int = cage.sum
	var empty := 0
	for j in cage.cells:
		if values[j] != 0:
			used |= 1 << values[j]
			rem -= values[j]
		else:
			empty += 1
	return m & union_of(rem, empty, used) & ~used


static func cells_connected(cells: Array) -> bool:
	if cells.is_empty():
		return false
	var set := {}
	for c in cells:
		set[c] = true
	var seen := {cells[0]: true}
	var stack: Array = [cells[0]]
	while not stack.is_empty():
		var c: int = stack.pop_back()
		for nb in neighbours(c):
			if set.has(nb) and not seen.has(nb):
				seen[nb] = true
				stack.append(nb)
	return seen.size() == cells.size()


static func neighbours(i: int) -> Array:
	var r := i / 9
	var c := i % 9
	var out: Array = []
	if r > 0: out.append(i - 9)
	if r < 8: out.append(i + 9)
	if c > 0: out.append(i - 1)
	if c < 8: out.append(i + 1)
	return out


static func validate(puzzle: PackedInt32Array, solution: PackedInt32Array, cages: Array) -> bool:
	## Cages cover every cell once, are connected, sums match the solution, no
	## repeats in a cage, and the puzzle has exactly one solution.
	if not Sudoku.is_complete_solution(solution) or not Sudoku.matches_solution(puzzle, solution):
		return false
	var covered := {}
	for cage in cages:
		var s := 0
		var seen := 0
		for i in cage.cells:
			if covered.has(i):
				return false
			covered[i] = true
			s += solution[i]
			if seen & (1 << solution[i]):
				return false
			seen |= 1 << solution[i]
		if s != int(cage.sum) or not cells_connected(Array(cage.cells)):
			return false
	if covered.size() != 81:
		return false
	var ks := KillerSolver.new()
	return ks.count_solutions(puzzle, cages, 2) == 1 and ks.first == solution


# ---------------------------------------------------------------- cages

static func make_cages(solution: PackedInt32Array, rng: RandomNumberGenerator, sizes: Array, max_cage: int) -> Array:
	## Grows random connected cages over a solved grid (no digit repeats).
	var owner := PackedInt32Array()
	owner.resize(81)
	owner.fill(-1)
	var groups: Array = []
	var left := 81
	while left > 0:
		# Start where the fewest free neighbours remain, so corners and
		# pockets get used before they turn into single-cell cages.
		var best: Array = []
		var best_n := 99
		for i in 81:
			if owner[i] != -1:
				continue
			var n := 0
			for nb in neighbours(i):
				if owner[nb] == -1:
					n += 1
			if n < best_n:
				best_n = n
				best = [i]
			elif n == best_n:
				best.append(i)
		var start: int = best[rng.randi() % best.size()]
		var target: int = sizes[rng.randi() % sizes.size()]
		var idx := groups.size()
		var cells: Array = [start]
		var used := 1 << solution[start]
		owner[start] = idx
		while cells.size() < target:
			var frontier: Array = []
			for c in cells:
				for nb in neighbours(c):
					if owner[nb] == -1 and not (used & (1 << solution[nb])) and nb not in frontier:
						frontier.append(nb)
			if frontier.is_empty():
				break
			var pick: int = frontier[rng.randi() % frontier.size()]
			cells.append(pick)
			used |= 1 << solution[pick]
			owner[pick] = idx
		groups.append(cells)
		left -= cells.size()
	# Fold single cells into a neighbouring cage where the digit fits.
	for k in groups.size():
		if groups[k].size() != 1:
			continue
		var c: int = groups[k][0]
		var opts: Array = []
		for nb in neighbours(c):
			var o := owner[nb]
			if o == k or groups[o].size() >= max_cage or groups[o].size() == 0:
				continue
			var ok := true
			for x in groups[o]:
				if solution[x] == solution[c]:
					ok = false
			if ok and o not in opts:
				opts.append(o)
		if not opts.is_empty():
			var o: int = opts[rng.randi() % opts.size()]
			groups[o].append(c)
			owner[c] = o
			groups[k] = []
	var cages: Array = []
	for g in groups:
		if not g.is_empty():
			cages.append(_cage(g, solution))
	return cages


static func _cage(cells: Array, solution: PackedInt32Array) -> Dictionary:
	cells.sort()
	var s := 0
	for c in cells:
		s += solution[c]
	return {"sum": s, "cells": PackedInt32Array(cells)}


static func _split(cages: Array, k: int, at: int, solution: PackedInt32Array, rng: RandomNumberGenerator) -> void:
	## Splits cage k into connected parts so that cell `at` ends up in a smaller cage.
	var cells: Array = Array(cages[k].cells)
	if cells.size() < 2:
		return
	var want := maxi(1, cells.size() / 2)
	var part: Array = [at]
	while part.size() < want:
		var frontier: Array = []
		for c in part:
			for nb in neighbours(c):
				if nb in cells and nb not in part and nb not in frontier:
					frontier.append(nb)
		if frontier.is_empty():
			break
		part.append(frontier[rng.randi() % frontier.size()])
	var rest: Array = []
	for c in cells:
		if c not in part:
			rest.append(c)
	cages[k] = _cage(part, solution)
	# The remainder may fall apart into several pieces: one cage per piece.
	while not rest.is_empty():
		var piece: Array = [rest[0]]
		var stack: Array = [rest[0]]
		while not stack.is_empty():
			var c: int = stack.pop_back()
			for nb in neighbours(c):
				if nb in rest and nb not in piece:
					piece.append(nb)
					stack.append(nb)
		for c in piece:
			rest.erase(c)
		cages.append(_cage(piece, solution))


static func single_count(cages: Array) -> int:
	var n := 0
	for c in cages:
		if c.cells.size() == 1:
			n += 1
	return n


static func largest_cage(cages: Array) -> int:
	var n := 0
	for c in cages:
		n = maxi(n, c.cells.size())
	return n


# ---------------------------------------------------------------- generator

static func generate(difficulty: String, rng: RandomNumberGenerator, max_attempts := 40, node_cap := 6000) -> Dictionary:
	var cfg: Dictionary = LEVELS.get(difficulty, LEVELS.medium)
	var solver := SudokuSolver.new()
	var ks := KillerSolver.new()
	ks.node_cap = node_cap
	for attempt in max_attempts:
		var full := solver.random_full(rng)
		var cages := make_cages(full, rng, cfg.sizes, cfg.max_cage)
		var givens := Sudoku.empty()
		var order: Array = range(81)
		Sudoku._shuffle(order, rng)
		for k in int(cfg.start_givens):
			givens[order[k]] = full[order[k]]
		var unique := false
		for step in 60:
			var n := ks.count_solutions(givens, cages, 2)
			if ks.capped:
				break
			if n == 1:
				unique = true
				break
			if n == 0:
				break
			var diff_cells: Array = []
			for i in 81:
				if ks.first[i] != ks.second[i]:
					diff_cells.append(i)
			var at: int = diff_cells[rng.randi() % diff_cells.size()]
			if Sudoku.clue_count(givens) < int(cfg.max_givens):
				givens[at] = full[at]
			else:
				var cmap := cage_map(cages)
				_split(cages, cmap[at], at, full, rng)
		if not unique:
			continue
		# Drop givens that are no longer needed (down to the level's minimum).
		Sudoku._shuffle(order, rng)
		for i in order:
			if givens[i] == 0:
				continue
			if Sudoku.clue_count(givens) <= int(cfg.min_givens):
				break
			givens[i] = 0
			if ks.count_solutions(givens, cages, 2) != 1 or ks.capped:
				givens[i] = full[i]
		var ng := Sudoku.clue_count(givens)
		if single_count(cages) > int(cfg.max_single) or ng > int(cfg.max_givens) or largest_cage(cages) > int(cfg.max_cage):
			continue
		if ng < int(cfg.min_givens):
			# Easy keeps some digits on the board: add back from the solution.
			for i in order:
				if Sudoku.clue_count(givens) >= int(cfg.min_givens):
					break
				givens[i] = full[i]
		return {"puzzle": givens, "solution": full, "cages": cages, "difficulty": difficulty,
			"attempts": attempt + 1}
	return {}


# ---------------------------------------------------------------- save format

static func encode_cages(cages: Array) -> Array:
	## [[sum, cell, cell, ...], ...] — JSON friendly.
	var out: Array = []
	for c in cages:
		var row: Array = [int(c.sum)]
		row.append_array(Array(c.cells))
		out.append(row)
	return out


static func decode_cages(raw) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for row in raw:
		if typeof(row) != TYPE_ARRAY or row.size() < 2:
			return []
		var cells := PackedInt32Array()
		for k in range(1, row.size()):
			var c := int(row[k])
			if c < 0 or c > 80:
				return []
			cells.append(c)
		out.append({"sum": int(row[0]), "cells": cells})
	return out


# ---------------------------------------------------------------- bank

## A bank entry is "<81 givens>|<81 solution>|<81 cage ids>|<sum,sum,...>",
## where cage ids are characters of ID_CHARS (cage k = ID_CHARS[k]).
const ID_CHARS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

static var _bank := {}


static func encode_entry(p: Dictionary) -> String:
	var ids := ""
	var cmap := cage_map(p.cages)
	for i in 81:
		ids += ID_CHARS[cmap[i]]
	var sums: Array = []
	for c in p.cages:
		sums.append(str(c.sum))
	return "%s|%s|%s|%s" % [Sudoku.to_string_grid(p.puzzle), Sudoku.to_string_grid(p.solution), ids, ",".join(sums)]


static func decode_entry(entry: String, difficulty := "") -> Dictionary:
	var parts := entry.split("|")
	if parts.size() != 4 or parts[0].length() != 81 or parts[1].length() != 81 or parts[2].length() != 81:
		return {}
	var sums := parts[3].split(",")
	var cells: Array = []
	for k in sums.size():
		cells.append(PackedInt32Array())
	for i in 81:
		var k := ID_CHARS.find(parts[2][i])
		if k < 0 or k >= sums.size():
			return {}
		cells[k].append(i)
	var cages: Array = []
	for k in sums.size():
		cages.append({"sum": int(sums[k]), "cells": cells[k]})
	return {"puzzle": Sudoku.from_string(parts[0]), "solution": Sudoku.from_string(parts[1]),
		"cages": cages, "difficulty": difficulty}


static func load_bank() -> Dictionary:
	if _bank.is_empty() and FileAccess.file_exists(BANK_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(BANK_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_bank = parsed.get("puzzles", {})
	return _bank


static func bank_count(difficulty: String) -> int:
	return load_bank().get(difficulty, []).size()


static func from_bank(difficulty: String, number: int) -> Dictionary:
	## Killer puzzle #number (1-based) of a difficulty, or {}.
	var list: Array = load_bank().get(difficulty, [])
	if number < 1 or number > list.size():
		return {}
	var p := decode_entry(list[number - 1], difficulty)
	if not p.is_empty():
		p["number"] = number
	return p


static func pick(difficulty: String, rng: RandomNumberGenerator) -> Dictionary:
	## A random Killer puzzle: from the bank, or generated live if the bank
	## has none for this difficulty.
	var n := bank_count(difficulty)
	if n > 0:
		return from_bank(difficulty, rng.randi_range(1, n))
	return generate(difficulty, rng)
