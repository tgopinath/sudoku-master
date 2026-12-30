extends Control
## Kids mode level map: five worlds that grow from one missing number to a real
## Sudoku. 2 stars on a level opens the next. No ads, no timer, no lives.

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
	var total := KidsLevels.LEVELS.size() * 3
	var row := UI.hbox(20)
	row.add_child(UI.art("star", 96))
	var t := UI.vbox(10)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.label("%d / %d" % [KidsLevels.total_stars(), total], 38, "text", true))
	t.add_child(UI.progress_bar(float(KidsLevels.total_stars()) / total, "gold", 18))
	row.add_child(t)
	row.add_child(UI.art("trophy", 96))
	return UI.card(row, 24, 18)


func _world(w: int, cur: int) -> Control:
	## Picture first. A locked world shows only its picture and how close the child is.
	var info: Dictionary = KidsLevels.WORLDS[w]
	var color := Color(info.color)
	var open := KidsLevels.world_unlocked(w)
	var col := UI.vbox(16)
	var head := UI.hbox(20)
	var pic := UI.art("world%d" % (w + 1), 190 if open else 150)
	if not open:
		pic.modulate = Color(1, 1, 1, 0.5)
	head.add_child(pic)
	var t := UI.vbox(10)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.fit(UI.label(info.name, 34, "text", true), true))
	var lv := KidsLevels.levels_in(w)
	var need: int = lv.size() if open else info.need
	var have := KidsLevels.passed_in(w) if open else mini(KidsLevels.passed_in(w - 1), need)
	var row := UI.hbox(12)
	if not open:
		row.add_child(UI.art("lock", 48))
	var bar := UI.progress_bar(float(have) / need, "success", 16)
	bar.add_theme_stylebox_override("background", Th.box(Color(Th.c.text, 0.12), 8))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	row.add_child(UI.label("%d/%d" % [have, need], 24, "text", true))
	t.add_child(row)
	head.add_child(t)
	col.add_child(head)
	if open:
		var grid := UI.grid(4, 16)
		for i in lv:
			grid.add_child(_level_button(i, cur, color))
		col.add_child(grid)
	var card := UI.card(col, 22, 20, "surface", 32)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UI.tint(color, 0.24 if open else 0.12)
	return card


func _level_button(i: int, cur: int, color: Color) -> Control:
	var open := KidsLevels.unlocked(i)
	var got := KidsLevels.stars(i)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(120, 140)
	b.disabled = not open
	var bg: Color = color.lightened(0.55) if open else Color(Th.c.text, 0.08)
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
