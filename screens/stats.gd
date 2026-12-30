extends Control
## Statistics: overall + per difficulty; advanced section for Premium.

var _filter := "all"
var _content: VBoxContainer


func setup(p: Dictionary) -> void:
	_filter = p.get("filter", "all")


func _ready() -> void:
	var trophy := UI.icon_button("trophy", "text")
	trophy.pressed.connect(func(): Sfx.play("tap"); Router.go("achievements"))
	_content = UI.tab_screen(self, "stats", "Statistics", [trophy])
	_rebuild()


func _rebuild() -> void:
	for c in _content.get_children():
		c.queue_free()
	_content.add_child(_chips())
	var s: Dictionary = Stats.total() if _filter == "all" else Stats.of(_filter)

	_content.add_child(_overview(s))
	var best := 0
	var avg := 0
	if _filter == "all":
		for d in Stats.DIFFICULTIES:
			var b: int = Stats.of(d).best_time
			if b > 0 and (best == 0 or b < best):
				best = b
		avg = int(s.total_time / s.won) if s.won > 0 else 0
	else:
		best = s.best_time
		avg = Stats.avg_time(_filter)
	if _filter == "all":
		_content.add_child(_wins_chart())
	_content.add_child(_tiles([
		["bolt", "Best time", Stats.fmt_time(best), Color("ffc21a")],
		["stopwatch", "Average", Stats.fmt_time(avg), Color("ff7a59")],
		["flame", "Win streak", str(s.cur_streak), Color("ff9d1c")],
		["trophy", "Best streak", str(s.best_streak), Color("ffb020")],
		["calendar", "Daily streak", str(Stats.current_daily_streak()), Color("f4505e")],
		["heart", "Mistakes", str(s.mistakes), Color("ff7fb2")],
	]))
	_content.add_child(_advanced(s))


func _overview(s: Dictionary) -> Control:
	## Win rate as a big ring, with games played, won and perfect beside it.
	var color: Color = UI.LEVEL_COLORS.get(_filter, Th.c.accent)
	var row := UI.hbox(28)
	var mid := UI.vbox(0)
	mid.add_child(UI.label("%d%%" % int(round(Stats.win_rate(s) * 100)), 52, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
	mid.add_child(UI.label("win rate", 23, "muted", false, HORIZONTAL_ALIGNMENT_CENTER))
	row.add_child(UI.ring(Stats.win_rate(s), 250, color, 26, Color(Th.c.text, 0.09)).with(mid))
	var col := UI.vbox(14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for it in [["level3", s.played, "played"], ["trophy", s.won, "won"], ["shield", s.perfect, "perfect"]]:
		var r := UI.hbox(14)
		r.add_child(UI.art(it[0], 68))
		r.add_child(UI.label(str(it[1]), 36, "text", true))
		r.add_child(UI.fit(UI.label(it[2], 23, "muted")))
		col.add_child(r)
	row.add_child(col)
	var card := UI.card(row, 26, 26, "surface", 30)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UI.tint(color, 0.1)
	return card


func _wins_chart() -> Control:
	## Wins per difficulty: one bar each, labelled by its block tower.
	var top := 1
	for d in Stats.DIFFICULTIES:
		top = maxi(top, int(Stats.of(d).won))
	var row := UI.hbox(8)
	for d in Stats.DIFFICULTIES:
		var won := int(Stats.of(d).won)
		var col := UI.vbox(6)
		col.alignment = BoxContainer.ALIGNMENT_END
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UI.label(str(won), 24, "text" if won > 0 else "muted", true, HORIZONTAL_ALIGNMENT_CENTER))
		var bar := Panel.new()
		bar.custom_minimum_size = Vector2(52, maxf(10.0, 150.0 * won / top))
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("panel", Th.box(UI.LEVEL_COLORS[d] if won > 0 else Color(Th.c.text, 0.1), 12 if won > 0 else 5))
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(bar)
		var a := UI.art(UI.level_art(d), 78)
		a.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(a)
		var l := UI.fit(UI.label(Stats.DIFF_NAMES[d], 18, "muted", false, HORIZONTAL_ALIGNMENT_CENTER))
		l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		col.add_child(l)
		row.add_child(col)
	return UI.card(row, 16, 22, "surface", 30)


func _chips() -> Control:
	var sc: ScrollContainer = preload("res://ui/smooth_scroll.gd").new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = 80
	sc.get_h_scroll_bar().modulate.a = 0.0
	var row := UI.hbox(10)
	sc.add_child(row)
	var opts := ["all"] + Stats.DIFFICULTIES
	for o in opts:
		var b := Button.new()
		b.text = "All" if o == "all" else Stats.DIFF_NAMES[o]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 68
		b.add_theme_font_override("font", Th.font_bold)
		b.add_theme_font_size_override("font_size", Settings.fs(23))
		var sel: bool = o == _filter
		UI._style_button(b, Th.c.accent if sel else Th.c.surface, Th.c.accent_text if sel else Th.c.muted, 34)
		var val: String = o
		b.pressed.connect(func():
			Sfx.play("tap")
			_filter = val
			set_meta("params", {"filter": val})
			_rebuild())
		row.add_child(b)
	return sc


func _tiles(items: Array) -> Control:
	var g := UI.grid(2, 18)
	for it in items:
		var row := UI.hbox(14)
		row.add_child(UI.art(it[0], 96))
		var col := UI.vbox(0)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UI.fit(UI.label(it[2], 36, "text", true)))
		col.add_child(UI.fit(UI.label(it[1], 21, "muted")))
		row.add_child(col)
		var card := UI.card(row, 14, 16, "surface", 28)
		(card.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UI.tint(it[3], 0.13)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(card)
	return g


func _advanced(s: Dictionary) -> Control:
	var col := UI.vbox(16)
	var won := maxi(1, int(s.won))
	var rows := [
		["Hints per win", "%.1f" % (float(s.hints) / won)],
		["Mistakes per game", "%.1f" % (float(s.mistakes) / maxi(1, int(s.played)))],
		["Wins without hints", str(s.no_hint)],
		["Games abandoned / lost", str(s.lost)],
	]
	for r in rows:
		var row := UI.hbox()
		var l := UI.fit(UI.label(r[0], 26, "text"), true)
		row.add_child(l)
		row.add_child(UI.label(r[1], 26, "text", true))
		col.add_child(row)
	col.add_child(UI.spacer(4))
	col.add_child(UI.label("By mode", 24, "muted", true))
	for m in Stats.MODES:
		var md := Stats.mode(m)
		var row := UI.hbox()
		var l := UI.fit(UI.label(Stats.MODE_NAMES[m], 25, "text"))
		row.add_child(l)
		row.add_child(UI.label("%d / %d won · best %s" % [md.won, md.played, Stats.fmt_time(int(md.best_time))], 23, "muted"))
		col.add_child(row)
	col.add_child(UI.spacer(4))
	col.add_child(UI.label("Win rate by difficulty", 24, "muted", true))
	for d in Stats.DIFFICULTIES:
		var ds := Stats.of(d)
		var row := UI.hbox(14)
		var l := UI.label(Stats.DIFF_NAMES[d], 23, "text")
		l.custom_minimum_size.x = 130
		row.add_child(l)
		var bar := UI.progress_bar(Stats.win_rate(ds), "accent", 14)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		var pct := UI.label("%d%%" % int(round(Stats.win_rate(ds) * 100)), 22, "muted", false, HORIZONTAL_ALIGNMENT_RIGHT)
		pct.custom_minimum_size.x = 70
		row.add_child(pct)
		col.add_child(row)
	var card := UI.card(col, 28, 26)
	if Monetization.is_premium():
		return card
	# Free users: one Premium card instead of a blurred table.
	var h := UI.hero(Color("4a3192"), Color("2a1a5e"), 212, func(): Router.go("store"), UI.art("crown", 186), 186)
	h[1].add_child(UI.white("More stats", 36))
	h[1].add_child(UI.pill("Unlock Premium", Color.WHITE, Color("3a2478"), 25, "lock"))
	return h[0]
