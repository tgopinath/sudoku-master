extends Control
## Kids mode level map: five worlds that grow from one missing number to a real
## Sudoku. 2 stars on a level opens the next. No ads, no timer, no lives.

const CHEERS := [
	"Ready for a puzzle? Let's go!",
	"Every star makes you smarter!",
	"Tap the glowing level to play.",
	"You're getting better every day!",
]

var _current_btn: Control


func _ready() -> void:
	# A main tab (bottom bar → Kids), so it has the tab bar instead of a back button.
	var content := UI.tab_screen(self, "kids", "Kids Mode")
	var sc: ScrollContainer = content.get_parent().get_parent()

	content.add_child(_header())
	var cur := KidsLevels.current_level()
	for w in KidsLevels.WORLDS.size():
		content.add_child(_world(w, cur))
	if _current_btn:
		(func():
			await get_tree().process_frame
			sc.ensure_control_visible(_current_btn)).call_deferred()


func _header() -> Control:
	var row := UI.hbox(20)
	var star := UI.tex("star", 72, "gold")
	row.add_child(star)
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.label("%d of %d stars" % [KidsLevels.total_stars(), KidsLevels.LEVELS.size() * 3], 32, "text", true))
	t.add_child(UI.wrap_label(CHEERS[randi() % CHEERS.size()], 25, "muted"))
	row.add_child(t)
	return UI.card(row, 28, 24)


func _world(w: int, cur: int) -> Control:
	var info: Dictionary = KidsLevels.WORLDS[w]
	var col := UI.vbox(16)
	var head := UI.hbox(14)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(28, 28)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", Th.box(Color(info.color), 14))
	head.add_child(dot)
	head.add_child(UI.label("World %d · %s" % [w + 1, info.name], 30, "text", true))
	col.add_child(head)
	col.add_child(UI.wrap_label(info.tip, 24, "muted"))
	var lv := KidsLevels.levels_in(w)
	if KidsLevels.world_unlocked(w):
		col.add_child(UI.label("%d of %d levels passed" % [KidsLevels.passed_in(w), lv.size()], 23, "muted", true))
	else:
		# Locked world: say exactly what opens it, and how close the child is.
		var need: int = info.need
		var have := mini(KidsLevels.passed_in(w - 1), need)
		var req := UI.hbox(12)
		var lock := UI.tex("lock", 34, "muted")
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		req.add_child(lock)
		req.add_child(UI.wrap_label("Pass %d levels in %s to open (%d of %d)" % [need, KidsLevels.WORLDS[w - 1].name, have, need], 24, "text"))
		col.add_child(req)
		col.add_child(UI.progress_bar(float(have) / need, "success", 12))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	for i in lv:
		grid.add_child(_level_button(i, cur, Color(info.color)))
	col.add_child(grid)
	var card := UI.card(col, 24, 24)
	var sb: StyleBoxFlat = card.get_theme_stylebox("panel")
	sb.border_width_left = 10
	sb.border_color = Color(info.color)
	return card


func _level_button(i: int, cur: int, color: Color) -> Control:
	var open := KidsLevels.unlocked(i)
	var got := KidsLevels.stars(i)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(120, 140)
	b.disabled = not open
	var bg: Color = color.lightened(0.55) if open else Th.c.surface2
	UI._style_button(b, bg, Color("1d2433"), 28, 5 if i == cur else 0, Color("1d2433"))
	var v := UI.vbox(4)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if open:
		var n := Label.new()
		n.text = str(i + 1)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.add_theme_font_override("font", Th.font_bold)
		n.add_theme_font_size_override("font_size", 46)
		n.add_theme_color_override("font_color", Color("1d2433"))   # dark on pastel: WCAG AAA
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(n)
		var stars := UI.hbox(2)
		stars.alignment = BoxContainer.ALIGNMENT_CENTER
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in 3:
			var s := UI.tex("star" if k < got else "star_o", 26, "text")
			s.modulate = Color("b7791f") if k < got else Color("4a5568")
			stars.add_child(s)
		v.add_child(stars)
	else:
		var lock := UI.tex("lock", 44, "muted")
		lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(lock)
	b.add_child(v)
	UI.press_fx(b)
	b.pressed.connect(func():
		Sfx.play("tap")
		Router.go("kids_play", {"level": i}))
	if i == cur and open:
		_current_btn = b
		var t := b.create_tween().set_loops()
		t.tween_property(b, "scale", Vector2(1.06, 1.06), 0.6).set_trans(Tween.TRANS_SINE)
		t.tween_property(b, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	return b
