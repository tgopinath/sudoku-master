extends RefCounted
## Avatar chooser sheet (Home avatar button and Settings → Profile).

const Avatar := preload("res://ui/avatar.gd")


static func current() -> String:
	var id := String(Settings.get_value("avatar"))
	return id if Profile.is_valid(id) else Profile.DEFAULT


static func choose(id: String) -> void:
	if not Profile.is_valid(id):
		return
	Settings.set_value("avatar", id)
	Settings.set_value("avatar_at", int(Time.get_unix_time_from_system()))


static func make(id: String, px := 96, ring := false) -> Control:
	var a := Avatar.new()
	a.setup(id, px, ring)
	return a


static func open(on_done := Callable()) -> void:
	var col := UI.vbox(18)
	col.add_child(UI.wrap_label("Pick the face shown on your Home screen. On the web it's saved to your Baniantree account too.", 23, "muted"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	var sheet_ref := [null]
	var cur := current()
	for a in Profile.AVATARS:
		var id: String = a[0]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 150
		b.tooltip_text = a[1]
		UI._style_button(b, Th.c.surface if id != cur else Color(Th.c.accent, 0.14), Th.c.text, 22,
			4 if id == cur else 0, Th.c.accent if id == cur else Color.TRANSPARENT)
		var v := UI.vbox(4)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var av := make(id, 92)
		av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(av)
		v.add_child(UI.label(a[1], 20, "muted", false, HORIZONTAL_ALIGNMENT_CENTER))
		b.add_child(v)
		UI.press_fx(b)
		b.pressed.connect(func():
			Sfx.play("tap")
			choose(id)
			if sheet_ref[0]:
				sheet_ref[0].close()
			Router.toast("Avatar: " + String(a[1]))
			if on_done.is_valid():
				on_done.call())
		grid.add_child(b)
	col.add_child(grid)
	sheet_ref[0] = Router.sheet("Choose your avatar", col)
