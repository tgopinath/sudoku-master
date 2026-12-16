extends Control
## Warm-up before a new puzzle: three quick tasks that build up to Sudoku.
##   1. Missing number: one row of 1–9 with a gap.
##   2. Finish the box: a 3×3 box with two gaps.
##   3. Mini Sudoku: a 4×4 grid (digits 1–4) with one gap per row.
## No lives, no timer: a wrong tap just shakes. Skip is always on screen.
## The game's timer waits while this overlay is open (Router.has_overlay()).

const ROUNDS := [
	{"title": "Find the missing number", "text": "This row needs every digit from 1 to 9. Which one is missing?"},
	{"title": "Finish the box", "text": "A 3×3 box holds 1 to 9 once each. Fill the two gaps."},
	{"title": "Mini Sudoku", "text": "Rows, columns and 2×2 boxes each hold 1 to 4. Fill the gaps."},
]

var _round := -1
var _values: Array = []      # current digits, 0 = gap
var _solution: Array = []
var _selected := -1
var _cells: Array[Button] = []
var _step: Label
var _title: Label
var _text: Label
var _grid_holder: CenterContainer
var _keys_holder: Control
var _body: VBoxContainer
var _done := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UI.bg_rect())
	var ins := Router.safe_insets()
	var col := UI.vbox(20)
	var m := UI.margin(col, 36, int(ins.top) + 16, 36, int(ins.bottom) + 32)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(m)

	var top := UI.hbox(12)
	top.add_child(UI.tex("bolt", 36, "accent"))
	top.add_child(UI.label("Warm-up", 28, "text", true))
	_step = UI.label("", 24, "muted")
	_step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_step)
	var skip := UI.button("Skip", "ghost", 26)
	skip.custom_minimum_size = Vector2(120, 72)
	skip.pressed.connect(func(): Sfx.play("tap"); _close())
	top.add_child(skip)
	col.add_child(top)

	_body = UI.vbox(20)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_body)
	_title = UI.label("", 42, "text", true, HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(UI.spacer(10))
	_body.add_child(_title)
	_text = UI.wrap_label("", 26, "muted", HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(_text)
	_grid_holder = CenterContainer.new()
	_grid_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(_grid_holder)
	_keys_holder = UI.vbox(0)
	_body.add_child(_keys_holder)
	_next_round()


# ------------------------------------------------------------ rounds

func _next_round() -> void:
	_round += 1
	if _round >= ROUNDS.size():
		_show_done()
		return
	_step.text = "· %d of %d" % [_round + 1, ROUNDS.size()]
	_title.text = ROUNDS[_round].title
	_text.text = ROUNDS[_round].text
	match _round:
		0: _make_row()
		1: _make_box()
		2: _make_mini()
	for n in [_title, _text, _grid_holder]:
		n.modulate.a = 0.0
		create_tween().tween_property(n, "modulate:a", 1.0, 0.25)


func _digits(n: int) -> Array:
	var d := range(1, n + 1)
	d.shuffle()
	return d


func _make_row() -> void:
	_solution = _digits(9)
	_values = _solution.duplicate()
	_values[randi() % 9] = 0
	_build_grid(1, 9, 1, 3, 62)
	_build_keys(9)


func _make_box() -> void:
	_solution = _digits(9)
	_values = _solution.duplicate()
	var idx := range(9)
	idx.shuffle()
	_values[idx[0]] = 0
	_values[idx[1]] = 0
	_build_grid(3, 3, 3, 3, 130)
	_build_keys(9)


func _make_mini() -> void:
	# A valid 4×4 grid, relabelled and shuffled within bands/stacks.
	var base := [[1, 2, 3, 4], [3, 4, 1, 2], [2, 1, 4, 3], [4, 3, 2, 1]]
	var relabel := _digits(4)
	var rows := [0, 1, 2, 3]
	if randi() % 2: rows = [1, 0, 2, 3]
	if randi() % 2: rows = [rows[0], rows[1], 3, 2]
	if randi() % 2: rows = [rows[2], rows[3], rows[0], rows[1]]
	var cols := [0, 1, 2, 3]
	if randi() % 2: cols = [1, 0, 2, 3]
	if randi() % 2: cols = [cols[0], cols[1], 3, 2]
	_solution = []
	for r in 4:
		for c in 4:
			_solution.append(relabel[base[rows[r]][cols[c]] - 1])
	_values = _solution.duplicate()
	var gap_cols := [0, 1, 2, 3]
	gap_cols.shuffle()
	for r in 4:   # one gap per row and per column: every gap has one answer
		_values[r * 4 + gap_cols[r]] = 0
	_build_grid(4, 4, 2, 2, 118)
	_build_keys(4)


# ------------------------------------------------------------ grid

func _build_grid(rows: int, cols: int, box_r: int, box_c: int, cell: int) -> void:
	for ch in _grid_holder.get_children():
		ch.queue_free()
	_cells.clear()
	_cells.resize(rows * cols)
	var outer := GridContainer.new()
	outer.columns = cols / box_c
	outer.add_theme_constant_override("h_separation", 14)
	outer.add_theme_constant_override("v_separation", 14)
	for br in rows / box_r:
		for bc in cols / box_c:
			var g := GridContainer.new()
			g.columns = box_c
			g.add_theme_constant_override("h_separation", 6)
			g.add_theme_constant_override("v_separation", 6)
			for r in box_r:
				for c in box_c:
					var i := (br * box_r + r) * cols + bc * box_c + c
					g.add_child(_make_cell(i, cell))
			outer.add_child(g)
	_grid_holder.add_child(outer)
	_selected = _values.find(0)
	_refresh_cells()


func _make_cell(i: int, px: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(px, px)
	b.clip_text = true   # size comes from px, not from the digit
	b.add_theme_font_override("font", Th.font_digits)
	b.add_theme_font_size_override("font_size", int(px * 0.55))
	b.pressed.connect(func():
		if _values[i] == 0:
			Sfx.play("select")
			_selected = i
			_refresh_cells())
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	_cells[i] = b
	return b


func _refresh_cells() -> void:
	for i in _cells.size():
		var b := _cells[i]
		var v: int = _values[i]
		b.text = Sudoku.sym(v) if v > 0 else ""
		var bg: Color = Th.c.surface
		var border := 0
		if i == _selected:
			bg = Color(Th.c.accent, 0.18)
			border = 4
		elif v == 0:
			bg = Th.c.bg
			border = 3
		UI._style_button(b, bg, Th.c.given, 16, border, Th.c.accent if i == _selected else Th.c.surface2)
		_tight(b)


# ------------------------------------------------------------ keypad

func _build_keys(n: int) -> void:
	for ch in _keys_holder.get_children():
		ch.queue_free()
	var row := UI.hbox(8 if n > 4 else 20)
	for d in range(1, n + 1):
		var b := Button.new()
		b.text = Sudoku.sym(d)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(10, 112 if n > 4 else 120)
		b.clip_text = true
		b.add_theme_font_override("font", Th.font_digits)
		b.add_theme_font_size_override("font_size", 60 if n > 4 else 64)
		UI._style_button(b, Th.c.surface if n <= 4 else Color(0, 0, 0, 0), Th.c.user, 22)
		_tight(b)
		UI.press_fx(b)
		b.pressed.connect(_on_digit.bind(d))
		row.add_child(b)
	_keys_holder.add_child(row)


static func _tight(b: Button) -> void:
	## The kit's button padding is wider than a grid cell; drop it so digits fit.
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st)
		if sb:
			sb.content_margin_left = 0
			sb.content_margin_right = 0
			sb.content_margin_top = 0
			sb.content_margin_bottom = 0


func _on_digit(d: int) -> void:
	if _done or _selected < 0:
		return
	var i := _selected
	if _solution[i] != d:
		Sfx.play("error")
		Sfx.buzz(40)
		_shake(_cells[i])
		return
	_values[i] = d
	Sfx.play("place")
	Sfx.buzz(12)
	var b := _cells[i]
	b.scale = Vector2(1.18, 1.18)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.2)
	_selected = _values.find(0)
	_refresh_cells()
	if _selected < 0:
		Sfx.play("unit")
		for c in _cells:
			var t := create_tween()
			t.tween_property(c, "modulate", Color(Th.c.success, 1.0).lightened(0.4), 0.15)
			t.tween_property(c, "modulate", Color.WHITE, 0.25)
		get_tree().create_timer(0.7).timeout.connect(_next_round)


func _shake(c: Control) -> void:
	var x := c.position.x
	var t := create_tween()
	for k in [10.0, -10.0, 6.0, -6.0, 0.0]:
		t.tween_property(c, "position:x", x + k, 0.04)


# ------------------------------------------------------------ finish

func _show_done() -> void:
	_done = true
	_step.text = ""
	for ch in _body.get_children():
		ch.queue_free()
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := UI.vbox(22)
	col.custom_minimum_size.x = 560
	col.add_child(UI.tex("check", 110, "success"))
	col.add_child(UI.label("Warmed up!", 46, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UI.wrap_label("Same rules, bigger grid. Your puzzle is ready.", 27, "muted", HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UI.spacer(10))
	var go := UI.button("Start puzzle", "primary", 32, "play")
	go.pressed.connect(func(): Sfx.play("tap"); _close())
	col.add_child(go)
	var off := UI.button("Don't show warm-ups again", "ghost", 24)
	off.pressed.connect(func():
		Settings.set_value("warmup", false)
		Router.toast("Warm-ups off. Turn them back on in Settings.", 2.6)
		_close())
	col.add_child(off)
	center.add_child(col)
	_body.add_child(center)
	Sfx.play("win")


func on_back() -> bool:
	_close()
	return true


func _close() -> void:
	if is_queued_for_deletion():
		return
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)
