class_name Sudoku
## Board geometry, lookup tables and pure helpers.
## Grids are PackedInt32Array(81), row-major, 0 = empty. Candidate sets are
## 10-bit masks where bit d (1..9) means digit d is possible.

const ALL := 0x3FE

static var ROW := PackedInt32Array()
static var COL := PackedInt32Array()
static var BOX := PackedInt32Array()
static var UNITS: Array = []      # 27 x PackedInt32Array(9): rows 0-8, cols 9-17, boxes 18-26
static var CELL_UNITS: Array = [] # 81 x [row_unit, col_unit, box_unit]
static var PEERS: Array = []      # 81 x PackedInt32Array(20)
static var BITS := PackedInt32Array()   # popcount for 0..1023
static var DIGIT := PackedInt32Array()  # single-bit mask -> digit
## Letter Sudoku: when true, digits 1-9 are shown as the letters A-I everywhere.
static var letters := false
const LETTERS := "ABCDEFGHI"


## How digit d (1-9) is shown to the player.
static func sym(d: int) -> String:
	return LETTERS[d - 1] if letters and d >= 1 and d <= 9 else str(d)


static func _static_init() -> void:
	ROW.resize(81); COL.resize(81); BOX.resize(81)
	for i in 81:
		ROW[i] = i / 9
		COL[i] = i % 9
		BOX[i] = (i / 27) * 3 + (i % 9) / 3
	for u in 27:
		UNITS.append(PackedInt32Array())
	for i in 81:
		UNITS[ROW[i]].append(i)
		UNITS[9 + COL[i]].append(i)
		UNITS[18 + BOX[i]].append(i)
	for i in 81:
		CELL_UNITS.append([ROW[i], 9 + COL[i], 18 + BOX[i]])
		var p := PackedInt32Array()
		for j in 81:
			if j != i and (ROW[j] == ROW[i] or COL[j] == COL[i] or BOX[j] == BOX[i]):
				p.append(j)
		PEERS.append(p)
	BITS.resize(1024)
	DIGIT.resize(1024)
	for m in 1024:
		var n := 0
		var x := m
		while x:
			n += x & 1
			x >>= 1
		BITS[m] = n
	for d in range(1, 10):
		DIGIT[1 << d] = d


static func empty() -> PackedInt32Array:
	var g := PackedInt32Array()
	g.resize(81)
	return g


static func from_string(s: String) -> PackedInt32Array:
	var g := empty()
	for i in mini(81, s.length()):
		var ch := s.unicode_at(i)
		g[i] = ch - 48 if ch >= 49 and ch <= 57 else 0
	return g


static func to_string_grid(g: PackedInt32Array) -> String:
	var s := ""
	for v in g:
		s += str(v) if v > 0 else "."
	return s


static func clue_count(g: PackedInt32Array) -> int:
	var n := 0
	for v in g:
		if v > 0:
			n += 1
	return n


static func candidates(g: PackedInt32Array, i: int) -> int:
	if g[i] != 0:
		return 0
	var used := 0
	for p in PEERS[i]:
		used |= 1 << g[p]
	return ALL & ~used


static func digits_of(mask: int) -> Array:
	var out := []
	for d in range(1, 10):
		if mask & (1 << d):
			out.append(d)
	return out


static func conflicts_at(g: PackedInt32Array, i: int) -> bool:
	## True if g[i] repeats in its row, column or box.
	var v := g[i]
	if v == 0:
		return false
	for p in PEERS[i]:
		if g[p] == v:
			return true
	return false


static func is_consistent(g: PackedInt32Array) -> bool:
	for i in 81:
		if conflicts_at(g, i):
			return false
	return true


static func is_complete_solution(g: PackedInt32Array) -> bool:
	for v in g:
		if v == 0:
			return false
	return is_consistent(g)


static func matches_solution(puzzle: PackedInt32Array, solution: PackedInt32Array) -> bool:
	for i in 81:
		if puzzle[i] != 0 and puzzle[i] != solution[i]:
			return false
	return true


# ---------- Validity-preserving transformations ----------

static func transform(puzzle: PackedInt32Array, solution: PackedInt32Array, rng: RandomNumberGenerator) -> Array:
	## Returns [puzzle, solution] after a random symmetry of the Sudoku group:
	## digit relabel, row/col swaps within bands/stacks, band/stack swaps,
	## optional transpose. Uniqueness and logical difficulty are preserved.
	var digits := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
	var perm := digits.slice(1)
	_shuffle(perm, rng)
	var dmap := [0] + perm
	var rows := _line_perm(rng)
	var cols := _line_perm(rng)
	var transpose := rng.randi() % 2 == 1
	var p2 := empty()
	var s2 := empty()
	for r in 9:
		for c in 9:
			var sr: int = rows[r]
			var sc: int = cols[c]
			if transpose:
				var t := sr
				sr = sc
				sc = t
			var src := sr * 9 + sc
			p2[r * 9 + c] = dmap[puzzle[src]]
			s2[r * 9 + c] = dmap[solution[src]]
	return [p2, s2]


static func _line_perm(rng: RandomNumberGenerator) -> Array:
	var bands := [0, 1, 2]
	_shuffle(bands, rng)
	var out := []
	for b in bands:
		var inner := [0, 1, 2]
		_shuffle(inner, rng)
		for k in inner:
			out.append(b * 3 + k)
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
