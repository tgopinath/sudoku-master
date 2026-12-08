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
