class_name SudokuBoard
extends Control
## Custom-drawn 9x9 board. One draw call path, no child nodes, so it stays
## smooth on low-end phones. Animations: sliding selection, digit pop,
## error shake, unit-complete wave, hint glow, win sweep.

signal cell_tapped(index: int)

var session: GameSession
var selected := -1
var show_conflicts := true

var _sel_pos := Vector2(-1, -1)     # animated selection (cell coords, float)
var _sel_target := Vector2(-1, -1)
var _pops := {}                     # index -> 0..1 progress
var _shakes := {}                   # index -> 0..1
var _waves := {}                    # index -> delay/progress (negative = waiting)
var _glow := {}                     # index -> 0..1
var _win_t := -1.0
var _cs := 0.0                      # cell size
var _origin := Vector2.ZERO
var _rings := {}                    # index -> 0..1, soft ring that follows a digit pop
# Reused style boxes (no allocations per frame).
var _card := StyleBoxFlat.new()
var _border := StyleBoxFlat.new()
var _sel_box := StyleBoxFlat.new()
var _same_box := StyleBoxFlat.new()
var _corner_box := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	resized.connect(_layout)
	_layout()


func bind(s: GameSession) -> void:
	session = s
	queue_redraw()


func _layout() -> void:
	var side := minf(size.x, size.y)
	_cs = floorf(side / 9.0)
	_origin = ((size - Vector2(_cs * 9, _cs * 9)) / 2.0).floor()
	queue_redraw()


func select(i: int, animate := true) -> void:
	selected = i
	if i < 0:
		queue_redraw()
		return
	_sel_target = Vector2(i % 9, i / 9)
	if not animate or _sel_pos.x < 0:
		_sel_pos = _sel_target
	set_process(true)
	queue_redraw()


# ---------- effects ----------

func pop(i: int) -> void:
	_pops[i] = 0.0
	_rings[i] = 0.0
	set_process(true)


func shake(i: int) -> void:
	_shakes[i] = 0.0
	set_process(true)


func glow(i: int) -> void:
	_glow[i] = 0.0
	set_process(true)


func wave(units: Array, from: int) -> void:
	var fr := from / 9
	var fc := from % 9
	for u in units:
		for j in Sudoku.UNITS[u]:
			var dist := absi(j / 9 - fr) + absi(j % 9 - fc)
			var start := -0.045 * dist
			if not _waves.has(j) or _waves[j] > start:
				_waves[j] = start
	set_process(true)


func win_sweep() -> void:
	_win_t = 0.0
	set_process(true)


func _process(delta: float) -> void:
	var busy := false
	if _sel_pos != _sel_target:
		_sel_pos = _sel_pos.lerp(_sel_target, minf(1.0, delta * 22.0))
		if _sel_pos.distance_to(_sel_target) < 0.01:
			_sel_pos = _sel_target
		busy = true
	for dict_rate in [[_pops, 4.5], [_shakes, 3.0], [_waves, 2.2], [_glow, 1.1], [_rings, 2.6]]:
		var d: Dictionary = dict_rate[0]
		for k in d.keys():
			d[k] += delta * dict_rate[1]
			if d[k] >= 1.0:
				d.erase(k)
		if not d.is_empty():
			busy = true
	if _win_t >= 0.0:
		_win_t += delta * 0.9
		if _win_t > 1.6:
			_win_t = -1.0
		busy = true
	queue_redraw()
	if not busy:
		set_process(false)


# ---------- input ----------

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2(-1, -1)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		pos = event.position   # drag to move the selection
	if pos.x < 0:
		return
	var local := (pos - _origin) / _cs
	if local.x < 0 or local.y < 0 or local.x >= 9 or local.y >= 9:
		return
	var i := int(local.y) * 9 + int(local.x)
	if i != selected or event is InputEventMouseButton or event is InputEventScreenTouch:
		cell_tapped.emit(i)
	accept_event()


# ---------- drawing ----------

func _cell_rect(i: int) -> Rect2:
	return Rect2(_origin + Vector2(i % 9, i / 9) * _cs, Vector2(_cs, _cs))


func _radius() -> int:
	return int(_cs * 0.12)


## Fills a cell; the four corner cells get a rounded outer corner so highlights
## never poke past the board's rounded border.
func _fill_cell(i: int, col: Color) -> void:
	var r := _cell_rect(i)
	if i != 0 and i != 8 and i != 72 and i != 80:
		draw_rect(r, col)
		return
	var b := _corner_box
	b.bg_color = col
	b.anti_aliasing = true
	b.set_corner_radius_all(0)
	var rad := _radius()
	match i:
		0: b.corner_radius_top_left = rad
		8: b.corner_radius_top_right = rad
		72: b.corner_radius_bottom_left = rad
		80: b.corner_radius_bottom_right = rad
	draw_style_box(b, r)


func _draw() -> void:
	if session == null or _cs <= 0:
		return
	var C: Dictionary = Th.c
	var full := Rect2(_origin, Vector2(_cs * 9, _cs * 9))
	# Raised card: soft shadow under a rounded board surface.
	_card.bg_color = C.get("board", C.bg)
	_card.set_corner_radius_all(_radius())
	_card.anti_aliasing = true
	_card.shadow_color = C.get("board_shadow", C.shadow)
	_card.shadow_size = int(maxf(6.0, _cs * 0.35))
	_card.shadow_offset = Vector2(0, maxf(2.0, _cs * 0.08))
	draw_style_box(_card, full)

	var sel_val := session.values[selected] if selected >= 0 else 0
	var hl_area: bool = Settings.get_value("highlight_area")
	var hl_same: bool = Settings.get_value("highlight_same")

	# Cell backgrounds
	for i in 81:
		var bg := Color(0, 0, 0, 0)
		if selected >= 0 and hl_area and i != selected and (Sudoku.ROW[i] == Sudoku.ROW[selected] \
				or Sudoku.COL[i] == Sudoku.COL[selected] or Sudoku.BOX[i] == Sudoku.BOX[selected]):
			bg = C.area
		if hl_same and sel_val != 0 and session.values[i] == sel_val and i != selected:
			bg = C.same
		if session.shows_error(i):
			bg = C.error_bg
		if _waves.has(i) and _waves[i] >= 0.0:
			var w: float = _waves[i]
			bg = bg.lerp(C.accent, sin(w * PI) * 0.35) if bg.a > 0 else Color(C.accent, sin(w * PI) * 0.35)
		if _glow.has(i):
			var g: float = _glow[i]
			bg = Color(C.gold, 0.55 * (1.0 - g))
		if bg.a > 0:
			if bg == C.same and i != selected:
				# matching digits: a rounded tile inside the cell reads as "the same number"
				_fill_cell(i, Color(C.same, 0.45))
				_same_box.bg_color = C.same
				_same_box.set_corner_radius_all(int(_cs * 0.16))
				_same_box.anti_aliasing = true
				draw_style_box(_same_box, _cell_rect(i).grow(-maxf(2.0, _cs * 0.06)))
			else:
				_fill_cell(i, bg)

	# Win sweep: diagonal band of accent light.
	if _win_t >= 0.0:
		for i in 81:
			var k := float(i % 9 + i / 9) / 16.0
			var a := clampf(1.0 - absf(_win_t * 1.4 - k - 0.2) * 4.0, 0.0, 1.0)
			if a > 0:
				_fill_cell(i, Color(C.accent, 0.35 * a))

	# Animated selection: a rounded tile with an accent rim, sliding between cells.
	if selected >= 0 and _sel_pos.x >= 0:
		var r := Rect2(_origin + _sel_pos * _cs, Vector2(_cs, _cs))
		var inset := maxf(2.0, _cs * 0.05)
		_sel_box.bg_color = C.select
		_sel_box.set_corner_radius_all(int(_cs * 0.18))
		_sel_box.set_border_width_all(int(maxf(2.0, _cs * 0.05)))
		_sel_box.border_color = Color(C.accent, 0.9)
		_sel_box.anti_aliasing = true
		draw_style_box(_sel_box, r.grow(-inset))

	# Thin lines
	var thin := maxf(1.0, round(_cs / 48.0))
	for k in range(1, 9):
		if k % 3 == 0:
			continue
		var o := k * _cs
		draw_line(_origin + Vector2(o, 0), _origin + Vector2(o, _cs * 9), C.line, thin)
		draw_line(_origin + Vector2(0, o), _origin + Vector2(_cs * 9, o), C.line, thin)
	# Bold box lines + border
	var bold := maxf(2.0, round(_cs / 22.0))
	for k in [3, 6]:
		var o: float = k * _cs
		draw_line(_origin + Vector2(o, 0), _origin + Vector2(o, _cs * 9), C.line_bold, bold)
		draw_line(_origin + Vector2(0, o), _origin + Vector2(_cs * 9, o), C.line_bold, bold)
	var border := _border
	border.draw_center = false
	border.set_border_width_all(int(bold))
	border.border_color = C.line_bold
	border.set_corner_radius_all(int(_cs * 0.12))
	border.anti_aliasing = true
	draw_style_box(border, full.grow(bold * 0.5))

	if session.is_killer():
		_draw_cages(C)

	# Digits
	var font: Font = Th.font_digits
	var dsize := int(_cs * 0.6 * clampf(float(Settings.get_value("font_scale")), 0.9, 1.15))
	var nsize := int(_cs * 0.26)
	var asc := font.get_ascent(dsize)
	var desc := font.get_descent(dsize)
	for i in 81:
		var v := session.values[i]
		var r := _cell_rect(i)
		if _shakes.has(i):
			var s: float = _shakes[i]
			r.position.x += sin(s * PI * 6.0) * (1.0 - s) * _cs * 0.12
		if v != 0:
			var col: Color = C.given if session.is_given(i) else C.user
			if session.shows_error(i):
				col = C.error
			var fsize := dsize
			if _pops.has(i):
				var p: float = _pops[i]
				fsize = int(dsize * (1.0 + 0.28 * sin(p * PI) * (1.0 - p * 0.3)))
			var txt := Sudoku.sym(v)
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
			var fa := font.get_ascent(fsize)
			var fd := font.get_descent(fsize)
			var pos := r.position + Vector2((_cs - w) / 2.0, (_cs + fa - fd) / 2.0)
			draw_string(font, pos.round(), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)
		elif session.notes[i] != 0:
			var m := session.notes[i]
			var sub := _cs / 3.0
			if session.is_killer():
				# keep notes clear of the dashed cage line and the sum label
				sub = _cs * 0.25
				r.position += Vector2(_cs * 0.125, _cs * 0.16)
			var na := font.get_ascent(nsize)
			var nd := font.get_descent(nsize)
			for d in range(1, 10):
				if not (m & (1 << d)):
					continue
				var cx := r.position.x + ((d - 1) % 3) * sub
				var cy := r.position.y + ((d - 1) / 3) * sub
				var col: Color = C.notes
				if sel_val == d and hl_same:
					draw_rect(Rect2(cx + 1, cy + 1, sub - 2, sub - 2), Color(C.accent, 0.22))
					col = C.user
				var txt := Sudoku.sym(d)
				var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, nsize).x
				draw_string(font, Vector2(cx + (sub - w) / 2.0, cy + (sub + na - nd) / 2.0).round(),
					txt, HORIZONTAL_ALIGNMENT_LEFT, -1, nsize, col)

	# Soft ring that blooms out of a freshly placed digit.
	for i in _rings:
		var t: float = _rings[i]
		var rr := _cell_rect(i)
		var col: Color = C.error if session.shows_error(i) else C.accent
		draw_arc(rr.get_center(), _cs * (0.32 + 0.38 * t), 0.0, TAU, 32, Color(col, 0.55 * (1.0 - t)), maxf(1.5, _cs * 0.06 * (1.0 - t)), true)


# ---------- Killer cages ----------

func _draw_cages(C: Dictionary) -> void:
	## Dashed outline inside each cage, with the cage sum in its top-left cell.
	var ins := maxf(3.0, _cs * 0.09)
	var w := maxf(1.0, round(_cs / 40.0))
	var dash := maxf(3.0, _cs * 0.09)
	var sel_cage := session.cage_index(selected) if selected >= 0 else -1
	for i in 81:
		var k := session.cage_index(i)
		var col: Color = Color(C.accent, 0.95) if k == sel_cage else Color(C.text, 0.55)
		var lw := w * (1.6 if k == sel_cage else 1.0)
		var r := _cell_rect(i)
		var x0 := r.position.x
		var y0 := r.position.y
		var x1 := x0 + _cs
		var y1 := y0 + _cs
		var row := i / 9
		var c := i % 9
		var L := c == 0 or session.cage_index(i - 1) != k
		var R := c == 8 or session.cage_index(i + 1) != k
		var T := row == 0 or session.cage_index(i - 9) != k
		var B := row == 8 or session.cage_index(i + 9) != k
		var xa := x0 + (ins if L else 0.0)
		var xb := x1 - (ins if R else 0.0)
		var ya := y0 + (ins if T else 0.0)
		var yb := y1 - (ins if B else 0.0)
		if T:
			draw_dashed_line(Vector2(xa, y0 + ins), Vector2(xb, y0 + ins), col, lw, dash)
		if B:
			draw_dashed_line(Vector2(xa, y1 - ins), Vector2(xb, y1 - ins), col, lw, dash)
		if L:
			draw_dashed_line(Vector2(x0 + ins, ya), Vector2(x0 + ins, yb), col, lw, dash)
		if R:
			draw_dashed_line(Vector2(x1 - ins, ya), Vector2(x1 - ins, yb), col, lw, dash)
		# Inner corners: both sides continue in the cage but the diagonal doesn't.
		if not L and not T and session.cage_index(i - 10) != k:
			draw_line(Vector2(x0, y0 + ins), Vector2(x0 + ins, y0 + ins), col, lw)
			draw_line(Vector2(x0 + ins, y0), Vector2(x0 + ins, y0 + ins), col, lw)
		if not R and not T and session.cage_index(i - 8) != k:
			draw_line(Vector2(x1 - ins, y0 + ins), Vector2(x1, y0 + ins), col, lw)
			draw_line(Vector2(x1 - ins, y0), Vector2(x1 - ins, y0 + ins), col, lw)
		if not L and not B and session.cage_index(i + 8) != k:
			draw_line(Vector2(x0, y1 - ins), Vector2(x0 + ins, y1 - ins), col, lw)
			draw_line(Vector2(x0 + ins, y1 - ins), Vector2(x0 + ins, y1), col, lw)
		if not R and not B and session.cage_index(i + 10) != k:
			draw_line(Vector2(x1 - ins, y1 - ins), Vector2(x1, y1 - ins), col, lw)
			draw_line(Vector2(x1 - ins, y1 - ins), Vector2(x1 - ins, y1), col, lw)
	# Sums: in the first (top-left) cell of each cage, on a small plate that
	# breaks the dashed line.
	var font: Font = Th.font_bold
	var fs := int(_cs * 0.22)
	var asc := font.get_ascent(fs)
	for k in session.cages.size():
		var cage: Dictionary = session.cages[k]
		var first: int = cage.cells[0]
		for j in cage.cells:
			first = mini(first, j)
		var r := _cell_rect(first)
		var txt := str(cage.sum)
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var plate := Rect2(r.position + Vector2(ins * 0.45, ins * 0.45), Vector2(tw + ins * 0.6, asc + ins * 0.2))
		var bg: Color = C.get("board", C.bg)
		if session.shows_error(first):
			bg = C.error_bg
		draw_rect(plate, bg)
		var col: Color = C.accent if k == sel_cage else C.text
		draw_string(font, (plate.position + Vector2(ins * 0.3, asc * 0.95)).round(), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
