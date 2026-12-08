class_name SudokuSolver
extends RefCounted
## Bitmask backtracking solver with minimum-remaining-values ordering.
## Used for: random full-grid generation, uniqueness checks while carving,
## and validating that a puzzle has exactly one solution.

var _cells := PackedInt32Array()
var _rows := PackedInt32Array()
var _cols := PackedInt32Array()
var _boxes := PackedInt32Array()
var _count := 0
var _limit := 2
var _solution := PackedInt32Array()
var _rng: RandomNumberGenerator = null
var _nodes := 0
var _node_cap := 0     # 0 = unlimited

var _R := Sudoku.ROW
var _C := Sudoku.COL
var _B := Sudoku.BOX
var _BITS := Sudoku.BITS


func _load(grid: PackedInt32Array) -> bool:
	_cells = grid.duplicate()
	_rows = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
	_cols = _rows.duplicate()
	_boxes = _rows.duplicate()
	for i in 81:
		var v := _cells[i]
		if v == 0:
			continue
		var bit := 1 << v
		if (_rows[_R[i]] | _cols[_C[i]] | _boxes[_B[i]]) & bit:
			return false
		_rows[_R[i]] |= bit
		_cols[_C[i]] |= bit
		_boxes[_B[i]] |= bit
	return true


func _search() -> bool:
	## Returns true when the search should stop (limit reached / cap hit).
	_nodes += 1
	if _node_cap > 0 and _nodes > _node_cap:
		return true
	var best := -1
	var best_mask := 0
	var best_n := 10
	for i in 81:
		if _cells[i] != 0:
			continue
		var m := 0x3FE & ~(_rows[_R[i]] | _cols[_C[i]] | _boxes[_B[i]])
		var n := _BITS[m]
		if n < best_n:
			best_n = n
			best = i
			best_mask = m
			if n <= 1:
				break
	if best == -1:
		_count += 1
		_solution = _cells.duplicate()
		return _count >= _limit
	if best_n == 0:
		return false
	var r := _R[best]
	var c := _C[best]
	var b := _B[best]
	var digits: Array = []
	for d in range(1, 10):
		if best_mask & (1 << d):
			digits.append(d)
	if _rng:
		Sudoku._shuffle(digits, _rng)
	for d: int in digits:
		var bit := 1 << d
		_cells[best] = d
		_rows[r] |= bit
		_cols[c] |= bit
		_boxes[b] |= bit
		var stop := _search()
		_cells[best] = 0
		_rows[r] &= ~bit
		_cols[c] &= ~bit
		_boxes[b] &= ~bit
		if stop:
			return true
	return false


func count_solutions(grid: PackedInt32Array, limit := 2) -> int:
	_rng = null
	_limit = limit
	_count = 0
	_nodes = 0
	_node_cap = 0
	if not _load(grid):
		return 0
	_search()
	return _count


func solve(grid: PackedInt32Array) -> PackedInt32Array:
	## Returns the first solution found, or an empty array if none.
	if count_solutions(grid, 1) == 1:
		return _solution
	return PackedInt32Array()


func is_unique(grid: PackedInt32Array) -> bool:
	return count_solutions(grid, 2) == 1


func random_full(rng: RandomNumberGenerator) -> PackedInt32Array:
	_rng = rng
	_limit = 1
	_count = 0
	_nodes = 0
	_node_cap = 0
	var g := Sudoku.empty()
	# Seed the three independent diagonal boxes for speed and variety.
	for box in [0, 4, 8]:
		var digits := [1, 2, 3, 4, 5, 6, 7, 8, 9]
		Sudoku._shuffle(digits, rng)
		var k := 0
		for i in 81:
			if Sudoku.BOX[i] == box:
				g[i] = digits[k]
				k += 1
	_load(g)
	_search()
	_rng = null
	return _solution
