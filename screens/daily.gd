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
	_content.add_child(_weekly_card())


func _streak_card() -> Control:
	## Flame + count, this week as seven circles, and the next gift.
	var streak := Stats.current_daily_streak()
	var next := 0
	for k in Stats.DAILY_STREAK_REWARDS.keys():
		if k > streak and (next == 0 or k < next):
			next = k
	var row := UI.hbox(16)
	var fl := UI.art("flame", 124)
	if streak == 0:
		fl.modulate = Color(1, 1, 1, 0.45)
	row.add_child(fl)
	var t := UI.vbox(8)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.fit(UI.label(UI.plural(streak, "day"), 40, "text", true)))
	var week := UI.hbox(6)
	var daily := Store.section("daily")
	var today := DateUtil.today()
	var monday := DateUtil.add_days(today, -DateUtil.weekday(today))
	for k in 7:
		var date := DateUtil.add_days(monday, k)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(34, 34)
		var done := daily.has(date)
		dot.add_theme_stylebox_override("panel", Th.box(Color("ff7a1a") if done else Color(Th.c.text, 0.1), 17, 3 if date == today else 0, Color("ff7a1a")))
		if done:
			var ck := UI.tex("check", 22, "accent_text")
			ck.position = Vector2(6, 6)
			dot.add_child(ck)
		week.add_child(dot)
	t.add_child(week)
	row.add_child(t)
	if next > 0:
		row.add_child(UI.ring(float(streak) / next, 124, Color("ff7fb2"), 10, Color(Th.c.text, 0.1)).with(UI.art("gift", 78)))
	var card := UI.card(row, 20, 16, "surface", 30)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UI.tint(Color("ff9d1c"))
	return card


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
	for day in range(1, DateUtil.days_in_month(_year, _month) + 1):
		var date := "%04d-%02d-%02d" % [_year, _month, day]
		var future := date > today_s
		var rec: Dictionary = daily.get(date, {})
		grid.add_child(_day_cell(day, date, future, rec, date == today_s))
	col.add_child(grid)
	# Monthly medals: longest run of dailies solved on their own day.
	var run := Seasons.month_streak(daily, _year, _month)
	var mrow := UI.hbox(10)
	for m in Seasons.MEDALS:
		var need: int = Seasons.MONTH_THRESHOLDS[m]
		var cell := UI.hbox(8)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var md := preload("res://ui/medal.gd").new()
		md.setup(m if run >= need else "", 46)
		cell.add_child(md)
		var cnt := UI.label("%d/%d" % [mini(run, need), need], 23, "text" if run >= need else "muted", true)
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(cnt)
		mrow.add_child(cell)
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
	var diff := PuzzleBank.daily_difficulty(_selected)
	var color: Color = UI.LEVEL_COLORS[diff]
	var saved := Store.section("current_game")
	var in_progress: bool = saved.get("mode", "") == "daily" and saved.get("key", "") == _selected
	var go := func():
		if in_progress:
			Router.go("game", {"resume": true})
		else:
			_confirm_and_start({"mode": "daily", "key": _selected})
	var h := UI.hero(color.darkened(0.12), color.darkened(0.42), 232, go, UI.art(UI.level_art(diff), 196), 196)
	h[1].add_child(UI.white("%s %d" % [DateUtil.month_name(p.month), p.day], 38))
	if rec.is_empty():
		h[1].add_child(UI.white(Stats.DIFF_NAMES[diff], 25, false))
	else:
		var st := UI.hbox(4)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in 3:
			var s := UI.art("star", 46)
			s.modulate = Color.WHITE if k < int(rec.stars) else Color(0, 0, 0, 0.3)
			st.add_child(s)
		st.add_child(UI.white(" " + Stats.fmt_time(int(rec.time)), 25))
		h[1].add_child(st)
	h[1].add_child(UI.pill("Continue" if in_progress else ("Play again" if not rec.is_empty() else "Play"), Color.WHITE, color.darkened(0.45), 28, "play"))
	return h[0]


func _weekly_card() -> Control:
	var wk := DateUtil.iso_week_key(DateUtil.today())
	var rec: Dictionary = Store.section("weekly").get(wk, {})
	var days_left := 7 - DateUtil.weekday(DateUtil.today())
	var h := UI.hero(Color("4a3192"), Color("2a1a5e"), 212, func(): _confirm_and_start({"mode": "weekly", "key": wk}), UI.art("crown", 186), 186)
	h[1].add_child(UI.white("Weekly", 38))
	h[1].add_child(UI.white(("✓ " + Stats.fmt_time(int(rec.time))) if not rec.is_empty() else UI.plural(days_left, "day") + " left", 25, false))
	h[1].add_child(UI.pill("Play" if rec.is_empty() else "Replay", Color.WHITE, Color("3a2478"), 26, "play"))
	return h[0]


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
