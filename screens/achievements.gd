extends Control
## Achievement list with progress.


func _ready() -> void:
	var col := UI.screen_root(self)
	col.add_child(UI.app_bar("Achievements", func(): Router.back()))
	var content := UI.vbox(16)
	col.add_child(UI.scroll(UI.margin(content, 32, 8, 32, 40)))

	var n := Achievements.unlocked_count()
	var total := Achievements.LIST.size()
	var head := UI.vbox(12)
	var row := UI.hbox()
	var l := UI.label("%d of %d unlocked" % [n, total], 30, "text", true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(UI.label("%d%%" % int(100.0 * n / total), 30, "accent", true))
	head.add_child(row)
	head.add_child(UI.progress_bar(float(n) / total, "accent", 14))
	head.add_child(UI.wrap_label("Each achievement rewards free hints.", 22, "muted"))
	content.add_child(UI.card(head, 28, 24))

	content.add_child(UI.section_title("Medals"))
	content.add_child(_medal_case())
	content.add_child(UI.section_title("Achievements"))

	# Unlocked first, then locked, keeping definition order.
	var ordered: Array = []
	for a in Achievements.LIST:
		if Achievements.is_unlocked(a.id):
			ordered.append(a)
	for a in Achievements.LIST:
		if not Achievements.is_unlocked(a.id):
			ordered.append(a)
	for a in ordered:
		content.add_child(_row(a))


func _row(a: Dictionary) -> Control:
	var got := Achievements.is_unlocked(a.id)
	var row := UI.hbox(22)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", Th.pad(Th.box(Color(Th.c.gold, 0.18) if got else Th.c.surface2, 40), 18, 18))
	badge.add_child(UI.tex("trophy" if got else "lock", 44, "gold" if got else "faint"))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(UI.fit(UI.label(a.title, 28, "text" if got else "muted", true)))
	t.add_child(UI.wrap_label(a.desc, 22, "muted"))
	if got:
		t.add_child(UI.label("Unlocked " + String(Store.section("achievements").get(a.id, "")), 20, "success"))
	row.add_child(t)
	var r := UI.vbox(0)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(UI.tex("bulb", 32, "accent" if not got else "faint"))
	r.add_child(UI.label("+%d" % a.reward, 22, "accent" if not got else "faint", true, HORIZONTAL_ALIGNMENT_CENTER))
	row.add_child(r)
	return UI.card(row, 24, 20)


func _medal_case() -> Control:
	## Trophy case: seasonal event medals and monthly Daily-streak medals,
	## newest first, plus this month's progress.
	Seasons.refresh_medals(Store.section("medals"), Store.section("events"), Store.section("daily"))
	var medals := Store.section("medals")
	var box := UI.vbox(14)
	var today := DateUtil.today()
	var p := DateUtil.parts(today)
	var streak := Seasons.month_streak(Store.section("daily"), p.year, p.month)
	var nxt := Seasons.next_threshold(streak, Seasons.MONTH_THRESHOLDS)
	var month_line := "%s: best Daily run %s. " % [DateUtil.month_name(p.month), UI.plural(streak, "day")]
	month_line += "Gold won!" if nxt == 0 else "%s in a row for %s." % [UI.plural(nxt, "day"),
		Seasons.MEDAL_NAMES[Seasons.medal_for(nxt, Seasons.MONTH_THRESHOLDS)].to_lower()]
	var ev := Seasons.active(today)
	var keys: Array = medals.keys()
	keys.sort()
	keys.reverse()
	if keys.is_empty():
		box.add_child(UI.wrap_label("No medals yet. Finish seasonal event puzzles, or solve the Daily Sudoku 7, 14 or 21 days in a row in one month.", 23, "muted"))
	else:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 16)
		for k in keys:
			var cell := UI.vbox(4)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var md := preload("res://ui/medal.gd").new()
			md.setup(String(medals[k]), 64)
			md.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.add_child(md)
			var t := UI.label(Seasons.medal_title(String(k)), 20, "text", true, HORIZONTAL_ALIGNMENT_CENTER)
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.custom_minimum_size.x = 10
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_child(t)
			cell.add_child(UI.label(Seasons.MEDAL_NAMES.get(String(medals[k]), "") + (" · event" if String(k).begins_with("event:") else " · Daily streak"),
				18, "muted", false, HORIZONTAL_ALIGNMENT_CENTER))
			grid.add_child(cell)
		box.add_child(grid)
	box.add_child(UI.wrap_label(month_line, 22, "muted"))
	if not ev.is_empty():
		box.add_child(UI.nav_row("star", ev.name, func(): Router.go("event", {"key": ev.key}),
			"%d / %d" % [Seasons.event_progress(Store.section("events"), ev.key), Seasons.PUZZLES_PER_EVENT]))
	return UI.card(box, 24, 22)
