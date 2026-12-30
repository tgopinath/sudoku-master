extends Control
## Main menu: daily hero, continue, new game, kids, event and challenge tiles.

const AvatarPicker := preload("res://ui/avatar_picker.gd")


func _ready() -> void:
	var trophy := UI.icon_button("trophy", "text")
	trophy.pressed.connect(func(): Sfx.play("tap"); Router.go("achievements"))
	var store := UI.icon_button("bag", "text")
	store.pressed.connect(func(): Sfx.play("tap"); Router.go("store"))
	var content := UI.tab_screen(self, "home", "Sudoku Master", [trophy, store, _avatar_button()])

	content.add_child(_daily_card())
	var saved := Store.section("current_game")
	if saved.has("puzzle"):
		content.add_child(_continue_card(saved))
	content.add_child(_new_game_button())
	content.add_child(_kids_card())
	content.add_child(_event_card())

	var grid := UI.grid(2, 20)
	grid.add_child(UI.art_card("bolt", "Quick", Color("ffc21a"), func(): _start({"mode": "quick"})))
	grid.add_child(UI.art_card("stopwatch", "Time Attack", Color("ff7a59"), func(): pick_difficulty("time_attack")))
	grid.add_child(UI.art_card("shield", "Mistake-free", Color("2fc77f"), func(): pick_difficulty("mistake_free")))
	var wk := DateUtil.iso_week_key(DateUtil.today())
	grid.add_child(UI.art_card("crown", "Weekly", Color("ffb020"), func(): _start({"mode": "weekly", "key": wk}),
		"✓" if Store.section("weekly").has(wk) else ""))
	grid.add_child(UI.art_card("cage", "Killer Sudoku", Color("8457f5"), func(): pick_difficulty("killer")))
	grid.add_child(UI.art_card("library", "Library", Color("2f7bff"), _library_sheet, _thousands(PuzzleLibrary.total())))
	grid.add_child(UI.art_card("gift", "Friend's puzzle", Color("ff7fb2"), _friend_puzzle))
	if not Monetization.ads_removed():
		grid.add_child(UI.art_card("bulb", "Free hint", Color("ffd23f"), _free_hint, str(Monetization.hints())))
	content.add_child(grid)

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
	var left := Seasons.days_between(today, ev.end)
	var h := UI.hero(ev.color.lightened(0.08), ev.color.darkened(0.25), 236, func(): Router.go("event", {"key": ev.key}), event_picture(ev, 190), 190)
	h[1].add_child(UI.pill("Last day" if left == 0 else UI.plural(left, "day") + " left", Color(1, 1, 1, 0.22), Color.WHITE, 20, "timer"))
	h[1].add_child(UI.fit(UI.white(ev.name, 32), true))
	h[1].add_child(_dots(solved, Seasons.PUZZLES_PER_EVENT))
	return h[0]


static func event_picture(ev: Dictionary, px: int) -> Control:
	if ev.get("id", "") == "winter":
		return UI.art("gift", px)
	var a := preload("res://ui/event_art.gd").new()
	a.setup(ev, px)
	return a


func _dots(n: int, total: int) -> Control:
	## Progress as a row of dots; every fourth one is a medal.
	var c := Control.new()
	c.custom_minimum_size = Vector2(10, 26)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var step := minf(30.0, c.size.x / total)
		for k in total:
			var big := (k + 1) % 4 == 0
			c.draw_circle(Vector2(step * (k + 0.5), 13), 11.0 if big else 7.0, Color(1, 1, 1, 1.0 if k < n else 0.32), true, -1.0, true))
	return c


func _new_game_button() -> Button:
	var b := UI.button("New Game", "primary", 38)
	b.custom_minimum_size.y = 124
	var a := UI.art("level4", 104)
	a.position = Vector2(26, 10)
	b.add_child(a)
	b.pressed.connect(func(): Sfx.play("tap"); pick_difficulty("classic"))
	return b


func _library_sheet() -> void:
	## Pick a difficulty and a puzzle number (or the next one not solved yet).
	var col := UI.vbox(16)
	var state := {"diff": "medium"}
	var info := UI.label("", 25, "muted", false, HORIZONTAL_ALIGNMENT_CENTER)
	var field := LineEdit.new()
	field.custom_minimum_size.y = 88
	field.add_theme_font_size_override("font_size", 28)
	UI.style_field(field)
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var refresh := func():
		var d: String = state.diff
		var done: Array = Store.section("library").get(d, [])
		info.text = "%s · %s / %s solved" % [Stats.DIFF_NAMES[d], _thousands(done.size()), _thousands(PuzzleLibrary.count(d))]
		field.placeholder_text = "Puzzle number (1–%d)" % PuzzleLibrary.count(d)
	var seg_holder := UI.vbox(0)
	var build_seg := func(self_ref: Callable):
		for ch in seg_holder.get_children():
			ch.queue_free()
		var row := UI.hbox(8)
		for d in Stats.DIFFICULTIES:
			var on: bool = d == state.diff
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(10, 128)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UI._style_button(b, UI.tint(UI.LEVEL_COLORS[d], 0.34 if on else 0.1), Th.c.text, 22)
			var a := UI.art(UI.level_art(d), 10)
			a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6 if on else 14)
			b.tooltip_text = Stats.DIFF_NAMES[d]
			b.add_child(a)
			b.pressed.connect(func():
				Sfx.play("tap")
				state.diff = d
				refresh.call()
				self_ref.call(self_ref))
			row.add_child(b)
		seg_holder.add_child(row)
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


func _kids_card() -> Control:
	## Kids Mode: big, colourful and easy to spot for a child. White on this violet is 7:1 or better.
	var h := UI.hero(Color("5b35d8"), Color("3f1fb5"), 292, func(): Router.reset_to("kids"), UI.art("world2", 270), 270)
	h[1].add_child(UI.white("Kids Mode", 44))
	var stars := UI.hbox(8)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.add_child(UI.art("star", 44))
	stars.add_child(UI.white("%d / %d" % [KidsLevels.total_stars(), KidsLevels.LEVELS.size() * 3], 26))
	h[1].add_child(stars)
	h[1].add_child(UI.spacer(2))
	h[1].add_child(UI.pill("Level %d" % (KidsLevels.current_level() + 1), Color.WHITE, Color("4527c9"), 28, "play"))
	return h[0]


func _daily_card() -> Control:
	var today := DateUtil.today()
	var rec: Dictionary = Store.section("daily").get(today, {})
	var p := DateUtil.parts(today)
	var a: Color = Th.c.accent
	var open := func():
		if rec.is_empty():
			_start({"mode": "daily", "key": today})
		else:
			Router.reset_to("daily")
	var h := UI.hero(a.lightened(0.06), a.darkened(0.32), 330, open, UI.art("hero", 330), 330)
	var top := UI.hbox(10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(UI.pill("Daily", Color(1, 1, 1, 0.2), Color.WHITE, 22, "calendar"))
	var streak := Stats.current_daily_streak()
	if streak > 0:
		top.add_child(UI.art("flame", 46))
		top.add_child(UI.white(str(streak), 30))
	h[1].add_child(top)
	h[1].add_child(UI.white("%s %d" % [DateUtil.month_name(p.month).substr(0, 3), p.day], 58))
	if rec.is_empty():
		var lv := UI.hbox(12)
		lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var d := PuzzleBank.daily_difficulty(today)
		lv.add_child(_level_bars(Stats.DIFFICULTIES.find(d)))
		lv.add_child(UI.white(Stats.DIFF_NAMES[d], 25, false))
		h[1].add_child(lv)
		h[1].add_child(UI.spacer(4))
		h[1].add_child(UI.pill("Play", Color.WHITE, a.darkened(0.15), 30, "play"))
	else:
		var st := UI.hbox(4)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in 3:
			var s := UI.art("star", 62)
			s.modulate = Color.WHITE if k < int(rec.get("stars", 1)) else Color(0.2, 0.25, 0.5, 0.45)
			st.add_child(s)
		h[1].add_child(st)
		h[1].add_child(UI.white("Solved ✓", 26))
	return h[0]


func _level_bars(n: int) -> Control:
	## Difficulty as rising bars, like signal strength.
	var c := Control.new()
	c.custom_minimum_size = Vector2(66, 32)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for k in 6:
			var bh := 10.0 + k * 4.4
			c.draw_style_box(Th.box(Color(1, 1, 1, 1.0 if k <= n else 0.3), 3), Rect2(k * 11.0, 32.0 - bh, 7.0, bh)))
	return c


func _continue_card(saved: Dictionary) -> Control:
	## Shows the actual unfinished board.
	var s := GameSession.from_dict(saved)
	if s == null:
		return Control.new()
	var color: Color = UI.LEVEL_COLORS.get(s.difficulty, Th.c.accent)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 224
	UI._style_button(b, UI.tint(color), Th.c.text, 30)
	var row := UI.hbox(26)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22
	row.offset_right = -26
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(preload("res://ui/mini_board.gd").new().setup(s.puzzle, s.values, 184, color))
	var col := UI.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(UI.fit(UI.label("Continue", 34, "text", true)))
	col.add_child(UI.fit(UI.label(Stats.DIFF_NAMES.get(s.difficulty, ""), 25, "muted")))
	col.add_child(UI.fit(UI.label(Stats.fmt_clock(int(s.elapsed)), 25, "muted")))
	row.add_child(col)
	row.add_child(UI.ring(s.progress(), 118, color, 13).with(UI.label("%d%%" % int(s.progress() * 100), 26, "text", true)))
	UI.grow(b, row, 30)
	b.add_child(row)
	UI.press_fx(b)
	b.pressed.connect(func(): Sfx.play("tap"); Router.go("game", {"resume": true}))
	return b


func pick_difficulty(mode: String) -> void:
	var col := UI.vbox(10)
	if mode != "classic":
		col.add_child(UI.wrap_label({"time_attack": "Beat the clock. Each right digit adds 5 seconds.",
			"mistake_free": "One mistake ends the game.",
			"killer": "Digits in a dashed cage add up to its small number, with no repeats."}.get(mode, ""), 24, "muted", HORIZONTAL_ALIGNMENT_CENTER))
	var sheet_ref := [null]
	var levels: Array = Killer.DIFFICULTIES if mode == "killer" else Stats.DIFFICULTIES
	var grid := UI.grid(3 if mode == "killer" else 2, 16)
	for d in levels:
		var best: int = Stats.of(d).best_time if mode != "killer" else 0
		var look: String = d if mode != "killer" else {"easy": "easy", "medium": "hard", "hard": "master"}[d]
		grid.add_child(UI.art_card(UI.level_art(look), Stats.DIFF_NAMES[d], UI.LEVEL_COLORS[look], func():
			if sheet_ref[0]:
				sheet_ref[0].close()
			_start({"mode": mode, "difficulty": d}), Stats.fmt_time(best) if best > 0 else "", 200, 132))
	col.add_child(grid)
	sheet_ref[0] = Router.sheet(Stats.MODE_NAMES[mode] if mode != "classic" else "Choose difficulty", col)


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
	UI.style_field(field)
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
