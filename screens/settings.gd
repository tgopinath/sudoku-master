extends Control
## Preferences. Theme/font changes rebuild the screen live.


func _ready() -> void:
	var content := UI.tab_screen(self, "settings", "Settings")

	content.add_child(UI.card(_profile_row(), 24, 20, "surface", 30))
	content.add_child(UI.card(UI.nav_row("globe", "Language", preload("res://ui/language_sheet.gd").open,
		Lang.current_name()), 12, 8))

	var ap := UI.vbox(18)
	ap.add_child(UI.segmented(["light", "dark", "system"], ["Light", "Dark", "Auto"],
		Settings.get_value("appearance"), func(v): Settings.set_value("appearance", v)))
	ap.add_child(_swatches())
	content.add_child(UI.card(ap, 24, 24))

	var gp := UI.vbox(0)
	gp.add_child(_toggle("Auto-check", "check", Color("2fc77f"), "auto_check"))
	gp.add_child(_toggle("Match numbers", "target", Color("f4505e"), "highlight_same"))
	gp.add_child(_toggle("Highlight lines", "grid", Color("2f7bff"), "highlight_area"))
	gp.add_child(_toggle("Tidy notes", "pencil", Color("ff9d1c"), "auto_remove_notes"))
	gp.add_child(_toggle("Timer", "timer", Color("19b8b0"), "show_timer"))
	gp.add_child(_toggle("Warm-up", "flame", Color("ff7a1a"), "warmup"))
	gp.add_child(_toggle("Letters A–I", "ABC", Color("8457f5"), "letters"))
	content.add_child(UI.card(gp, 28, 8))

	var ct := UI.vbox(16)
	ct.add_child(UI.segmented(["row", "grid"], ["1–9 row", "3×3 keypad"], Settings.get_value("keypad"),
		func(v): Settings.set_value("keypad", v); Router.rebuild_current()))
	ct.add_child(_toggle("Left-handed", "back", Color("6a7385"), "left_handed"))
	content.add_child(UI.card(ct, 28, 20))

	var ac := UI.vbox(16)
	var cur: float = Settings.get_value("font_scale")
	var sizes := UI.segmented(Settings.FONT_SCALES, ["A", "A", "A", "A"], cur,
		func(v): Settings.set_value("font_scale", v))
	for k in 4:   # each option shows its own size
		var opt: Button = sizes.get_child(0).get_child(k)
		opt.add_theme_font_size_override("font_size", 22 + k * 8)
		opt.tooltip_text = ["Small", "Medium", "Large", "Extra large"][k]
	ac.add_child(sizes)
	content.add_child(UI.card(ac, 28, 20))

	var sf := UI.vbox(0)
	sf.add_child(_toggle("Sound", "play", Color("ff7fb2"), "sound"))
	sf.add_child(_toggle("Vibration", "bolt", Color("ffb020"), "haptics"))
	content.add_child(UI.card(sf, 28, 8))

	var more := UI.vbox(0)
	more.add_child(UI.nav_row("info" if false else "bulb", "How to play", func():
		Router.show_overlay(preload("res://ui/onboarding.gd").new())))
	more.add_child(UI.nav_row("trophy", "Achievements", func(): Router.go("achievements"),
		"%d/%d" % [Achievements.unlocked_count(), Achievements.LIST.size()]))
	more.add_child(UI.nav_row("bag", "Store", func(): Router.go("store")))
	more.add_child(UI.nav_row("restart", "Reset progress", _confirm_reset))
	content.add_child(UI.card(more, 12, 8))

	var ver := UI.label("Sudoku Master %s" % ProjectSettings.get_setting("application/config/version"), 21, "faint", false, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(ver)


func open_avatar_picker() -> void:
	preload("res://ui/avatar_picker.gd").open(Router.rebuild_current)


func _profile_row() -> Control:
	var picker := preload("res://ui/avatar_picker.gd")
	var id: String = picker.current()
	var row := UI.hbox(22)
	row.add_child(picker.make(id, 132, true))
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(UI.fit(UI.label(Profile.name_of(id), 34, "text", true)))
	row.add_child(t)
	var change := UI.button("Change", "secondary", 24)
	change.custom_minimum_size = Vector2(150, 72)
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	change.pressed.connect(open_avatar_picker)
	row.add_child(change)
	return row


func _toggle(title: String, icon_name: String, color: Color, key: String) -> Control:
	var row := UI.hbox(20)
	row.custom_minimum_size.y = 92
	if icon_name == "ABC":
		var p := UI.icon_chip("grid", color)
		p.get_child(0).free()
		p.add_theme_stylebox_override("panel", Th.box(color, 16))
		var l := UI.white("A", 32)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(l)
		row.add_child(p)
	else:
		row.add_child(UI.icon_chip(icon_name, color))
	var t := UI.fit(UI.label(title, 29, "text"))
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(t)
	var sw := UI.switch(bool(Settings.get_value(key)), func(on): Settings.set_value(key, on))
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sw)
	return row


func _swatches() -> Control:
	var row := UI.hbox(18)
	var effective := "blue"
	for k in Th.ACCENTS.keys():
		if Th.ACCENTS[k].color == Th.accent_color():
			effective = k
	for k in Th.ACCENT_ORDER:
		var a: Dictionary = Th.ACCENTS[k]
		var locked: bool = a.premium and not Monetization.is_premium()
		var cur: bool = effective == k
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(84, 84)
		b.tooltip_text = a.name
		UI._style_button(b, a.color, Color.WHITE, 42, 5 if cur else 0, Th.c.text if cur else Color.TRANSPARENT)
		if cur:
			b.icon = UI.icon("check")
		elif locked:
			b.icon = UI.icon("lock")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 36)
		var key: String = k
		b.pressed.connect(func():
			if locked:
				Router.confirm("%s is a Premium theme" % a.name, "Unlock Coral, Violet and Amber themes, advanced statistics and no ads with Premium.",
					"See Premium", "Not now", func(y): if y: Router.go("store"))
			else:
				Settings.set_value("accent", key))
		UI.press_fx(b)
		row.add_child(b)
	return row


func _confirm_reset() -> void:
	Router.confirm("Reset all progress?", "Statistics, achievements, daily history, saved game and hints will be erased. Purchases and settings are kept. This can't be undone.",
		"Reset", "Cancel", func(y):
			if y:
				var keep_settings := Store.section("settings").duplicate()
				var keep_owned := {}
				for k in Store.section("wallet").keys():
					if String(k).begins_with("own_"):
						keep_owned[k] = Store.section("wallet")[k]
				Store.reset_all()
				Store.set_section("settings", keep_settings)
				Store.set_section("wallet", keep_owned)
				Store.section("meta")["onboarded"] = true
				Store.flush()
				Router.toast("Progress reset")
				Router.rebuild_current())
