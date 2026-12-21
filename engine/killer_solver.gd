class_name KillerSolver
extends RefCounted
## Backtracking solver that understands Killer cages.
##
## A digit is allowed in a cell only if it is free in the row, column and box,
## unused in the cage, and the cage's remaining sum can still be made from
## distinct unused digits with the cells left (Killer.union_of). At every node
## the solver first propagates forced moves:
##   • naked singles (a cell with one allowed digit),
##   • hidden singles in rows, columns and boxes,
##   • cage hidden singles (a digit every remaining cage combination needs,
##     with only one cell of the cage left that can take it),
## and fails early if any cell, unit or cage has no room for a digit. Then it
## branches on the cell with the fewest options.
##
## count_solutions() keeps the first two solutions it finds (first / second)
## so the generator can see where an ambiguous puzzle differs.

var first := PackedInt32Array()
var second := PackedInt32Array()
var node_cap := 0          # 0 = unlimited
var capped := false        # last search stopped at node_cap

var _cells := PackedInt32Array()
var _rows := PackedInt32Array()
var _cols := PackedInt32Array()
var _boxes := PackedInt32Array()
var _cage_of := PackedInt32Array()
var _cage_cells: Array = []
var _cell_cages: Array = []      # cell -> PackedInt32Array of cage indices (real + 45-rule)
var _cage_used := PackedInt32Array()
var _cage_rem := PackedInt32Array()
var _cage_left := PackedInt32Array()
var _allowed_buf := PackedInt32Array()
var _trail := PackedInt32Array()
var _count := 0
var _limit := 2
var _nodes := 0

var _R := Sudoku.ROW
var _C := Sudoku.COL
var _B := Sudoku.BOX
var _BITS := Sudoku.BITS
var _DIGIT := Sudoku.DIGIT
var _UNITS: Array = Sudoku.UNITS


func _load(grid: PackedInt32Array, cages: Array) -> bool:
	_cells = PackedInt32Array()
	_cells.resize(81)
	_rows = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
	_cols = _rows.duplicate()
	_boxes = _rows.duplicate()
	_cage_of = Killer.cage_map(cages)
	_allowed_buf.resize(81)
	_trail = PackedInt32Array()
	cages = cages + innie_cages(cages)
	_cell_cages = []
	for i in 81:
		_cell_cages.append(PackedInt32Array())
	for k in cages.size():
		for i in cages[k].cells:
			_cell_cages[i].append(k)
	var n := cages.size()
	_cage_cells = []
	_cage_used = PackedInt32Array()
	_cage_used.resize(n)
	_cage_rem = PackedInt32Array()
	_cage_rem.resize(n)
	_cage_left = PackedInt32Array()
	_cage_left.resize(n)
	for k in n:
		_cage_cells.append(cages[k].cells)
		_cage_rem[k] = int(cages[k].sum)
		_cage_left[k] = cages[k].cells.size()
	for i in 81:
		var v := grid[i]
		if v == 0:
			continue
		var bit := 1 << v
		if (_rows[_R[i]] | _cols[_C[i]] | _boxes[_B[i]]) & bit:
			return false
		for k in _cell_cages[i]:
			if _cage_used[k] & bit:
				return false
		_put(i, v)
	for k in n:
		if _cage_left[k] == 0 and _cage_rem[k] != 0:
			return false
	_trail = PackedInt32Array()
	return true


func _put(i: int, d: int) -> void:
	var bit := 1 << d
	_cells[i] = d
	_rows[_R[i]] |= bit
	_cols[_C[i]] |= bit
	_boxes[_B[i]] |= bit
	for k in _cell_cages[i]:
		_cage_used[k] |= bit
		_cage_rem[k] -= d
		_cage_left[k] -= 1
	_trail.append(i)


func _undo_to(mark: int) -> void:
	while _trail.size() > mark:
		var i := _trail[_trail.size() - 1]
		_trail.resize(_trail.size() - 1)
		var d := _cells[i]
		var bit := 1 << d
		_cells[i] = 0
		_rows[_R[i]] &= ~bit
		_cols[_C[i]] &= ~bit
		_boxes[_B[i]] &= ~bit
		for k in _cell_cages[i]:
			_cage_used[k] &= ~bit
			_cage_rem[k] += d
			_cage_left[k] += 1


func _allowed(i: int) -> int:
	var m := 0x3FE & ~(_rows[_R[i]] | _cols[_C[i]] | _boxes[_B[i]])
	for k in _cell_cages[i]:
		m &= Killer.union_of(_cage_rem[k], _cage_left[k], _cage_used[k])
	return m


static func innie_cages(cages: Array) -> Array:
	## The "45 rule": every row, column and box holds 1-9 (sum 45). Cages lying
	## wholly inside a unit account for part of that; the unit's other cells
	## must make up the rest with distinct digits. Each such leftover group of
	## up to 6 cells becomes an extra (virtual) cage for the search.
	var cmap := Killer.cage_map(cages)
	var out: Array = []
	for u in 27:
		var in_unit := {}
		for j in Sudoku.UNITS[u]:
			in_unit[j] = true
		var inside_sum := 0
		var covered := {}
		var seen_cage := {}
		for j in Sudoku.UNITS[u]:
			var k := cmap[j]
			if k < 0 or seen_cage.has(k):
				continue
			seen_cage[k] = true
			var whole := true
			for c in cages[k].cells:
				if not in_unit.has(c):
					whole = false
					break
			if whole:
				inside_sum += int(cages[k].sum)
				for c in cages[k].cells:
					covered[c] = true
		var rest := PackedInt32Array()
		for j in Sudoku.UNITS[u]:
			if not covered.has(j):
				rest.append(j)
		if rest.size() >= 1 and rest.size() <= 6:
			out.append({"sum": 45 - inside_sum, "cells": rest})
	return out


func _propagate() -> bool:
	## Applies forced moves until none are left. False on a contradiction.
	var A := _allowed_buf
	while true:
		var placed := false
		for i in 81:
			if _cells[i] != 0:
				continue
			var m := _allowed(i)
			if m == 0:
				return false
			if _BITS[m] == 1:
				_put(i, _DIGIT[m])
				placed = true
			else:
				A[i] = m
		if placed:
			continue
		# Hidden singles in rows, columns and boxes.
		for u in 27:
			var once := 0
			var twice := 0
			var have := 0
			for j in _UNITS[u]:
				var v := _cells[j]
				if v != 0:
					have |= 1 << v
				else:
					var m := A[j]
					twice |= once & m
					once |= m
			if (once | have) != 0x3FE:
				return false
			var hs := once & ~twice & ~have
			if hs:
				var bit := hs & -hs
				for j in _UNITS[u]:
					if _cells[j] == 0 and A[j] & bit:
						_put(j, _DIGIT[bit])
						break
				placed = true
				break
		if placed:
			continue
		# Cage hidden singles: a digit the cage must contain with one spot left.
		for k in _cage_cells.size():
			if _cage_left[k] == 0:
				continue
			var need := Killer.inter_of(_cage_rem[k], _cage_left[k], _cage_used[k]) & ~_cage_used[k]
			while need:
				var bit := need & -need
				need &= ~bit
				var spot := -1
				var n := 0
				for j in _cage_cells[k]:
					if _cells[j] == 0 and A[j] & bit:
						n += 1
						spot = j
				if n == 0:
					return false
				if n == 1:
					_put(spot, _DIGIT[bit])
					placed = true
					break
			if placed:
				break
		if not placed:
			return true
	return true


func _search() -> bool:
	## Returns true when the search should stop (limit reached / cap hit).
	_nodes += 1
	if node_cap > 0 and _nodes > node_cap:
		capped = true
		return true
	var mark := _trail.size()
	if not _propagate():
		_undo_to(mark)
		return false
	var best := -1
	var best_mask := 0
	var best_n := 10
	for i in 81:
		if _cells[i] != 0:
			continue
		var m := _allowed(i)
		var n := _BITS[m]
		if n < best_n:
			best_n = n
			best = i
			best_mask = m
			if n <= 2:
				break
	if best == -1:
		_count += 1
		if _count == 1:
			first = _cells.duplicate()
		else:
			second = _cells.duplicate()
		_undo_to(mark)
		return _count >= _limit
	for d in range(1, 10):
		if not (best_mask & (1 << d)):
			continue
		var m2 := _trail.size()
		_put(best, d)
		var stop := _search()
		_undo_to(m2)
		if stop:
			_undo_to(mark)
			return true
	_undo_to(mark)
	return false


func count_solutions(grid: PackedInt32Array, cages: Array, limit := 2) -> int:
	_limit = limit
	_count = 0
	_nodes = 0
	capped = false
	first = PackedInt32Array()
	second = PackedInt32Array()
	if not _load(grid, cages):
		return 0
	_search()
	return _count


func solve(grid: PackedInt32Array, cages: Array) -> PackedInt32Array:
	if count_solutions(grid, cages, 1) == 1:
		return first
	return PackedInt32Array()


func nodes() -> int:
	return _nodes
