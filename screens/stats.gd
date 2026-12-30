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

	_content.add_child(UI.section_title("Games"))
	_content.add_child(_tiles([
		["grid", "Played", str(s.played)],
		["check", "Won", str(s.won)],
		["target", "Win rate", "%d%%" % int(round(Stats.win_rate(s) * 100))],
		["shield", "Perfect wins", str(s.perfect)],
	]))
	_content.add_child(UI.section_title("Time"))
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
	_content.add_child(_tiles([
		["bolt", "Best time", Stats.fmt_time(best)],
		["timer", "Average", Stats.fmt_time(avg)],
	]))
	_content.add_child(UI.section_title("Streaks"))
	_content.add_child(_tiles([
		["flame", "Current win streak", str(s.cur_streak)],
		["trophy", "Best win streak", str(s.best_streak)],
		["calendar", "Daily streak", str(Stats.current_daily_streak())],
		["heart_o", "Total mistakes", str(s.mistakes)],
	]))
	_content.add_child(UI.section_title("Advanced"))
	_content.add_child(_advanced(s))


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
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	for it in items:
		var col := UI.vbox(6)
		var ic := UI.tex(it[0], 36, "accent")
		ic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(ic)
		col.add_child(UI.fit(UI.label(it[2], 40, "text", true)))
		col.add_child(UI.fit(UI.label(it[1], 22, "muted"), true))
		var card := UI.card(col, 24, 22)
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
	# Locked preview for free users.
	var wrap := Control.new()
	wrap.custom_minimum_size.y = 300
	wrap.clip_contents = true
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	card.modulate.a = 0.25
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(card)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lock := UI.vbox(12)
	lock.add_child(UI.tex("lock", 52, "accent"))
	lock.add_child(UI.label("Advanced stats are Premium", 28, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
	var b := UI.button("Unlock Premium", "primary", 26, "crown")
	b.custom_minimum_size = Vector2(340, 80)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): Sfx.play("tap"); Router.go("store"))
	lock.add_child(b)
	center.add_child(lock)
	wrap.add_child(center)
	return wrap
