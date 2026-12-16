extends Control
## First-launch "How to play" — three swipeable pages with live mini boards.

const DEMO := "53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79"
const DEMO_SOL := "534678912672195348198342567859761423426853791713924856961537284287419635345286179"
const PAGES := [
	{"title": "Fill the grid", "text": "Every row, column and 3×3 box must contain the digits 1 to 9 exactly once. Tap a cell, then tap a number."},
	{"title": "Pencil notes", "text": "Not sure yet? Turn on Notes to jot down the digits that could fit. They clear themselves as you solve."},
	{"title": "Lives & hints", "text": "You have 5 lives. Each wrong digit turns red and costs one. Stuck? A hint explains the next logical step."},
]

var _page := 0
var _title: Label
var _text: Label
var _board: SudokuBoard
var _dots: HBoxContainer
var _next: Button
var _swipe_from := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UI.bg_rect())
	var ins := Router.safe_insets()
	var col := UI.vbox(24)
	var m := UI.margin(col, 40, int(ins.top) + 24, 40, int(ins.bottom) + 40)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(m)

	var top := UI.hbox()
	top.add_child(UI.label("How to play", 26, "muted", true))
	top.add_child(UI.spacer(0, true))
	var skip := UI.button("Skip", "ghost", 26)
	skip.custom_minimum_size = Vector2(120, 72)
	skip.pressed.connect(_finish)
	top.add_child(skip)
	col.add_child(top)

	var holder := AspectRatioContainer.new()
	holder.ratio = 1.0
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board = SudokuBoard.new()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_board)
	col.add_child(holder)

	_title = UI.label("", 44, "text", true, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_title)
	_text = UI.wrap_label("", 28, "muted", HORIZONTAL_ALIGNMENT_CENTER)
	_text.custom_minimum_size.y = 130
	col.add_child(_text)
	_dots = UI.hbox(12)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_dots)
	_next = UI.button("Next", "primary", 32)
	_next.pressed.connect(_advance)
	col.add_child(_next)
	_show_page(0)


func _gui_input(e: InputEvent) -> void:
	# Horizontal swipe to change page.
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.pressed:
			_swipe_from = e.position.x
		elif _swipe_from >= 0:
			var dx: float = e.position.x - _swipe_from
			_swipe_from = -1
			if dx < -80:
				_advance()
			elif dx > 80 and _page > 0:
				_show_page(_page - 1)


func _advance() -> void:
	Sfx.play("tap")
	if _page < PAGES.size() - 1:
		_show_page(_page + 1)
	else:
		_finish()


func _show_page(i: int) -> void:
	_page = i
	_title.text = PAGES[i].title
	_text.text = PAGES[i].text
	_next.text = "Get started" if i == PAGES.size() - 1 else "Next"
	for c in _dots.get_children():
		c.queue_free()
	for k in PAGES.size():
		var d := Panel.new()
		d.custom_minimum_size = Vector2(36 if k == i else 14, 14)
		d.add_theme_stylebox_override("panel", Th.box(Th.c.accent if k == i else Th.c.surface2, 7))
		_dots.add_child(d)
	var s := GameSession.create(Sudoku.from_string(DEMO), Sudoku.from_string(DEMO_SOL), "easy", "classic")
	match i:
		0:
			s.input(2, 4, false)
			_board.bind(s)
			_board.select(2, false)
			_board.pop(2)
		1:
			s.notes[3] = (1 << 2) | (1 << 6)
			s.notes[5] = (1 << 2) | (1 << 6) | (1 << 8)
			s.notes[11] = (1 << 2) | (1 << 7)
			s.notes[19] = (1 << 2) | (1 << 7)
			_board.bind(s)
			_board.select(5, false)
		2:
			s.input(2, 4, false)
			s.input(3, 2, false)   # wrong → red
			_board.bind(s)
			_board.select(12, false)
			_board.glow(12)
	for n in [_title, _text, _board]:
		n.modulate.a = 0.0
		create_tween().tween_property(n, "modulate:a", 1.0, 0.25)


func on_back() -> bool:
	if _page > 0:
		_show_page(_page - 1)
	else:
		_finish()
	return true


func _finish() -> void:
	Store.section("meta")["onboarded"] = true
	Store.mark_dirty()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)
