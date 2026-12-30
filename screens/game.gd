extends Control
## Gameplay screen. params:
##   {resume: true}                                  continue saved game
##   {mode: "classic", difficulty: "easy"}           new random game
##   {mode: "daily", key: "2026-12-08"}              daily puzzle
##   {mode: "weekly", key: "2026-W50"}               weekly challenge
##   {mode: "quick"} / {mode: "time_attack", difficulty} / {mode: "mistake_free", difficulty}
##   {mode: "classic", difficulty, number: 1234}     library puzzle "Hard #1234"
##   {mode: "killer", difficulty[, number]}          Killer Sudoku
##   {mode: "event", key: "winter-2026", index: 3}   seasonal event puzzle

var params := {}
var session: GameSession
var board: SudokuBoard
var note_mode := false
var paused := false
var _second_chance_used := false
var _result_recorded := false
var _save_accum := 0.0

var _lbl_diff: Label
var _lbl_mistakes: Label
var _heart: TextureRect
var _last_life_warned := false
var _lbl_time: Label
var _time_caption: Label
var _btn_undo: Button
var _btn_redo: Button
var _btn_erase: Button
var _btn_notes: Button
var _btn_hint: Button
var _notes_badge: PanelContainer
var _hint_badge: PanelContainer
var _keys: Array[Button] = []
var _key_counts: Array[Label] = []
var _banner: PanelContainer
var _banner_title: Label
var _banner_text: Label
var _pause_layer: Control
var _end_layer: Control
var _board_holder: Control
var _cage_row: Control
var _cage_text: Label
var _cage_btn: Button


func setup(p: Dictionary) -> void:
	params = p


func _ready() -> void:
	Sudoku.letters = bool(Settings.get_value("letters"))
	if not _load_session():
		Router.toast("Couldn't load that puzzle.")
		Router.reset_to.call_deferred("home")
		return
	_build()
	if not params.get("resume", false) and bool(Settings.get_value("warmup")):
		Router.show_overlay(preload("res://ui/warmup.gd").new())
	Monetization.set_game_active(not session.finished_flag)
	Monetization.wallet_changed.connect(_refresh_tools)
	_save()


func _exit_tree() -> void:
	if session and not session.finished_flag:
		_save()
		Store.flush()   # write now: the app may be closing
	Monetization.set_game_active(false)


func _load_session() -> bool:
	if params.get("resume", false):
		session = GameSession.from_dict(Store.section("current_game"))
		if session == null:
			return false
	else:
		var mode: String = params.get("mode", "classic")
		var diff: String = params.get("difficulty", "easy")
		var key: String = params.get("key", "")
		var pz: Dictionary
		match mode:
			"daily":
				pz = PuzzleBank.daily(key)
				diff = pz.difficulty
			"weekly":
				pz = PuzzleBank.weekly(key)
				diff = pz.difficulty
			"quick":
				pz = PuzzleBank.quick()
				diff = pz.difficulty
			"shared":
				pz = ShareCode.decode(str(params.get("code", "")))
				if pz.is_empty():
					return false
				diff = pz.difficulty
			"killer":
				if not diff in Killer.DIFFICULTIES:
					diff = "medium"
				var n := int(params.get("number", 0))
				if n > 0:
					pz = Killer.from_bank(diff, n)
				else:
					var rng := RandomNumberGenerator.new()
					rng.randomize()
					pz = Killer.pick(diff, rng)
				if pz.is_empty():
					return false
				if pz.has("number"):
					pz["label"] = "Killer %s #%d" % [Killer.NAMES[diff], pz.number]
			"event":
				var specs := Seasons.puzzle_specs(key)
				var idx := int(params.get("index", 0))
				if idx < 0 or idx >= specs.size():
					return false
				pz = Seasons.make_puzzle(specs[idx])
				if pz.is_empty():
					return false
				diff = specs[idx].difficulty
				pz["label"] = specs[idx].title
				key = "%s:%d" % [key, idx]
			_:
				pz = {}
				if PuzzleLibrary.count(diff) > 0:
					var n := int(params.get("number", 0))
					if n <= 0:
						var rng := RandomNumberGenerator.new()
						rng.randomize()
						n = PuzzleLibrary.random_number(diff, rng, Store.section("library").get(diff, []))
					pz = PuzzleLibrary.get_puzzle(diff, n)
					if not pz.is_empty():
						pz["label"] = "%s #%d" % [Stats.DIFF_NAMES.get(diff, ""), n]
				if pz.is_empty():
					pz = PuzzleBank.random_puzzle(diff)
		session = GameSession.create(pz.puzzle, pz.solution, diff, mode)
		session.key = key
		session.label = String(pz.get("label", ""))
		if pz.has("cages"):
			session.set_cages(pz.cages)
		session.auto_check = bool(Settings.get_value("auto_check")) or mode in ["mistake_free", "time_attack"]
	if session.mode in ["mistake_free", "time_attack"]:
		session.auto_check = true
	else:
		session.auto_check = bool(Settings.get_value("auto_check"))
	session.auto_remove_notes = bool(Settings.get_value("auto_remove_notes"))
	session.board_changed.connect(_on_board_changed)
	session.finished.connect(_on_finished)
	return true


# ============================================================ build

func _build() -> void:
	var col := UI.screen_root(self)
	var pause_btn := UI.icon_button("pause", "text")
	pause_btn.pressed.connect(func(): Sfx.play("tap"); set_paused(true))
	var title: String = Stats.MODE_NAMES.get(session.mode, "Sudoku")
	if session.mode == "daily":
		var p := DateUtil.parts(session.key)
		title = "%s %d" % [DateUtil.month_name(p.month), p.day]
	elif session.mode == "event":
		title = session.label
	elif session.label != "":
		title = session.label
	col.add_child(UI.app_bar(title, func(): Router.back(), [pause_btn]))

	# Hint banner floats over the info row (zero-height holder) so showing it
	# never shifts the board under the player's finger.
	var holder := Control.new()
	holder.custom_minimum_size.y = 0
	holder.z_index = 5
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(holder)
	_banner = PanelContainer.new()
	var bsb := Th.pad(Th.box(Th.c.bg, 22, 2, Th.c.accent), 26, 16)
	bsb.shadow_color = Th.c.shadow
	bsb.shadow_size = 14
	_banner.add_theme_stylebox_override("panel", bsb)
	var bcol := UI.vbox(2)
	_banner_title = UI.label("", 24, "accent", true)
	_banner_text = UI.wrap_label("", 24, "text")
	bcol.add_child(_banner_title)
	bcol.add_child(_banner_text)
	_banner.add_child(bcol)
	_banner.visible = false
	_banner.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			_banner.visible = false)
	holder.add_child(_banner)
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_left = 20
	_banner.offset_right = -20

	# Info row
	var info := UI.hbox(0)
	info.add_child(_info_cell("Difficulty", Stats.DIFF_NAMES.get(session.difficulty, ""), HORIZONTAL_ALIGNMENT_LEFT))
	info.add_child(_lives_cell())
	var tc := _info_cell("Time Left" if session.time_limit > 0 else "Time", "", HORIZONTAL_ALIGNMENT_RIGHT)
	info.add_child(tc)
	_lbl_diff = info.get_child(0).get_child(1)
	_lbl_time = tc.get_child(1)
	_time_caption = tc.get_child(0)
	if not Settings.get_value("show_timer") and session.time_limit <= 0:
		tc.modulate.a = 0.0
	col.add_child(UI.margin(info, 32, 4, 32, 14))

	# Board (square, centred)
	_board_holder = AspectRatioContainer.new()
	_board_holder.ratio = 1.0
	_board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_holder.size_flags_stretch_ratio = 1.0
	board = SudokuBoard.new()
	board.bind(session)
	board.cell_tapped.connect(_on_cell)
	_board_holder.add_child(board)
	var board_wrap := UI.margin(_board_holder, 22, 0, 22, 0)
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(board_wrap)

	if session.is_killer():
		col.add_child(_build_cage_helper())
	else:
		col.add_child(UI.spacer(12))
	_build_controls(col)

	_refresh_all()
	var first := -1
	for i in 81:
		if session.values[i] == 0:
			first = i
			break
	board.select(first, false)
	_refresh_all()


func _art_cell(art_name: String, value: String, caption: String) -> VBoxContainer:
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var a := UI.art(art_name, 76)
	a.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(a)
	v.add_child(UI.label(value, 27, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(caption, 20, "muted", false, HORIZONTAL_ALIGNMENT_CENTER))
	return v


func _info_cell(caption: String, value: String, align: HorizontalAlignment) -> VBoxContainer:
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label(caption, 22, "muted", false, align))
	v.add_child(UI.label(value, 28, "text", true, align))
	return v


func _lives_cell() -> VBoxContainer:
	## "Lives" with a heart. Tap it to top up a life with a rewarded ad.
	var v := UI.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(UI.label("Lives", 22, "muted", false, HORIZONTAL_ALIGNMENT_CENTER))
	var row := UI.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heart = UI.tex("heart", 30, "error")
	_heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_heart)
	_lbl_mistakes = UI.label("", 28, "text", true, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_mistakes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_lbl_mistakes)
	v.add_child(row)
	for c in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_offer_life())
	return v


func _lives_left() -> int:
	return maxi(0, session.max_mistakes - session.mistakes)


static func _lives_text(n: int) -> String:
	return "%d %s" % [n, "life" if n == 1 else "lives"]


func _uses_lives() -> bool:
	return session.auto_check and session.max_mistakes > 0


func _offer_life() -> void:
	## Opt-in: the player taps the hearts to get +1 life for a rewarded ad.
	if paused or session.finished_flag or not _uses_lives():
		return
	if session.mode == "mistake_free":
		Router.toast("Mistake-free has one life and no refills.")
		return
	var left := _lives_left()
	if left >= Monetization.START_LIVES:
		Router.toast("Your lives are full (%d)." % left)
		return
	Sfx.play("tap")
	var free := Monetization.ads_removed()
	var body := ("Get +1 life for free." if free else "Watch a short ad to get +1 life.") \
		+ " You have %s left." % _lives_text(left)
	Router.confirm("Need another life?", body, "Get life" if free else "Watch ad", "Not now",
		func(yes):
			if not yes:
				return
			Monetization.show_rewarded("earn 1 life", func(ok):
				if ok:
					session.max_mistakes += Monetization.AD_LIFE
					_last_life_warned = false
					Sfx.play("reward")
					Router.toast("+1 life")
					_refresh_info()
					_save()
				else:
					Router.toast("Watch the full ad to get the life.")))


func _build_controls(col: VBoxContainer) -> void:
	var left: bool = Settings.get_value("left_handed")
	var grid_keys: bool = Settings.get_value("keypad") == "grid"

	_btn_undo = UI.tool_button("undo", "Undo")
	_btn_redo = UI.tool_button("redo", "Redo")
	_btn_erase = UI.tool_button("erase", "Erase")
	_btn_notes = UI.tool_button("pencil", "Notes")
	_btn_hint = UI.tool_button("bulb", "Hint")
	_btn_undo.pressed.connect(_on_undo)
	_btn_redo.pressed.connect(_on_redo)
	_btn_erase.pressed.connect(_on_erase)
	_btn_notes.pressed.connect(_on_notes)
	_btn_hint.pressed.connect(_on_hint)
	_notes_badge = _attach_badge(_btn_notes, "OFF", Th.c.faint)
	_hint_badge = _attach_badge(_btn_hint, "0", Th.c.accent)
	var tools: Array = [_btn_undo, _btn_redo, _btn_erase, _btn_notes, _btn_hint]
	if left:
		tools.reverse()

	# Keypad buttons
	_keys.clear()
	_key_counts.clear()
	for d in range(1, 10):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("pressed", Th.box(Th.c.surface, 18))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
		var v := UI.vbox(-6)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dl := UI.label(Sudoku.sym(d), 64 if not grid_keys else 56, "user", false, HORIZONTAL_ALIGNMENT_CENTER)
		dl.add_theme_font_override("font", Th.font_digits)
		var cl := UI.label("", 20, "faint", false, HORIZONTAL_ALIGNMENT_CENTER)
		v.add_child(dl)
		v.add_child(cl)
		b.add_child(v)
		b.custom_minimum_size = Vector2(0, (112 if not grid_keys else 100) * float(Settings.get_value("font_scale")))
		b.pressed.connect(_on_digit.bind(d))
		UI.press_fx(b)
		_keys.append(b)
		_key_counts.append(cl)

	var ins := Router.safe_insets()
	if not grid_keys:
		var trow := UI.hbox(0)
		for t in tools:
			trow.add_child(t)
		col.add_child(UI.margin(trow, 16, 0, 16, 6))
		var krow := UI.hbox(0)
		for b in _keys:
			krow.add_child(b)
		col.add_child(UI.margin(krow, 10, 0, 10, 28))
	else:
		var row := UI.hbox(12)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 0)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.size_flags_stretch_ratio = 1.6
		for b in _keys:
			grid.add_child(b)
		var tcol := GridContainer.new()
		tcol.columns = 2
		tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for t in tools:
			t.custom_minimum_size = Vector2(100, 96)
			tcol.add_child(t)
		if left:
			row.add_child(grid)
			row.add_child(tcol)
		else:
			row.add_child(tcol)
			row.add_child(grid)
		col.add_child(UI.margin(row, 20, 0, 20, 24))


func _build_cage_helper() -> Control:
	## Killer cage-sum helper: the digit sets that can still fill the selected
	## cell's cage, and a button that writes them into the cage's notes.
	var row := UI.hbox(12)
	_cage_text = UI.label("", 22, "muted")
	_cage_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cage_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cage_text.custom_minimum_size = Vector2(10, 56)
	_cage_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cage_text.max_lines_visible = 2
	row.add_child(_cage_text)
	_cage_btn = UI.button("Cage notes", "secondary", 22, "pencil")
	_cage_btn.custom_minimum_size = Vector2(0, 60)
	_cage_btn.pressed.connect(func():
		if session.cage_notes(board.selected):
			Sfx.play("note")
			_refresh_all()
		else:
			Router.toast("The notes in this cage are already up to date."))
	row.add_child(_cage_btn)
	_cage_row = UI.margin(row, 28, 8, 28, 6)
	return _cage_row


func _refresh_cage_helper() -> void:
	if _cage_text == null:
		return
	var cage := session.cage_at(board.selected)
	if cage.is_empty():
		_cage_text.text = "Tap a cell to see the digit sets its cage can use."
		_cage_btn.disabled = true
		return
	var opts := Killer.cage_options(session.values, cage)
	var sets: Array = []
	for o in opts:
		var t := ""
		for d in o:
			t += Sudoku.sym(d)
		sets.append(t)
	var head := "Cage %d · %s: " % [cage.sum, UI.plural(cage.cells.size(), "cell")]
	if sets.is_empty():
		_cage_text.text = head + "no set fits — check the digits in this cage."
	elif sets.size() > 8:
		_cage_text.text = head + "  ".join(sets.slice(0, 8)) + "  +%d more" % (sets.size() - 8)
	else:
		_cage_text.text = head + "  ".join(sets)
	_cage_btn.disabled = session.finished_flag


func _attach_badge(b: Button, text: String, color: Color) -> PanelContainer:
	var bd := UI.badge(text, color)
	b.add_child(bd)
	bd.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bd.position = Vector2(14, -4)
	b.resized.connect(func(): bd.position = Vector2(b.size.x / 2.0 + 8, 0))
	return bd


# ============================================================ refresh

func _refresh_all() -> void:
	_refresh_info()
	_refresh_tools()
	_refresh_keys()
	board.queue_redraw()


func _refresh_info() -> void:
	if _uses_lives():
		var left := _lives_left()
		_lbl_mistakes.text = str(left)
		_heart.visible = true
		_heart.texture = UI.icon("heart" if left > 0 else "heart_o")
		_lbl_mistakes.add_theme_color_override("font_color", Th.c.error if left <= 1 else Th.c.text)
	else:
		_heart.visible = false
		_lbl_mistakes.text = str(session.mistakes) if session.auto_check else "Check off"
		_lbl_mistakes.add_theme_color_override("font_color", Th.c.error if session.mistakes > 0 else Th.c.text)
	_update_time_label()


func _update_time_label() -> void:
	if session.time_limit > 0:
		var left := ceili(session.time_left())
		_lbl_time.text = Stats.fmt_time(maxi(left, 0)) if left > 0 else "00:00"
		_lbl_time.add_theme_color_override("font_color", Th.c.error if left <= 30 else Th.c.text)
	else:
		_lbl_time.text = Stats.fmt_clock(int(session.elapsed))


func _refresh_tools() -> void:
	if session == null or _btn_undo == null:
		return
	_btn_undo.disabled = not session.can_undo()
	_btn_redo.disabled = not session.can_redo()
	var sel := board.selected
	_btn_erase.disabled = sel < 0 or session.is_given(sel) or session.hinted.has(sel) \
		or (session.values[sel] == 0 and session.notes[sel] == 0)
	var nl: Label = _notes_badge.get_child(0)
	nl.text = "ON" if note_mode else "OFF"
	_notes_badge.add_theme_stylebox_override("panel", Th.pad(Th.box(Th.c.accent if note_mode else Th.c.faint, 20, 3, Th.c.bg), 10, 1))
	var col: Color = Th.c.accent if note_mode else Th.c.muted
	for k in ["font_color", "font_hover_color", "font_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		_btn_notes.add_theme_color_override(k, col)
	var hl: Label = _hint_badge.get_child(0)
	var h := Monetization.hints()
	if h > 0:
		hl.text = str(h)
		_hint_badge.add_theme_stylebox_override("panel", Th.pad(Th.box(Th.c.accent, 20, 3, Th.c.bg), 10, 1))
	else:
		hl.text = "AD" if not Monetization.ads_removed() else "+"
		_hint_badge.add_theme_stylebox_override("panel", Th.pad(Th.box(Th.c.gold, 20, 3, Th.c.bg), 10, 1))
	_btn_hint.disabled = session.finished_flag
	_refresh_cage_helper()


func _refresh_keys() -> void:
	for d in range(1, 10):
		var left := 9 - session.digit_count(d)
		var b := _keys[d - 1]
		_key_counts[d - 1].text = str(left) if left > 0 else ""
		var done := left <= 0
		b.disabled = done
		b.modulate.a = 0.0 if done else 1.0
		var dl: Label = b.get_child(0).get_child(0)
		dl.add_theme_color_override("font_color", Th.c.muted if note_mode else Th.c.user)


# ============================================================ input

func _on_cell(i: int) -> void:
	if paused or session.finished_flag:
		return
	if i != board.selected:
		Sfx.play("select")
	board.select(i)
	_refresh_tools()


func _on_digit(d: int) -> void:
	if paused or session.finished_flag:
		return
	var i := board.selected
	if i < 0:
		Router.toast("Select a cell first")
		return
	if session.is_given(i):
		board.shake(i)
		Sfx.buzz(30)
		return
	var r := session.input(i, d, note_mode)
	match r.kind:
		"note":
			Sfx.play("note")
		"placed":
			Sfx.play("place")
			Sfx.buzz(12)
			board.pop(i)
			if not r.units.is_empty():
				board.wave(r.units, i)
				Sfx.play("unit")
		"wrong":
			Sfx.play("error")
			Sfx.buzz(60)
			board.shake(i)
			board.pop(i)
			if _uses_lives() and _lives_left() == 1 and session.mode != "mistake_free" and not _last_life_warned:
				_last_life_warned = true
				Router.toast("Last life! Tap Lives if you want one more.", 2.8)
		"ignored":
			return
	_refresh_all()
	if not session.finished_flag and session.board_full_but_wrong():
		Router.toast("The board is full, but something isn't right. Check the red digits.", 3.0)


func _on_erase() -> void:
	if session.erase(board.selected):
		Sfx.play("erase")
		_refresh_all()


func _on_undo() -> void:
	if session.undo():
		Sfx.play("tap")
		_refresh_all()


func _on_redo() -> void:
	if session.redo():
		Sfx.play("tap")
		_refresh_all()


func _on_notes() -> void:
	note_mode = not note_mode
	Sfx.play("tap")
	_refresh_tools()
	_refresh_keys()


func _on_hint() -> void:
	if session.finished_flag or paused:
		return
	if Monetization.hints() <= 0:
		var body := "Watch a short ad to get 1 hint." if not Monetization.ads_removed() else "Get a free hint."
		Router.confirm("Out of hints", body, "Watch ad" if not Monetization.ads_removed() else "Get hint", "Not now",
			func(yes):
				if yes:
					Monetization.request_rewarded_hint(func(ok):
						if ok:
							Sfx.play("reward")
							Router.toast("+1 hint")
						_refresh_tools()))
		return
	var info := session.hint(board.selected)
	if info.is_empty():
		return
	Monetization.use_hint()
	Sfx.play("hint")
	var i: int = info.index
	board.select(i)
	board.glow(i)
	board.pop(i)
	if info.has("units") and not info.units.is_empty():
		board.wave(info.units, i)
	_show_banner(info.technique, info.text)
	_refresh_all()


func _show_banner(title: String, text: String) -> void:
	_banner_title.text = "Hint · " + title
	_banner_text.text = text
	_banner.visible = true
	_banner.modulate.a = 0.0
	if _banner.has_meta("tween"):
		(_banner.get_meta("tween") as Tween).kill()
	var t := create_tween()
	_banner.set_meta("tween", t)
	t.tween_property(_banner, "modulate:a", 1.0, 0.2)
	t.tween_interval(5.0)
	t.tween_property(_banner, "modulate:a", 0.0, 0.3)
	t.tween_callback(func(): _banner.visible = false)


func _unhandled_input(event: InputEvent) -> void:
	# Hardware keyboard support (Chromebooks, emulators, desktop testing).
	if not (event is InputEventKey) or not event.pressed or session == null:
		return
	var k: int = event.keycode
	if Sudoku.letters and k >= KEY_A and k <= KEY_I:
		_on_digit(k - KEY_A + 1)
	elif k >= KEY_1 and k <= KEY_9:
		_on_digit(k - KEY_0)
	elif k >= KEY_KP_1 and k <= KEY_KP_9:
		_on_digit(k - KEY_KP_0)
	elif k in [KEY_BACKSPACE, KEY_DELETE, KEY_0]:
		_on_erase()
	elif k == KEY_N:
		_on_notes()
	elif k == KEY_H:
		_on_hint()
	elif k == KEY_Z and event.ctrl_pressed:
		_on_redo() if event.shift_pressed else _on_undo()
	elif k == KEY_SPACE or k == KEY_P:
		set_paused(not paused)
	elif k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		var i := maxi(board.selected, 0)
		var r := i / 9
		var c := i % 9
		match k:
			KEY_LEFT: c = (c + 8) % 9
			KEY_RIGHT: c = (c + 1) % 9
			KEY_UP: r = (r + 8) % 9
			KEY_DOWN: r = (r + 1) % 9
		_on_cell(r * 9 + c)
	else:
		return
	get_viewport().set_input_as_handled()


# ============================================================ timer / save

func _process(delta: float) -> void:
	if session == null or paused or session.finished_flag or _pause_layer != null or Router.has_overlay():
		return
	var before := int(session.elapsed)
	session.tick(delta)
	if int(session.elapsed) != before:
		_update_time_label()
	_save_accum += delta
	if _save_accum > 5.0:
		_save_accum = 0.0
		_save()


func _notification(what: int) -> void:
	var backgrounded := what == NOTIFICATION_APPLICATION_PAUSED \
		or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile"))
	if backgrounded:
		if session and board and not session.finished_flag and not paused:
			set_paused.call_deferred(true)   # may arrive while the screen is still building
		_save()
		Store.flush()


func _on_board_changed() -> void:
	if session.started and not session.has_meta("counted") and not params.get("resume", false):
		session.set_meta("counted", true)
		Stats.record_start(session.difficulty, session.mode)
	_save()


func _save() -> void:
	if session == null:
		return
	if session.finished_flag:
		Store.set_section("current_game", {})
	elif session.started or params.get("resume", false):
		Store.set_section("current_game", session.to_dict())


func on_back() -> bool:
	if paused:
		set_paused(false)
		return true
	return false


# ============================================================ pause

func set_paused(p: bool) -> void:
	if session.finished_flag or p == paused:
		return
	paused = p
	if p:
		_save()
		_show_pause()
	elif _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
	board.visible = not p


func _show_pause() -> void:
	_pause_layer = Control.new()
	_pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(Th.c.bg, 0.96)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(center)
	var col := UI.vbox(22)
	col.custom_minimum_size.x = 520
	var pc: Color = UI.LEVEL_COLORS.get(session.difficulty, Th.c.accent)
	var pring: Control = UI.ring(session.progress(), 290, pc, 22).with(UI.art(UI.level_art(session.difficulty), 180))
	pring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pring)
	col.add_child(UI.label("Paused", 48, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
	var stats := UI.hbox(0)
	stats.add_child(_art_cell("stopwatch", Stats.fmt_clock(int(session.elapsed)), "Time"))
	stats.add_child(_art_cell("heart", str(session.mistakes), "Mistakes"))
	stats.add_child(_art_cell("target", "%d%%" % int(session.progress() * 100), "Done"))
	col.add_child(UI.card(stats, 20, 22))
	col.add_child(UI.spacer(6))
	var resume := UI.button("Resume", "primary", 32, "play")
	resume.pressed.connect(func(): Sfx.play("tap"); set_paused(false))
	col.add_child(resume)
	var restart := UI.button("Restart puzzle", "secondary", 30, "restart")
	restart.pressed.connect(func():
		Router.confirm("Restart puzzle?", "Your progress on this puzzle will be cleared. The timer and mistakes reset too.", "Restart", "Cancel",
			func(y):
				if y:
					session.restart()
					note_mode = false
					set_paused(false)
					_refresh_all()))
	col.add_child(restart)
	var share := UI.button("Share this puzzle", "secondary", 30, "gift")
	share.pressed.connect(func():
		Sfx.play("tap")
		var code := ShareCode.encode(session.puzzle, session.difficulty)
		DisplayServer.clipboard_set("Try this Sudoku in Sudoku Master. In the app: Home, Friend's puzzle, then paste:\n" + code)
		Router.toast("Puzzle code copied. Send it to a friend.", 2.6))
	if not session.is_killer():   # share codes carry plain clues only
		col.add_child(share)
	var home := UI.button("Save & go home", "ghost", 30, "home")
	home.pressed.connect(func(): Sfx.play("tap"); Router.back())
	col.add_child(home)
	center.add_child(col)
	add_child.call_deferred(_pause_layer)
	_pause_layer.modulate.a = 0
	create_tween().tween_property(_pause_layer, "modulate:a", 1.0, 0.18)


# ============================================================ finish

func _on_finished(won: bool) -> void:
	Monetization.set_game_active(false)
	board.select(-1)
	if won:
		Sfx.play("win")
		Sfx.buzz(80)
		board.win_sweep()
		_record_result(true)
		await get_tree().create_timer(1.3).timeout
		_show_end(true)
	else:
		Sfx.play("lose")
		Sfx.buzz(120)
		await get_tree().create_timer(0.5).timeout
		_show_end(false)
	_refresh_all()


func _record_result(won: bool) -> Dictionary:
	if _result_recorded:
		return {}
	_result_recorded = true
	var sec := maxi(1, int(session.elapsed))
	if not session.has_meta("counted") and not params.get("resume", false):
		session.set_meta("counted", true)
		Stats.record_start(session.difficulty, session.mode)
	var out := {"new_best": false, "achievements": [], "bonus": 0, "medals": []}
	if won:
		var prev_best: int = Stats.of(session.difficulty).best_time
		Stats.record_win(session.difficulty, session.mode, sec, session.mistakes, session.hints_used, not session.is_killer())
		out.new_best = not session.is_killer() and (prev_best == 0 or sec < prev_best)
		if session.mode == "daily":
			var stars := 3 if session.mistakes == 0 and session.hints_used == 0 else (2 if session.mistakes <= 1 else 1)
			Store.section("daily")[session.key] = {"time": sec, "mistakes": session.mistakes, "stars": stars,
				"solved_on": DateUtil.today()}
			out.bonus = Stats.record_daily_completion(session.key)
			if out.bonus > 0:
				Monetization.add_hints(out.bonus)
		elif session.mode == "weekly":
			Store.section("weekly")[session.key] = {"time": sec, "mistakes": session.mistakes}
		elif session.mode == "event":
			var cut := session.key.rfind(":")
			var ek := session.key.substr(0, cut)
			var ev: Dictionary = Store.section("events").get(ek, {})
			ev[session.key.substr(cut + 1)] = {"time": sec, "mistakes": session.mistakes}
			Store.section("events")[ek] = ev
		elif session.mode == "classic" and session.label.contains("#"):
			var lib := Store.section("library")
			var list: Array = lib.get(session.difficulty, [])
			var num := int(session.label.get_slice("#", 1))
			if num > 0 and not num in list:
				list.append(num)
			lib[session.difficulty] = list
		out.medals = Seasons.refresh_medals(Store.section("medals"), Store.section("events"), Store.section("daily"))
		out.achievements = Achievements.evaluate({
			"won": true, "difficulty": session.difficulty, "mode": session.mode, "seconds": sec,
			"mistakes": session.mistakes, "hints": session.hints_used, "used_notes": session.used_notes})
	else:
		Stats.record_loss(session.difficulty, session.mode, session.mistakes)
	Monetization.note_game_finished()
	Store.set_section("current_game", {})
	Store.flush()
	set_meta("result", out)
	return out


func _show_end(won: bool) -> void:
	if _end_layer:
		_end_layer.queue_free()
	_end_layer = Control.new()
	_end_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_layer.add_child(center)
	var col := UI.vbox(18)
	col.custom_minimum_size.x = 580
	var res: Dictionary = get_meta("result", {})

	if won:
		var trophy := UI.art("trophy", 250)
		trophy.pivot_offset = Vector2(125, 125)
		trophy.scale = Vector2(0.4, 0.4)
		trophy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(trophy)
		trophy.create_tween().tween_property(trophy, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		col.add_child(UI.label("Puzzle solved!", 46, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
		var sub := "%s · %s" % [Stats.MODE_NAMES.get(session.mode, ""), Stats.DIFF_NAMES.get(session.difficulty, "")]
		col.add_child(UI.label(sub, 26, "muted", false, HORIZONTAL_ALIGNMENT_CENTER))
		if session.mode == "daily":
			var stars := UI.hbox(8)
			stars.alignment = BoxContainer.ALIGNMENT_CENTER
			var n: int = Store.section("daily").get(session.key, {}).get("stars", 1)
			for k in 3:
				var st := UI.art("star", 86)
				st.modulate.a = 1.0 if k < n else 0.22
				stars.add_child(st)
			col.add_child(stars)
		var grid := UI.hbox(0)
		grid.add_child(_art_cell("stopwatch", Stats.fmt_time(maxi(1, int(session.elapsed))), "Time"))
		grid.add_child(_art_cell("heart", str(session.mistakes), "Mistakes"))
		grid.add_child(_art_cell("bulb", str(session.hints_used), "Hints"))
		var best_t: int = Stats.mode(session.mode).best_time if session.is_killer() else Stats.of(session.difficulty).best_time
		grid.add_child(_art_cell("bolt", Stats.fmt_time(best_t), "Best"))
		col.add_child(UI.card(grid, 16, 20))
		if res.get("new_best", false):
			col.add_child(UI.label("★ New best time!", 28, "gold", true, HORIZONTAL_ALIGNMENT_CENTER))
		if int(res.get("bonus", 0)) > 0:
			col.add_child(UI.label("Daily streak %d! +%s" % [Stats.current_daily_streak(), UI.plural(res.bonus, "hint")], 26, "success", true, HORIZONTAL_ALIGNMENT_CENTER))
		var ach: Array = res.get("achievements", [])
		for id in ach.slice(0, 2):
			var a := Achievements.def(id)
			var row := UI.hbox(14)
			row.add_child(UI.art(preload("res://screens/achievements.gd").LOOK.get(id, ["star"])[0], 72))
			var t := UI.vbox(0)
			t.add_child(UI.label(a.title, 26, "text", true))
			t.add_child(UI.label("+" + UI.plural(a.reward, "hint"), 22, "muted"))
			row.add_child(t)
			col.add_child(UI.card(row, 20, 14, "surface2", 18))
		for m in res.get("medals", []):
			var mrow := UI.hbox(14)
			var md := preload("res://ui/medal.gd").new()
			md.setup(m[1], 52)
			mrow.add_child(md)
			var mt := UI.vbox(0)
			mt.add_child(UI.label("%s medal!" % Seasons.MEDAL_NAMES[m[1]], 26, "text", true))
			mt.add_child(UI.fit(UI.label(Seasons.medal_title(m[0]) + " · in your trophy case", 22, "muted")))
			mrow.add_child(mt)
			col.add_child(UI.card(mrow, 20, 14, "surface2", 18))
		if session.mode == "event":
			var ek := session.key.substr(0, session.key.rfind(":"))
			var n := Seasons.event_progress(Store.section("events"), ek)
			col.add_child(UI.label("Event progress %d / %d" % [n, Seasons.PUZZLES_PER_EVENT], 24, "accent", true, HORIZONTAL_ALIGNMENT_CENTER))
		if ach.size() > 2:
			col.add_child(UI.label("+ %s" % UI.plural(ach.size() - 2, "more achievement"), 23, "accent", true, HORIZONTAL_ALIGNMENT_CENTER))
		if not Monetization.ads_removed():
			# Optional bonus: only if the player wants it.
			var bonus := UI.button("Bonus · watch ad · +%d hints" % Monetization.AD_WIN_HINTS, "outline", 26, "video")
			var on_bonus := func(ok: bool):
				if ok:
					Sfx.play("reward")
					Router.toast("+%d hints" % Monetization.AD_WIN_HINTS)
					bonus.text = "+%d hints added ✓" % Monetization.AD_WIN_HINTS
					bonus.icon = null
					bonus.disabled = true
			bonus.pressed.connect(func(): Monetization.request_rewarded_hint(on_bonus, Monetization.AD_WIN_HINTS))
			col.add_child(bonus)
		var again := UI.button("Back to event" if session.mode == "event" else "New game", "primary", 32, "play")
		again.pressed.connect(_play_again)
		col.add_child(again)
	else:
		var pic := UI.art("heart" if session.time_limit <= 0 else "stopwatch", 210)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(pic)
		var timeout := session.time_limit > 0 and session.time_left() <= 0
		col.add_child(UI.label("Time's up" if timeout else "Game over", 46, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
		var why := "You ran out of time." if timeout else ("One mistake ends a Mistake-free Challenge." if session.mode == "mistake_free" \
			else "You've used all your lives.")
		col.add_child(UI.wrap_label(why, 27, "muted", HORIZONTAL_ALIGNMENT_CENTER))
		var pb := UI.progress_bar(session.progress(), "accent", 18)
		col.add_child(pb)
		if session.mode != "mistake_free" and (not timeout or not _second_chance_used):
			var txt := ("+60 seconds" if timeout else "+%d lives" % Monetization.AD_REVIVE_LIVES) + (" · watch ad" if not Monetization.ads_removed() else "")
			var cont := UI.button(txt, "primary", 30, "video" if not Monetization.ads_removed() else "heart")
			cont.pressed.connect(_second_chance.bind(timeout))
			col.add_child(cont)
		var again := UI.button("New game", "secondary", 30, "restart")
		again.pressed.connect(func():
			_record_result(false)
			_play_again())
		col.add_child(again)

	var home := UI.button("Home", "ghost", 30, "home")
	home.pressed.connect(func():
		if not won:
			_record_result(false)
		Sfx.play("tap")
		Monetization.maybe_interstitial(func(): Router.reset_to("home")))
	col.add_child(home)

	var card := UI.card(col, 36, 36, "bg", 34)
	center.add_child(card)
	if won:
		_end_layer.add_child(preload("res://ui/confetti.gd").new())
	add_child(_end_layer)
	_end_layer.modulate.a = 0
	card.scale = Vector2(0.9, 0.9)
	card.resized.connect(func(): card.pivot_offset = card.size / 2)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_end_layer, "modulate:a", 1.0, 0.2)
	tw.tween_property(card, "scale", Vector2.ONE, 0.3)


func _second_chance(timeout: bool) -> void:
	var revive := func():
		if timeout:
			_second_chance_used = true
			session.time_bonus += 60.0
		else:
			session.max_mistakes += Monetization.AD_REVIVE_LIVES
			_last_life_warned = false
		session.finished_flag = false
		session.won = false
		Monetization.set_game_active(true)
		_end_layer.queue_free()
		_end_layer = null
		Sfx.play("reward")
		_refresh_all()
		_save()
	var reward := "get 60 more seconds" if timeout else "get %d more lives" % Monetization.AD_REVIVE_LIVES
	Monetization.show_rewarded(reward, func(ok):
		if ok:
			revive.call()
		else:
			Router.toast("Watch the full ad to continue"))


func _dev_fill(leave: int) -> void:
	## Debug builds only: fill all but `leave` empty cells (automated tests).
	if not OS.is_debug_build():
		return
	for i in 81:
		if session.values[i] == 0 and session.empty_count() > leave:
			session.input(i, session.solution[i], false)
	_refresh_all()
	for i in 81:
		if session.values[i] == 0:
			board.select(i)
			break


func _dev_wrong() -> void:
	if OS.is_debug_build() and board.selected >= 0:
		_on_digit(session.solution[board.selected] % 9 + 1)


func _dev_finish() -> void:
	if OS.is_debug_build() and board.selected >= 0:
		_on_digit(session.solution[board.selected])


func _play_again() -> void:
	Sfx.play("tap")
	if session.mode == "event":
		Router.back()
		return
	var next := {"mode": session.mode, "difficulty": session.difficulty}
	if session.mode in ["daily", "weekly"]:
		next = {"mode": "classic", "difficulty": session.difficulty}
	Monetization.maybe_interstitial(func(): Router.replace("game", next))
