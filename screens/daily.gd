extends Control
## Daily puzzle calendar + streak + weekly challenge.

var _month := 0
var _year := 0
var _selected := ""
var _content: VBoxContainer


func setup(p: Dictionary) -> void:
	var t := DateUtil.parts(DateUtil.today())
	_year = int(p.get("year", t.year))
	_month = int(p.get("month", t.month))
	_selected = DateUtil.today()


func _ready() -> void:
	if _year == 0:
		setup({})
	_content = UI.tab_screen(self, "daily", "Daily Challenge")
	_rebuild()


func _rebuild() -> void:
	for c in _content.get_children():
		c.queue_free()
	_content.add_child(_streak_card())
	_content.add_child(_calendar())
	_content.add_child(_day_card())
	_content.add_child(UI.spacer(4))
	_content.add_child(UI.section_title("This week"))
	_content.add_child(_weekly_card())


func _streak_card() -> Control:
	var m := Stats.daily_meta()
	var streak := Stats.current_daily_streak()
	var row := UI.hbox(20)
	row.add_child(UI.tex("flame", 64, "gold" if streak > 0 else "faint"))
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.fit(UI.label(UI.plural(streak, "day") + " streak", 32, "text", true)))
	var next := 0
	for k in Stats.DAILY_STREAK_REWARDS.keys():
		if k > streak and (next == 0 or k < next):
			next = k
	var sub := "Best: " + UI.plural(int(m.best_daily_streak), "day")
	if next > 0:
		sub += " · %s more for +%s" % [UI.plural(next - streak, "day"), UI.plural(Stats.DAILY_STREAK_REWARDS[next], "hint")]
	t.add_child(UI.wrap_label(sub, 22, "muted"))
	row.add_child(t)
	return UI.card(row, 28, 24)


func _calendar() -> Control:
	var col := UI.vbox(14)
	var head := UI.hbox(8)
	var prev := UI.icon_button("back", "text", 76, 36)
	prev.pressed.connect(func(): _shift_month(-1))
	head.add_child(prev)
	var title := UI.label("%s %d" % [DateUtil.month_name(_month), _year], 32, "text", true, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	var today := DateUtil.parts(DateUtil.today())
	var nxt := UI.icon_button("chevron", "text", 76, 36)
	nxt.disabled = _year > today.year or (_year == today.year and _month >= today.month)
	nxt.pressed.connect(func(): _shift_month(1))
	head.add_child(nxt)
	col.add_child(head)

	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 6)
	for d in ["M", "T", "W", "T", "F", "S", "S"]:
		var l := UI.label(d, 22, "faint", true, HORIZONTAL_ALIGNMENT_CENTER)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(l)
	var first := "%04d-%02d-01" % [_year, _month]
	for k in DateUtil.weekday(first):
		grid.add_child(Control.new())
	var today_s := DateUtil.today()
	var daily := Store.section("daily")
	var done_count := 0
	for day in range(1, DateUtil.days_in_month(_year, _month) + 1):
		var date := "%04d-%02d-%02d" % [_year, _month, day]
		var future := date > today_s
		var rec: Dictionary = daily.get(date, {})
		if not rec.is_empty():
			done_count += 1
		grid.add_child(_day_cell(day, date, future, rec, date == today_s))
	col.add_child(grid)
	var dim := DateUtil.days_in_month(_year, _month)
	col.add_child(UI.label("%d / %d solved this month" % [done_count, dim], 22, "muted", false, HORIZONTAL_ALIGNMENT_CENTER))
	# Monthly medal: longest run of dailies solved on their own day.
	var run := Seasons.month_streak(daily, _year, _month)
	var medal := Seasons.medal_for(run, Seasons.MONTH_THRESHOLDS)
	var mrow := UI.hbox(12)
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	var md := preload("res://ui/medal.gd").new()
	md.setup(medal, 40)
	mrow.add_child(md)
	var goal := Seasons.next_threshold(run, Seasons.MONTH_THRESHOLDS)
	var txt := "Monthly medal · best run %s" % UI.plural(run, "day")
	if goal > 0:
		txt += " · %d for %s" % [goal, Seasons.MEDAL_NAMES[Seasons.medal_for(goal, Seasons.MONTH_THRESHOLDS)].to_lower()]
	mrow.add_child(UI.label(txt, 21, "muted"))
	col.add_child(mrow)
	return UI.card(col, 20, 20)


func _day_cell(day: int, date: String, future: bool, rec: Dictionary, is_today: bool) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 86)
	b.disabled = future
	var sel := date == _selected
	var bg := Color(0, 0, 0, 0)
	var fg: Color = Th.c.faint if future else Th.c.text
	if not rec.is_empty():
		bg = Th.c.accent
		fg = Th.c.accent_text
	UI._style_button(b, bg, fg, 43, 3 if (sel or is_today) else 0, Th.c.accent if sel else Th.c.faint)
	b.text = str(day)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sbx: StyleBox = b.get_theme_stylebox(st)
		sbx.content_margin_left = 2
		sbx.content_margin_right = 2
	b.custom_minimum_size.x = 10
	b.add_theme_font_override("font", Th.font_bold if is_today or not rec.is_empty() else Th.font)
	b.add_theme_font_size_override("font_size", Settings.fs(26))
	if not rec.is_empty():
		var stars := UI.hbox(0)
		stars.alignment = BoxContainer.ALIGNMENT_CENTER
		stars.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		stars.offset_top = -22
		stars.offset_bottom = -4
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in int(rec.get("stars", 1)):
			var s := UI.tex("star", 14, "gold")
			s.modulate = Th.c.gold.lightened(0.3)
			stars.add_child(s)
		b.add_child(stars)
	b.pressed.connect(func():
		Sfx.play("select")
		_selected = date
		_rebuild())
	return b


func _day_card() -> Control:
	var p := DateUtil.parts(_selected)
	var rec: Dictionary = Store.section("daily").get(_selected, {})
	var col := UI.vbox(14)
	var row := UI.hbox(16)
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.label("%s %d, %d" % [DateUtil.month_name(p.month), p.day, p.year], 30, "text", true))
	t.add_child(UI.label(Stats.DIFF_NAMES[PuzzleBank.daily_difficulty(_selected)] + (" · Today" if _selected == DateUtil.today() else ""), 24, "muted"))
	row.add_child(t)
	if not rec.is_empty():
		var st := UI.hbox(2)
		for k in 3:
			st.add_child(UI.tex("star" if k < int(rec.stars) else "star_o", 36, "gold" if k < int(rec.stars) else "faint"))
		row.add_child(st)
	col.add_child(row)
	if not rec.is_empty():
		col.add_child(UI.label("Solved in %s with %d mistake%s" % [Stats.fmt_time(int(rec.time)), int(rec.mistakes),
			"" if int(rec.mistakes) == 1 else "s"], 24, "success"))
	var saved := Store.section("current_game")
	var in_progress: bool = saved.get("mode", "") == "daily" and saved.get("key", "") == _selected
	var btn := UI.button("Continue" if in_progress else ("Play again" if not rec.is_empty() else "Play"),
		"primary" if rec.is_empty() else "secondary", 30, "play")
	btn.pressed.connect(func():
		Sfx.play("tap")
		if in_progress:
			Router.go("game", {"resume": true})
		else:
			_confirm_and_start({"mode": "daily", "key": _selected}))
	col.add_child(btn)
	return UI.card(col, 28, 24)


func _weekly_card() -> Control:
	var wk := DateUtil.iso_week_key(DateUtil.today())
	var rec: Dictionary = Store.section("weekly").get(wk, {})
	var row := UI.hbox(20)
	row.add_child(UI.tex("crown", 56, "gold"))
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.fit(UI.label("Weekly Challenge", 29, "text", true)))
	var days_left := 7 - DateUtil.weekday(DateUtil.today())
	t.add_child(UI.label(("Solved in %s ✓" % Stats.fmt_time(int(rec.time))) if not rec.is_empty()
		else "Expert · %d day%s left" % [days_left, "" if days_left == 1 else "s"], 22, "success" if not rec.is_empty() else "muted"))
	row.add_child(t)
	var b := UI.button("Play" if rec.is_empty() else "Replay", "outline", 26)
	b.custom_minimum_size = Vector2(150, 76)
	b.pressed.connect(func(): Sfx.play("tap"); _confirm_and_start({"mode": "weekly", "key": wk}))
	row.add_child(b)
	return UI.card(row, 28, 22)


func _shift_month(n: int) -> void:
	Sfx.play("tap")
	_month += n
	if _month < 1:
		_month = 12
		_year -= 1
	elif _month > 12:
		_month = 1
		_year += 1
	set_meta("params", {"year": _year, "month": _month})
	_rebuild()


func _confirm_and_start(params: Dictionary) -> void:
	var saved := Store.section("current_game")
	if saved.has("puzzle"):
		Router.confirm("Start a new game?", "Your unfinished puzzle will be lost.", "Start", "Cancel", func(y):
			if y:
				var s := GameSession.from_dict(saved)
				if s and s.started:
					Stats.record_loss(s.difficulty, s.mode, s.mistakes)
				Store.set_section("current_game", {})
				Router.go("game", params))
	else:
		Router.go("game", params)
