extends Control
## Achievement list with progress.


func _ready() -> void:
	var col := UI.screen_root(self)
	col.add_child(UI.app_bar("Achievements", func(): Router.back()))
	var content := UI.vbox(16)
	col.add_child(UI.scroll(UI.margin(content, 32, 8, 32, 40)))

	var n := Achievements.unlocked_count()
	var total := Achievements.LIST.size()
	var row := UI.hbox(26)
	row.add_child(UI.ring(float(n) / total, 210, Color("ffb020"), 18, Color(Th.c.text, 0.1)).with(UI.art("trophy", 138)))
	var t := UI.vbox(8)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.label("%d / %d" % [n, total], 52, "text", true))
	var h := UI.hbox(10)
	h.add_child(UI.art("bulb", 56))
	h.add_child(UI.fit(UI.label("Free hints", 25, "muted")))
	t.add_child(h)
	row.add_child(t)
	var card := UI.card(row, 26, 22, "surface", 30)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UI.tint(Color("ffb020"))
	content.add_child(card)
	content.add_child(_medal_case())

	# Unlocked first, then locked, keeping definition order.
	var ordered: Array = []
	for a in Achievements.LIST:
		if Achievements.is_unlocked(a.id):
			ordered.append(a)
	for a in Achievements.LIST:
		if not Achievements.is_unlocked(a.id):
			ordered.append(a)
	var grid := UI.grid(3, 16)
	for a in ordered:
		grid.add_child(_badge(a))
	content.add_child(grid)


const LOOK := {
	"first_win": ["star", "ffc21a"], "win_easy": ["level2", "19b8b0"], "win_medium": ["level3", "2f7bff"],
	"win_hard": ["level4", "ff9d1c"], "win_expert": ["level5", "f4505e"], "win_master": ["level6", "8457f5"],
	"flawless": ["shield", "2fc77f"], "no_help": ["bulb", "ffc21a"], "speed_easy": ["stopwatch", "ff7a59"],
	"speed_medium": ["bolt", "ffc21a"], "notes_pro": ["pencil", "ffb020"], "daily_1": ["calendar", "f4505e"],
	"daily_7": ["flame", "ff7a1a"], "weekly_1": ["crown", "ffb020"], "time_attack": ["stopwatch", "2f7bff"],
	"mistake_free": ["heart", "f4505e"], "quick_2min": ["target", "f4505e"], "wins_10": ["cage", "8457f5"],
	"wins_50": ["library", "2f7bff"], "wins_100": ["trophy", "ffb020"],
}


func _badge(a: Dictionary) -> Control:
	## Picture and name; tap to read how to earn it.
	var got := Achievements.is_unlocked(a.id)
	var look: Array = LOOK.get(a.id, ["star", "ffb020"])
	var b := UI.art_card(look[0], a.title, Color(look[1]), func():
		Router.toast("%s  +%s" % [a.desc, UI.plural(a.reward, "hint")]), "" if got else "+%d" % a.reward, 206, 118)
	if not got:
		var pic: TextureRect = b.get_child(0).get_child(0)
		pic.material = _grey()
		UI._style_button(b, Th.c.surface, Th.c.text, 30)
		var tag: PanelContainer = b.get_child(1)
		tag.add_theme_stylebox_override("panel", Th.pad(Th.box(Th.c.faint.darkened(0.35), 20), 12, 4))
	var name_label: Label = b.get_child(0).get_child(1)
	name_label.add_theme_font_size_override("font_size", Settings.fs(21))
	name_label.add_theme_color_override("font_color", Th.c.text if got else Th.c.muted)
	return b


static var _grey_mat: ShaderMaterial


static func _grey() -> ShaderMaterial:
	## Locked artwork: faded and without colour.
	if _grey_mat == null:
		_grey_mat = ShaderMaterial.new()
		_grey_mat.shader = Shader.new()
		_grey_mat.shader.code = "shader_type canvas_item; void fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(mix(vec3(dot(c.rgb, vec3(0.3, 0.59, 0.11))), c.rgb, 0.12), c.a * 0.5); }"
	return _grey_mat


func _medal_case() -> Control:
	## Trophy case: seasonal event medals and monthly Daily-streak medals,
	## newest first, plus this month's progress.
	Seasons.refresh_medals(Store.section("medals"), Store.section("events"), Store.section("daily"))
	var medals := Store.section("medals")
	var box := UI.vbox(14)
	var today := DateUtil.today()
	var p := DateUtil.parts(today)
	var streak := Seasons.month_streak(Store.section("daily"), p.year, p.month)
	var ev := Seasons.active(today)
	var keys: Array = medals.keys()
	keys.sort()
	keys.reverse()
	if not keys.is_empty():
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
	# What can be won right now: three medals each for this month and the event.
	box.add_child(_goal_row("calendar", streak, Seasons.MONTH_THRESHOLDS, func(): Router.reset_to("daily")))
	if not ev.is_empty():
		box.add_child(_goal_row("gift", Seasons.event_progress(Store.section("events"), ev.key), Seasons.EVENT_THRESHOLDS,
			func(): Router.go("event", {"key": ev.key})))
	return UI.card(box, 20, 18, "surface", 30)


func _goal_row(art_name: String, have: int, goals: Dictionary, cb: Callable) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 96
	UI._style_button(b, Color(0, 0, 0, 0), Th.c.text, 18)
	var row := UI.hbox(8)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UI.art(art_name, 88))
	for m in Seasons.MEDALS:
		var cell := UI.hbox(8)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var md := preload("res://ui/medal.gd").new()
		md.setup(m if have >= goals[m] else "", 52)
		md.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(md)
		var cnt := UI.label("%d/%d" % [mini(have, goals[m]), goals[m]], 24, "text" if have >= goals[m] else "muted", true)
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(cnt)
		row.add_child(cell)
	row.add_child(UI.tex("chevron", 30, "faint"))
	b.add_child(row)
	b.pressed.connect(func(): Sfx.play("tap"); cb.call())
	return b
