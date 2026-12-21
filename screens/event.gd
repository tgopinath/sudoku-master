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

	content.add_child(UI.section_title("Puzzles"))
	var specs := Seasons.puzzle_specs(key)
	for spec in specs:
		content.add_child(_puzzle_row(spec, progress.get(str(spec.index)), running))


func _hero(today: String, running: bool) -> Control:
	var box := UI.vbox(10)
	var top := UI.hbox(20)
	var art := preload("res://ui/event_art.gd").new()
	art.setup(ev, 150)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(art)
	var t := UI.vbox(4)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	var ttl := UI.fit(UI.label(ev.name, 38, "text", true), true)
	ttl.add_theme_color_override("font_color", Color.WHITE)
	t.add_child(ttl)
	var when := "%s – %s" % [_short(ev.start), _short(ev.end)]
	if running:
		var left := Seasons.days_between(today, ev.end)
		when += " · " + ("last day!" if left == 0 else UI.plural(left, "day") + " left")
	else:
		when += " · ended"
	var w := UI.fit(UI.label(when, 23, "text"), true)
	w.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	t.add_child(w)
	top.add_child(t)
	box.add_child(top)
	var blurb := UI.wrap_label(ev.blurb, 24, "text")
	blurb.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(blurb)
	var card := UI.card(box, 28, 26, "accent", 30)
	var sb: StyleBoxFlat = card.get_theme_stylebox("panel")
	sb.bg_color = ev.color
	sb.shadow_color = Color(ev.color, 0.3)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 6)
	return card


static func _short(date: String) -> String:
	var p := DateUtil.parts(date)
	return "%s %d" % [DateUtil.month_name(p.month).substr(0, 3), p.day]


func _track(solved: int) -> Control:
	## 12 stops on a line; medals sit at 4, 8 and 12.
	var box := UI.vbox(14)
	var head := UI.hbox(12)
	var l := UI.label("Progress", 28, "text", true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	head.add_child(UI.label("%d / %d" % [solved, Seasons.PUZZLES_PER_EVENT], 28, "accent", true))
	box.add_child(head)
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
		t.add_child(UI.label("%d puzzles" % need, 19, "muted"))
		cell.add_child(t)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		medals.add_child(cell)
	box.add_child(medals)
	var nxt := Seasons.next_threshold(solved, Seasons.EVENT_THRESHOLDS)
	var hint := "Gold medal won. It's in your trophy case." if nxt == 0 else \
		"Solve %d more %s for %s." % [nxt - solved, "puzzle" if nxt - solved == 1 else "puzzles", Seasons.MEDAL_NAMES[Seasons.medal_for(nxt, Seasons.EVENT_THRESHOLDS)].to_lower()]
	box.add_child(UI.wrap_label(hint, 22, "muted"))
	return UI.card(box, 28, 24)


func _puzzle_row(spec: Dictionary, result, running: bool) -> Control:
	var done := typeof(result) == TYPE_DICTIONARY
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 108
	UI._style_button(b, Th.c.surface, Th.c.text, 22)
	var row := UI.hbox(18)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22
	row.offset_right = -22
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var num := PanelContainer.new()
	num.add_theme_stylebox_override("panel", Th.pad(Th.box(ev.color if done else Th.c.surface2, 30), 0, 0))
	num.custom_minimum_size = Vector2(60, 60)
	num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nl := UI.label("✓" if done else str(spec.index + 1), 26, "text", true, HORIZONTAL_ALIGNMENT_CENTER)
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if done:
		nl.add_theme_color_override("font_color", Color.WHITE)
	num.add_child(nl)
	row.add_child(num)
	var t := UI.vbox(0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.fit(UI.label(spec.title, 28, "text", true)))
	var kind := "Killer" if spec.kind == "killer" else "Classic"
	t.add_child(UI.fit(UI.label("%s · %s" % [kind, Stats.DIFF_NAMES.get(spec.difficulty, "")], 22, "muted")))
	row.add_child(t)
	if done:
		row.add_child(UI.label(Stats.fmt_time(int(result.get("time", 0))), 24, "muted", true))
	else:
		row.add_child(UI.tex("play" if running else "lock", 34, "accent" if running else "faint"))
	b.add_child(row)
	UI.press_fx(b)
	b.disabled = not running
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
