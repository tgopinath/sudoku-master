extends Control
## Seasonal event: themed hero, progress track with medal stops (4 / 8 / 12)
## and the event's 12 puzzles. params: {key: "winter-2026"} (default: the
## event running today).

var key := ""
var ev := {}


func setup(p: Dictionary) -> void:
	key = String(p.get("key", ""))


func _ready() -> void:
	var today := DateUtil.today()
	if key == "":
		key = String(Seasons.active(today).get("key", ""))
	ev = Seasons.from_key(key)
	var col := UI.screen_root(self)
	col.add_child(UI.app_bar("Seasonal event", func(): Router.back()))
	var content := UI.vbox(20)
	col.add_child(UI.scroll(UI.margin(content, 32, 8, 32, 40)))
	if ev.is_empty():
		content.add_child(UI.wrap_label("No event is running right now.", 26, "muted"))
		return
	var running: bool = today >= ev.start and today <= ev.end
	var progress: Dictionary = Store.section("events").get(key, {})
	var solved := progress.size()

	content.add_child(_hero(today, running))
	content.add_child(_track(solved))

	var grid := UI.grid(3, 16)
	for spec in Seasons.puzzle_specs(key):
		grid.add_child(_puzzle_tile(spec, progress.get(str(spec.index)), running))
	content.add_child(grid)


func _hero(today: String, running: bool) -> Control:
	var when := "%s – %s" % [_short(ev.start), _short(ev.end)]
	if running:
		var left := Seasons.days_between(today, ev.end)
		when = "Last day" if left == 0 else UI.plural(left, "day") + " left"
	var pic := preload("res://screens/home.gd").event_picture(ev, 250)
	var h := UI.hero(ev.color.lightened(0.08), ev.color.darkened(0.25), 280, func(): pass, pic, 250)
	h[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
	h[1].add_child(UI.pill(when, Color(1, 1, 1, 0.22), Color.WHITE, 22, "timer"))
	h[1].add_child(UI.fit(UI.white(ev.name, 42), true))
	return h[0]


static func _short(date: String) -> String:
	var p := DateUtil.parts(date)
	return "%s %d" % [DateUtil.month_name(p.month).substr(0, 3), p.day]


func _track(solved: int) -> Control:
	## 12 stops on a line; medals sit at 4, 8 and 12.
	var box := UI.vbox(14)
	var track := Control.new()
	track.custom_minimum_size.y = 64
	var color: Color = ev.color
	track.draw.connect(func():
		var w := track.size.x
		var n := Seasons.PUZZLES_PER_EVENT
		var y := track.size.y / 2.0
		var step := (w - 40.0) / float(n - 1)
		track.draw_line(Vector2(20, y), Vector2(w - 20, y), Th.c.surface2, 8.0)
		if solved > 0:
			track.draw_line(Vector2(20, y), Vector2(20 + step * (mini(solved, n) - 1), y), color, 8.0)
		for k in n:
			var p := Vector2(20 + step * k, y)
			var big := (k + 1) % 4 == 0
			var rad := 15.0 if big else 10.0
			var done := k < solved
			track.draw_circle(p, rad, color if done else Th.c.surface2)
			if big:
				var m := Seasons.medal_for(k + 1, Seasons.EVENT_THRESHOLDS)
				track.draw_circle(p, rad - 5.0, Seasons.MEDAL_COLORS[m] if done else Th.c.bg))
	box.add_child(track)
	var medals := UI.hbox(10)
	medals.alignment = BoxContainer.ALIGNMENT_CENTER
	for m in Seasons.MEDALS:
		var need: int = Seasons.EVENT_THRESHOLDS[m]
		var cell := UI.hbox(8)
		var md := preload("res://ui/medal.gd").new()
		md.setup(m if solved >= need else "", 44)
		cell.add_child(md)
		var t := UI.vbox(0)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.add_child(UI.label(Seasons.MEDAL_NAMES[m], 22, "text" if solved >= need else "muted", true))
		t.add_child(UI.label("%d/%d" % [mini(solved, need), need], 20, "muted"))
		cell.add_child(t)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		medals.add_child(cell)
	box.add_child(medals)
	return UI.card(box, 28, 24)


func _puzzle_tile(spec: Dictionary, result, running: bool) -> Control:
	## A picture of the actual puzzle, its name and difficulty colour.
	var done := typeof(result) == TYPE_DICTIONARY
	var color: Color = UI.LEVEL_COLORS.get(spec.difficulty, ev.color)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(10, 246)
	UI._style_button(b, UI.tint(color), Th.c.text, 28)
	var col := UI.vbox(4)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 16
	col.offset_left = 8
	col.offset_right = -8
	col.offset_bottom = -12
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pz := Seasons.make_puzzle(spec)
	var cells: PackedInt32Array = pz.get("solution" if done else "puzzle", PackedInt32Array())
	var pic: Control
	if spec.kind == "killer":
		pic = UI.art("cage", 144)
	else:
		pic = preload("res://ui/mini_board.gd").new().setup(pz.get("puzzle", PackedInt32Array()), cells, 144, color)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	col.add_child(UI.fit(UI.label(spec.title, 22, "text", true, HORIZONTAL_ALIGNMENT_CENTER)))
	col.add_child(UI.fit(UI.label(Stats.fmt_time(int(result.get("time", 0))) if done else Stats.DIFF_NAMES.get(spec.difficulty, ""), 20, "muted", false, HORIZONTAL_ALIGNMENT_CENTER)))
	UI.grow(b, col, 28)
	b.add_child(col)
	if done:
		var ck := UI.art("star", 74)
		ck.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		ck.offset_left = -70
		ck.offset_right = 4
		ck.offset_top = -8
		ck.offset_bottom = 66
		b.add_child(ck)
	UI.press_fx(b)
	b.disabled = not running
	b.modulate.a = 1.0 if running or done else 0.5
	b.pressed.connect(func():
		Sfx.play("tap")
		_start({"mode": "event", "key": key, "index": spec.index}))
	return b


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
