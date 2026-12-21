extends Control
## Main menu: daily card, continue, new game, challenge modes.

const DIFF_DESC := {
	"beginner": "Lots of clues. Learn the basics.",
	"easy": "Relaxed. Singles are all you need.",
	"medium": "Needs locked candidates.",
	"hard": "Needs pairs and triples.",
	"expert": "Needs X-Wings and XY-Wings.",
	"master": "Advanced chains. For the brave.",
}
const KILLER_DESC := {
	"easy": "Small cages and some digits to start.",
	"medium": "Cages up to 4 cells, a few digits.",
	"hard": "Cages up to 5 cells, no digits given.",
}
const AvatarPicker := preload("res://ui/avatar_picker.gd")


func _ready() -> void:
	var trophy := UI.icon_button("trophy", "text")
	trophy.pressed.connect(func(): Sfx.play("tap"); Router.go("achievements"))
	var store := UI.icon_button("bag", "text")
	store.pressed.connect(func(): Sfx.play("tap"); Router.go("store"))
	var content := UI.tab_screen(self, "home", "Sudoku Master", [trophy, store, _avatar_button()])

	content.add_child(_daily_card())
	content.add_child(_event_card())
	content.add_child(_kids_card())
	var saved := Store.section("current_game")
	if saved.has("puzzle"):
		content.add_child(_continue_card(saved))

	var new_game := UI.button("New Game", "primary", 34, "grid")
	new_game.custom_minimum_size.y = 112
	new_game.pressed.connect(func(): Sfx.play("tap"); pick_difficulty("classic"))
	content.add_child(new_game)

	content.add_child(UI.spacer(4))
	content.add_child(UI.section_title("Challenges"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	grid.add_child(_mode_card("bolt", "Quick Challenge", "20 cells to go", func(): _start({"mode": "quick"})))
	grid.add_child(_mode_card("timer", "Time Attack", "Beat the clock", func(): pick_difficulty("time_attack")))
	grid.add_child(_mode_card("shield", "Mistake-free", "One life only", func(): pick_difficulty("mistake_free")))
	var wk := DateUtil.iso_week_key(DateUtil.today())
	var wk_done := Store.section("weekly").has(wk)
	grid.add_child(_mode_card("crown", "Weekly", "Completed ✓" if wk_done else "Expert puzzle",
		func(): _start({"mode": "weekly", "key": wk})))
	grid.add_child(_mode_card("cage", "Killer Sudoku", "Cages with sums", func(): pick_difficulty("killer")))
	grid.add_child(_mode_card("grid", "Puzzle library", "%s puzzles" % _thousands(PuzzleLibrary.total()), _library_sheet))
	content.add_child(grid)
	content.add_child(UI.nav_row("gift", "Friend's puzzle", _friend_puzzle, "Paste a code"))
	if not Monetization.ads_removed():
		content.add_child(UI.nav_row("video", "Free hint", _free_hint, UI.plural(Monetization.hints(), "hint")))

	if not Store.section("meta").get("onboarded", false):
		_show_onboarding.call_deferred()


func _avatar_button() -> Button:
	## The player's avatar in the top bar; tap to choose another.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.custom_minimum_size = Vector2(88, 88)
	b.tooltip_text = "Avatar"
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var av := AvatarPicker.make(AvatarPicker.current(), 72, true)
	av.position = Vector2(8, 8)
	b.add_child(av)
	UI.press_fx(b)
	b.pressed.connect(func(): Sfx.play("tap"); AvatarPicker.open(Router.rebuild_current))
	return b


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _event_card() -> Control:
	## The running seasonal event (or when the next one starts).
	var today := DateUtil.today()
	var ev := Seasons.active(today)
	if ev.is_empty():
		var nx := Seasons.upcoming(today)
		if nx.is_empty():
			return Control.new()
		var days := Seasons.days_between(today, nx.start)
		return UI.nav_row("star", "Next event: " + String(nx.name), func():
			Router.toast("%s starts in %s." % [nx.name, UI.plural(days, "day")]), "in " + UI.plural(days, "day"))
	var solved := Seasons.event_progress(Store.section("events"), ev.key)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 200
	UI._style_button(b, ev.color, Color.WHITE, 30)
	var row := UI.hbox(20)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 26
	row.offset_right = -26
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := preload("res://ui/event_art.gd").new()
	art.setup(ev, 140)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	var col := UI.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip := UI.label("SEASONAL EVENT", 19, "text", true)
	chip.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	col.add_child(chip)
	var t := UI.fit(UI.label(ev.name, 32, "text", true))
	t.add_theme_color_override("font_color", Color.WHITE)
	col.add_child(t)
	var left := Seasons.days_between(today, ev.end)
	var medal := Seasons.medal_for(solved, Seasons.EVENT_THRESHOLDS)
	var sub := "%d / %d solved · %s" % [solved, Seasons.PUZZLES_PER_EVENT, "last day" if left == 0 else UI.plural(left, "day") + " left"]
	var sl := UI.fit(UI.label(sub, 22, "text"))
	sl.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	col.add_child(sl)
	var pb := UI.progress_bar(float(solved) / Seasons.PUZZLES_PER_EVENT, "accent", 10)
	pb.add_theme_stylebox_override("background", Th.box(Color(1, 1, 1, 0.3), 5))
	pb.add_theme_stylebox_override("fill", Th.box(Color.WHITE, 5))
	col.add_child(pb)
	row.add_child(col)
	var md := preload("res://ui/medal.gd").new()
	md.setup(medal, 56)
	md.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(md)
	b.add_child(row)
	UI.press_fx(b)
	b.pressed.connect(func(): Sfx.play("tap"); Router.go("event", {"key": ev.key}))
	return b


func _library_sheet() -> void:
	## Pick a difficulty and a puzzle number (or the next one not solved yet).
	var col := UI.vbox(16)
	col.add_child(UI.wrap_label("Every number is a fixed puzzle with exactly one solution, the same on every device.", 23, "muted"))
	var state := {"diff": "medium"}
	var info := UI.label("", 23, "muted")
	var field := LineEdit.new()
	field.custom_minimum_size.y = 88
	field.add_theme_font_size_override("font_size", 28)
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var refresh := func():
		var d: String = state.diff
		var done: Array = Store.section("library").get(d, [])
		info.text = "%s: %s solved of %s" % [Stats.DIFF_NAMES[d], _thousands(done.size()), _thousands(PuzzleLibrary.count(d))]
		field.placeholder_text = "Puzzle number (1–%d)" % PuzzleLibrary.count(d)
	var seg_holder := UI.vbox(0)
	var build_seg := func(self_ref: Callable):
		for ch in seg_holder.get_children():
			ch.queue_free()
		seg_holder.add_child(UI.segmented(["beginner", "easy", "medium", "hard", "expert", "master"],
			["Beg", "Easy", "Med", "Hard", "Exp", "Mas"], state.diff, func(v):
				state.diff = v
				refresh.call()
				self_ref.call(self_ref)))
	build_seg.call(build_seg)
	col.add_child(seg_holder)
	col.add_child(info)
	col.add_child(field)
	var row := UI.hbox(16)
	var next := UI.button("Next unsolved", "secondary", 26)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(next)
	var play := UI.button("Play", "primary", 28, "play")
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(play)
	col.add_child(row)
	refresh.call()
	var sheet := Router.sheet("Puzzle library", col)
	var launch := func(n: int):
		if n < 1 or n > PuzzleLibrary.count(state.diff):
			Router.toast("Pick a number from 1 to %d." % PuzzleLibrary.count(state.diff))
			return
		if sheet and sheet.has_method("close"):
			sheet.close()
		_start({"mode": "classic", "difficulty": state.diff, "number": n})
	next.pressed.connect(func(): launch.call(PuzzleLibrary.next_unsolved(state.diff, Store.section("library").get(state.diff, []))))
	play.pressed.connect(func():
		if field.text.strip_edges().is_valid_int():
			launch.call(int(field.text.strip_edges()))
		else:
			Router.toast("Type a puzzle number, or tap Next unsolved."))


func _show_onboarding() -> void:
	var ob := preload("res://ui/onboarding.gd").new()
	Router.show_overlay(ob)


const KIDS_BG := Color("4527c9")      # deep violet: white text is 8.9:1 (WCAG AAA)
const KIDS_INK := Color("1d2433")
const KIDS_TILES := ["ffd6d6", "fff1a8", "c4eef2", "d3f2c4"]


func _kids_card() -> Control:
	## Kids Mode hero card: big, colourful and easy to spot for a child.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 380
	UI._style_button(b, KIDS_BG, Color.WHITE, 32)
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st)
		sb.shadow_color = Color(KIDS_BG, 0.35)
		sb.shadow_size = 18
		sb.shadow_offset = Vector2(0, 8)

	# Confetti dots behind the content.
	var confetti := Control.new()
	confetti.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confetti.draw.connect(func():
		var sz := confetti.size
		var dots := [[0.06, 0.12, 7, "ffd6d6"], [0.44, 0.08, 9, "fff1a8"], [0.58, 0.88, 8, "c4eef2"],
			[0.92, 0.10, 10, "d3f2c4"], [0.36, 0.92, 6, "ffe2b8"], [0.97, 0.62, 7, "e2d3ff"], [0.03, 0.80, 9, "fff1a8"]]
		for d in dots:
			confetti.draw_circle(Vector2(sz.x * d[0], sz.y * d[1]), d[2], Color(d[3], 0.9)))
	b.add_child(confetti)

	var row := UI.hbox(16)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 34
	row.offset_right = -26
	row.offset_top = 28
	row.offset_bottom = -28
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)

	var col := UI.vbox(10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Th.pad(Th.box(Color.WHITE, 16), 14, 4))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(_kids_label("FOR KIDS", 20, KIDS_BG, true))
	col.add_child(chip)
	col.add_child(_kids_label("Kids Mode", 46, Color.WHITE, true))
	var sub := _kids_label("Learn Sudoku one tiny step at a time", 24, Color.WHITE, false)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size.x = 10
	col.add_child(sub)
	var stars := UI.hbox(8)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_icon := UI.tex("star", 32, "text")
	st_icon.modulate = Color("ffd54a")
	stars.add_child(st_icon)
	stars.add_child(_kids_label("%d of %d stars" % [KidsLevels.total_stars(), KidsLevels.LEVELS.size() * 3], 24, Color.WHITE, true))
	col.add_child(stars)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", Th.pad(Th.box(Color.WHITE, 30), 26, 10))
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var started := KidsLevels.total_stars() > 0
	pill.add_child(_kids_label(("Play level %d" % (KidsLevels.current_level() + 1)) if started else "Start playing", 26, KIDS_BG, true))
	col.add_child(UI.spacer(4))
	col.add_child(pill)
	row.add_child(col)

	# Tilted number tiles.
	var tiles := Control.new()
	tiles.custom_minimum_size = Vector2(190, 190)
	tiles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spots := [[Vector2(10, 8), -0.16], [Vector2(98, 0), 0.12], [Vector2(2, 98), 0.1], [Vector2(96, 92), -0.1]]
	for k in 4:
		var t := PanelContainer.new()
		t.add_theme_stylebox_override("panel", Th.box(Color(KIDS_TILES[k]), 18))
		t.size = Vector2(84, 84)
		t.custom_minimum_size = Vector2(84, 84)
		t.position = spots[k][0]
		t.pivot_offset = Vector2(42, 42)
		t.rotation = spots[k][1]
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var n := _kids_label(str(k + 1), 50, KIDS_INK, true)
		n.add_theme_font_override("font", Th.font_digits)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_child(n)
		tiles.add_child(t)
		var bob := t.create_tween().set_loops()
		bob.tween_interval(0.25 * k)
		bob.tween_property(t, "position:y", spots[k][0].y - 6, 0.7).set_trans(Tween.TRANS_SINE)
		bob.tween_property(t, "position:y", spots[k][0].y, 0.7).set_trans(Tween.TRANS_SINE)
	row.add_child(tiles)

	UI.press_fx(b)
	b.pressed.connect(func(): Sfx.play("tap"); Router.reset_to("kids"))
	return b


func _kids_label(text: String, size: int, color: Color, bold: bool) -> Label:
	var l := UI.label(text, size, "text", bold)
	l.add_theme_color_override("font_color", color)
	return l


func _daily_card() -> Control:
	var today := DateUtil.today()
	var done := Store.section("daily").has(today)
	var p := DateUtil.parts(today)
	var col := UI.vbox(10)
	var top := UI.hbox(12)
	top.add_child(UI.tex("calendar", 40, "accent_text"))
	var t := UI.label("Daily Challenge", 30, "accent_text", true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var streak := Stats.current_daily_streak()
	if streak > 0:
		top.add_child(UI.tex("flame", 34, "gold"))
		top.add_child(UI.label(str(streak), 30, "accent_text", true))
	col.add_child(top)
	col.add_child(UI.fit(UI.label("%s %d · %s" % [DateUtil.month_name(p.month), p.day,
		Stats.DIFF_NAMES[PuzzleBank.daily_difficulty(today)]], 40, "accent_text", true), true))
	var row := UI.hbox(16)
	var sub := UI.fit(UI.label("Solved today ✓ Come back tomorrow" if done else "A new puzzle every day", 24, "accent_text"), true)
	sub.modulate.a = 0.85
	row.add_child(sub)
	var play := Button.new()
	play.text = "Calendar" if done else "Play"
	play.focus_mode = Control.FOCUS_NONE
	play.custom_minimum_size = Vector2(170, 76)
	play.add_theme_font_override("font", Th.font_bold)
	play.add_theme_font_size_override("font_size", Settings.fs(28))
	UI._style_button(play, Color.WHITE, Th.c.accent, 38)
	UI.press_fx(play)
	play.pressed.connect(func():
		Sfx.play("tap")
		if done:
			Router.reset_to("daily")
		else:
			_start({"mode": "daily", "key": today}))
	row.add_child(play)
	col.add_child(row)
	var card := UI.card(col, 32, 28, "accent", 30)
	var sb: StyleBoxFlat = card.get_theme_stylebox("panel")
	sb.bg_color = Th.c.accent
	sb.shadow_color = Color(Th.c.accent, 0.3)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 6)
	return card


func _continue_card(saved: Dictionary) -> Control:
	var s := GameSession.from_dict(saved)
	if s == null:
		return Control.new()
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 150
	UI._style_button(b, Th.c.surface, Th.c.text, 26)
	var row := UI.hbox(22)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 28
	row.offset_right = -24
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_bg := PanelContainer.new()
	icon_bg.add_theme_stylebox_override("panel", Th.pad(Th.box(Th.c.bg, 22), 16, 16))
	icon_bg.add_child(UI.tex("play", 40, "accent"))
	icon_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon_bg)
	var col := UI.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UI.label("Continue", 30, "text", true))
	col.add_child(UI.fit(UI.label("%s · %s · %s" % [Stats.MODE_NAMES.get(s.mode, ""), Stats.DIFF_NAMES.get(s.difficulty, ""),
		Stats.fmt_clock(int(s.elapsed))], 23, "muted")))
	col.add_child(UI.progress_bar(s.progress(), "accent", 10))
	row.add_child(col)
	row.add_child(UI.tex("chevron", 34, "faint"))
	b.add_child(row)
	UI.press_fx(b)
	b.pressed.connect(func(): Sfx.play("tap"); Router.go("game", {"resume": true}))
	return b


func _mode_card(icon_name: String, title: String, sub: String, cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 190
	UI._style_button(b, Th.c.surface, Th.c.text, 26)
	var col := UI.vbox(6)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 26
	col.offset_top = 24
	col.offset_right = -16
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UI.tex(icon_name, 48, "accent")
	ic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(ic)
	col.add_child(UI.spacer(6))
	col.add_child(UI.fit(UI.label(title, 27, "text", true), true))
	col.add_child(UI.fit(UI.label(sub, 22, "muted"), true))
	b.add_child(col)
	UI.press_fx(b)
	b.pressed.connect(func(): Sfx.play("tap"); cb.call())
	return b


func pick_difficulty(mode: String) -> void:
	var col := UI.vbox(10)
	if mode != "classic":
		col.add_child(UI.wrap_label({"time_attack": "Solve before the timer runs out. Each correct digit adds 5 seconds.",
			"mistake_free": "A single mistake ends the game. Auto-check is always on.",
			"killer": "The digits in each dashed cage add up to its small number, with no repeats in a cage. Normal Sudoku rules apply too."}.get(mode, ""), 24, "muted", HORIZONTAL_ALIGNMENT_CENTER))
	var sheet_ref := [null]
	var levels: Array = Killer.DIFFICULTIES if mode == "killer" else Stats.DIFFICULTIES
	for d in levels:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 104
		UI._style_button(b, Th.c.surface, Th.c.text, 22)
		var row := UI.hbox(18)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 26
		row.offset_right = -22
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_level_dots(Stats.DIFFICULTIES.find(d) if mode != "killer" else levels.find(d) * 2 + 1))
		var t := UI.vbox(0)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(UI.fit(UI.label(Stats.DIFF_NAMES[d], 29, "text", true)))
		t.add_child(UI.fit(UI.label(KILLER_DESC[d] if mode == "killer" else DIFF_DESC[d], 21, "muted")))
		row.add_child(t)
		var best: int = Stats.of(d).best_time if mode != "killer" else 0
		if best > 0:
			var bv := UI.vbox(0)
			bv.alignment = BoxContainer.ALIGNMENT_CENTER
			bv.add_child(UI.label("Best", 19, "faint", false, HORIZONTAL_ALIGNMENT_RIGHT))
			bv.add_child(UI.label(Stats.fmt_time(best), 23, "muted", true, HORIZONTAL_ALIGNMENT_RIGHT))
			row.add_child(bv)
		b.add_child(row)
		UI.press_fx(b)
		b.pressed.connect(func():
			Sfx.play("tap")
			if sheet_ref[0]:
				sheet_ref[0].close()
			_start({"mode": mode, "difficulty": d}))
		col.add_child(b)
	sheet_ref[0] = Router.sheet(Stats.MODE_NAMES[mode] if mode != "classic" else "Choose difficulty", col)


func _level_dots(n: int) -> Control:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for k in 6:
		var r := Panel.new()
		r.custom_minimum_size = Vector2(14, 14)
		r.add_theme_stylebox_override("panel", Th.box(Th.c.accent if k <= n else Th.c.surface2, 4))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.add_child(r)
	return g


func _start(params: Dictionary) -> void:
	var go := func(): Router.go("game", params)
	if Store.section("current_game").has("puzzle"):
		Router.confirm("Start a new game?", "Your unfinished puzzle will be lost.", "Start", "Cancel",
			func(yes):
				if yes:
					var s := GameSession.from_dict(Store.section("current_game"))
					if s and s.started:
						Stats.record_loss(s.difficulty, s.mode, s.mistakes)
					Store.set_section("current_game", {})
					go.call())
	else:
		go.call()


## Opt-in rewarded ad from Home: +1 hint.
func _free_hint() -> void:
	Router.confirm("Free hint", "Watch a short ad to get 1 hint. You have %s now." % UI.plural(Monetization.hints(), "hint"),
		"Watch ad", "Not now", func(yes):
			if yes:
				Monetization.request_rewarded_hint(func(ok):
					if ok:
						Sfx.play("reward")
						Router.toast("+1 hint")
						Router.rebuild_current()))


## Paste a puzzle code a friend shared (from the pause menu of their game).
func _friend_puzzle() -> void:
	Sfx.play("tap")
	var col := UI.vbox(18)
	col.add_child(UI.wrap_label("Ask a friend to open their puzzle, pause it and tap Share this puzzle. Paste the message or code here.", 24, "muted"))
	var field := LineEdit.new()
	field.placeholder_text = "SM-E-0040..."
	field.custom_minimum_size.y = 88
	field.add_theme_font_size_override("font_size", 26)
	col.add_child(field)
	var row := UI.hbox(16)
	var paste := UI.button("Paste", "secondary", 28)
	paste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paste.pressed.connect(func(): field.text = DisplayServer.clipboard_get())
	row.add_child(paste)
	var play := UI.button("Play", "primary", 28, "play")
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(play)
	col.add_child(row)
	var sheet := Router.sheet("Friend's puzzle", col)
	play.pressed.connect(func():
		var code := field.text
		if ShareCode.decode(code).is_empty():
			Router.toast("That code doesn't hold a valid puzzle.", 2.6)
			return
		if sheet and sheet.has_method("close"):
			sheet.close()
		_start({"mode": "shared", "code": code}))
