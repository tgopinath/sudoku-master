extends Control
## One Kids mode level. No timer, no lives, no game over: a wrong number only
## wiggles. A friendly coach cheers, and after a couple of slips on the same
## spot the right number glows. Stars: 0 slips = 3, 1–2 = 2 (opens the next
## level), 3+ = 1 (finished! try again for 2).

const PRAISE := ["Yes!", "Super!", "You got it!", "Great thinking!", "Brilliant!", "Wow, nice!", "Keep going!"]
const OOPS := [
	"Not that one. Look at the numbers around it!",
	"Almost! Try another number.",
	"Hmm, that number is already there. Try again!",
	"Good try! Which number is missing?",
]
## Pastel tile per digit. Digits are drawn in dark ink (#1d2433), contrast > 10:1.
const TILE := ["ffd6d6", "ffe2b8", "fff1a8", "d3f2c4", "c4eef2", "cddcff", "e2d3ff", "ffd3ee", "e9e1cc"]
const INK := Color("1d2433")

var level := 0
var p: Dictionary
var _cells: Array[Button] = []
var _keys: Array[Button] = []
var _selected := -1
var _mistakes := 0
var _wrong_here := 0
var _helper_after := 2
var _coach: Label
var _stars: Array[TextureRect] = []
var _progress: ProgressBar
var _progress_lbl: Label
var _gaps_total := 0
var _done := false
const AUTO_SECONDS := 4.0
var _auto_btn: Button
var _auto_label := ""
var _auto_left := 0.0
var _auto_target := -1


func setup(params: Dictionary) -> void:
	level = int(params.get("level", 0))


func _ready() -> void:
	p = KidsLevels.make(level)
	# Struggled here before? The helper steps in after the first slip.
	_helper_after = 1 if KidsLevels.tries(level) > 0 and KidsLevels.stars(level) < KidsLevels.PASS_STARS else 2
	_gaps_total = p.values.count(0)
	var info: Dictionary = KidsLevels.WORLDS[KidsLevels.LEVELS[level].world]
	var col := UI.screen_root(self)
	col.add_child(UI.app_bar("Level %d · %s" % [level + 1, info.name], func(): Router.back()))
	var body := UI.vbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(UI.margin(body, 32, 0, 32, 32))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Coach bubble
	var bubble := UI.hbox(18)
	var face := UI.tex("star", 56, "gold")
	face.modulate = Color("b7791f")
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bubble.add_child(face)
	_coach = UI.wrap_label(info.tip, 28, "text")
	_coach.custom_minimum_size.y = 80
	_coach.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble.add_child(_coach)
	var card := UI.card(bubble, 24, 18)
	var sb: StyleBoxFlat = card.get_theme_stylebox("panel")
	sb.border_width_left = 10
	sb.border_color = Color(info.color)
	body.add_child(card)

	# Stars you're on track for + progress
	var row := UI.hbox(10)
	for k in 3:
		var s := UI.tex("star", 40, "text")
		s.modulate = Color("b7791f")
		_stars.append(s)
		row.add_child(s)
	row.add_child(UI.spacer(10))
	_progress_lbl = UI.label("", 25, "muted")
	_progress_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_progress_lbl)
	body.add_child(row)
	_progress = UI.progress_bar(0.0, "success", 14)
	body.add_child(_progress)

	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(_build_grid())
	body.add_child(center)
	body.add_child(_build_keys())

	_selected = p.values.find(0)
	_refresh()


# ------------------------------------------------------------ grid

func _cell_px() -> int:
	var widest := maxi(p.cols, p.rows if p.rows > 1 else 0)
	return clampi(int(600.0 / widest) - 8, 58, 150)


func _build_grid() -> Control:
	var px := _cell_px()
	var outer := GridContainer.new()
	outer.columns = p.cols / p.bc
	var gap := 12 if p.n <= 6 else 8
	outer.add_theme_constant_override("h_separation", gap)
	outer.add_theme_constant_override("v_separation", gap)
	_cells.resize(p.values.size())
	for b0 in range(0, p.rows, p.br):
		for b1 in range(0, p.cols, p.bc):
			var g := GridContainer.new()
			g.columns = p.bc
			g.add_theme_constant_override("h_separation", 4)
			g.add_theme_constant_override("v_separation", 4)
			for r in p.br:
				for c in p.bc:
					var i: int = (b0 + r) * p.cols + b1 + c
					g.add_child(_make_cell(i, px))
			outer.add_child(g)
	return outer


func _make_cell(i: int, px: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.custom_minimum_size = Vector2(px, px)
	b.add_theme_font_override("font", Th.font_digits)
	b.add_theme_font_size_override("font_size", int(px * 0.58))
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.pressed.connect(func():
		if not _done and p.values[i] == 0:
			Sfx.play("select")
			_selected = i
			_wrong_here = 0
			_refresh())
	_cells[i] = b
	return b


func _build_keys() -> Control:
	var row := UI.hbox(8 if p.n > 6 else 14)
	for d in range(1, p.n + 1):
		var b := Button.new()
		b.text = str(d)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(10, 118)
		b.add_theme_font_override("font", Th.font_digits)
		b.add_theme_font_size_override("font_size", 58 if p.n > 6 else 66)
		UI._style_button(b, Color(TILE[d - 1]), INK, 22)
		_tight(b)
		UI.press_fx(b)
		b.pressed.connect(_on_digit.bind(d))
		_keys.append(b)
		row.add_child(b)
	return row


static func _tight(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st)
		if sb:
			sb.content_margin_left = 0
			sb.content_margin_right = 0
			sb.content_margin_top = 0
			sb.content_margin_bottom = 0


func _refresh() -> void:
	for i in _cells.size():
		var b := _cells[i]
		var v: int = p.values[i]
		b.text = str(v) if v > 0 else ""
		if v > 0:
			UI._style_button(b, Color(TILE[v - 1]), INK, 18)
		elif i == _selected:
			UI._style_button(b, Color.WHITE, INK, 18, 6, Th.c.accent)
		else:
			UI._style_button(b, Color.WHITE, INK, 18, 3, Color("8a94a8"))
		_tight(b)
	var found: int = _gaps_total - p.values.count(0)
	_progress_lbl.text = "%d of %d found" % [found, _gaps_total]
	_progress.value = float(found) / maxf(1.0, _gaps_total)
	var on_track := KidsLevels.stars_for(_mistakes)
	for k in 3:
		_stars[k].texture = UI.icon("star" if k < on_track else "star_o")
		_stars[k].modulate = Color("b7791f") if k < on_track else Th.c.muted


# ------------------------------------------------------------ input

func _on_digit(d: int) -> void:
	if _done or _selected < 0:
		return
	var i := _selected
	if p.solution[i] != d:
		_mistakes += 1
		_wrong_here += 1
		Sfx.play("oops")
		Sfx.buzz(25)
		_wiggle(_cells[i])
		if _wrong_here >= _helper_after:
			_coach.text = "Psst… try the glowing number!"
			_glow_key(p.solution[i])
		else:
			_coach.text = OOPS[randi() % OOPS.size()]
		_refresh()
		return
	p.values[i] = d
	_wrong_here = 0
	Sfx.play("place")
	Sfx.buzz(12)
	_coach.text = PRAISE[randi() % PRAISE.size()]
	var b := _cells[i]
	b.scale = Vector2(1.25, 1.25)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.25)
	_stop_glow()
	_selected = p.values.find(0)
	_refresh()
	if _selected < 0:
		_finish()


func _wiggle(c: Control) -> void:
	var t := create_tween()
	t.tween_property(c, "rotation", 0.12, 0.05)
	t.tween_property(c, "rotation", -0.12, 0.08)
	t.tween_property(c, "rotation", 0.06, 0.06)
	t.tween_property(c, "rotation", 0.0, 0.05)


func _glow_key(d: int) -> void:
	_stop_glow()
	var k := _keys[d - 1]
	var t := k.create_tween().set_loops()
	k.set_meta("glow", t)
	t.tween_property(k, "scale", Vector2(1.15, 1.15), 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(k, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)


func _stop_glow() -> void:
	for k in _keys:
		if k.has_meta("glow"):
			(k.get_meta("glow") as Tween).kill()
			k.remove_meta("glow")
			k.scale = Vector2.ONE


func on_back() -> bool:
	return false


# ------------------------------------------------------------ finish

func _finish() -> void:
	_done = true
	var got := KidsLevels.stars_for(_mistakes)
	KidsLevels.add_try(level)
	var opened := KidsLevels.record(level, got)
	Sfx.play("unit")
	for c in _cells:
		var t := create_tween()
		t.tween_property(c, "scale", Vector2(1.12, 1.12), 0.12)
		t.tween_property(c, "scale", Vector2.ONE, 0.18)
	await get_tree().create_timer(0.7).timeout
	_show_result(got, opened)


func _show_result(got: int, opened: Dictionary) -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var col := UI.vbox(20)
	col.custom_minimum_size.x = 580

	var stars := UI.hbox(14)
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	var icons: Array[TextureRect] = []
	for k in 3:
		var s := UI.tex("star_o", 96, "text")
		s.modulate = Th.c.muted
		s.pivot_offset = Vector2(48, 48)
		icons.append(s)
		stars.add_child(s)
	col.add_child(stars)

	var passed := got >= KidsLevels.PASS_STARS
	var nxt := KidsLevels.next_level(level) if passed else -1
	var last := passed and nxt < 0
	var title: String = {3: "Perfect! You're a superstar!", 2: "Great job!", 1: "You solved it!"}[got]
	col.add_child(UI.wrap_label(title, 44, "text", HORIZONTAL_ALIGNMENT_CENTER))
	var msg := ""
	var w: int = KidsLevels.LEVELS[level].world
	if last:
		msg = "You finished every level. You're a real Sudoku champion!"
	elif int(opened.world) >= 0:
		msg = "Hooray! A new world is open: %s!" % KidsLevels.WORLDS[opened.world].name
	elif passed:
		msg = "Level %d is open!" % (nxt + 1) if int(opened.next) >= 0 else "Want to try for 3 stars, or keep going?"
		if w + 1 < KidsLevels.WORLDS.size() and not KidsLevels.world_unlocked(w + 1):
			var left: int = int(KidsLevels.WORLDS[w + 1].need) - KidsLevels.passed_in(w)
			msg += " Pass %d more to open %s." % [left, KidsLevels.WORLDS[w + 1].name]
	else:
		msg = "That was hard, and you didn't give up! Get 2 stars to open the next level. The glowing number will help you. You can do it!"
	col.add_child(UI.wrap_label(msg, 28, "muted", HORIZONTAL_ALIGNMENT_CENTER))

	# Keep the flow going: the next level (or a fresh try) starts by itself after
	# a short countdown. Stop is always there, big and clear.
	var auto_level := nxt if passed else level
	var auto := not last
	var go := UI.button("", "primary", 32, "play")
	go.pressed.connect(func(): _auto_go(auto_level))
	if auto:
		col.add_child(go)
	_auto_btn = go
	_auto_label = "Next level" if passed else "Try again"
	_auto_left = AUTO_SECONDS + 1.6   # stars animate first
	_auto_target = auto_level if auto else -1
	_update_auto()
	if passed and auto:
		var again := UI.button("Play this level again", "ghost", 26, "restart")
		again.pressed.connect(func(): _auto_go(level))
		col.add_child(again)
	var stop := UI.button("Stop for now" if auto else "Level map", "secondary", 30, "home")
	stop.pressed.connect(func():
		_auto_target = -1
		Sfx.play("tap")
		Router.back())
	col.add_child(stop)

	center.add_child(UI.card(col, 36, 36, "bg", 34))
	add_child(layer)
	layer.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(layer, "modulate:a", 1.0, 0.2)
	for k in got:
		var s := icons[k]
		t.tween_callback(func():
			s.texture = UI.icon("star")
			s.modulate = Color("e0a21b")
			s.scale = Vector2(0.3, 0.3)
			Sfx.play("star"))
		t.tween_property(s, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if passed:
		t.tween_callback(func(): Sfx.play("win"))


func _process(delta: float) -> void:
	if _auto_target < 0:
		return
	_auto_left -= delta
	_update_auto()
	if _auto_left <= 0.0:
		_auto_go(_auto_target)


func _update_auto() -> void:
	if _auto_btn == null:
		return
	var n := ceili(minf(_auto_left, AUTO_SECONDS))
	_auto_btn.text = "%s in %d…" % [_auto_label, maxi(n, 1)] if _auto_target >= 0 else _auto_label


func _auto_go(target: int) -> void:
	if target < 0 or is_queued_for_deletion():
		return
	_auto_target = -1
	Sfx.play("tap")
	Router.replace("kids_play", {"level": target})


func _dev_solve(slips: int) -> void:
	## Debug builds only: make `slips` mistakes, then fill every gap.
	if not OS.is_debug_build():
		return
	for k in slips:
		_on_digit(p.solution[_selected] % p.n + 1)
	while _selected >= 0:
		_on_digit(p.solution[_selected])
