class_name UI
## Small widget factory so every screen shares the same look.

static var _icon_cache := {}


static func icon(name: String) -> Texture2D:
	if not _icon_cache.has(name):
		_icon_cache[name] = load("res://assets/icons/%s.svg" % name)
	return _icon_cache[name]


static func label(text: String, size := 28, color_key := "text", bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", Th.font_bold if bold else Th.font)
	l.add_theme_font_size_override("font_size", Settings.fs(size))
	l.add_theme_color_override("font_color", Th.c[color_key] if Th.c.has(color_key) else Th.c.text)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func wrap_label(text: String, size := 26, color_key := "muted", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(text, size, color_key, false, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 10
	return l


static func vbox(sep := 16) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


static func hbox(sep := 16) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b


static func margin(child: Control, l := 32, t := 0, r := 32, b := 0) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	if child:
		m.add_child(child)
	return m


static func spacer(h := 0.0, expand := false) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(h, h)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand:
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s


static func card(child: Control, pad_h := 28, pad_v := 24, color_key := "surface", radius := 22) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Th.pad(Th.box(Th.c[color_key], radius), pad_h, pad_v))
	if child:
		p.add_child(child)
	return p


static func _style_button(b: Button, bg: Color, fg: Color, radius: int, border := 0, border_color := Color.TRANSPARENT) -> void:
	var n := Th.pad(Th.box(bg, radius, border, border_color), 24, 14)
	var h := Th.pad(Th.box(bg.lerp(Th.c.text, 0.06) if bg.a > 0 else Th.c.surface, radius, border, border_color), 24, 14)
	var p := Th.pad(Th.box(bg.darkened(0.08) if bg.a > 0 else Th.c.surface2, radius, border, border_color), 24, 14)
	if OS.has_feature("mobile"):
		h = n   # touch screens have no hover; a sticky hover state looks like a bug
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover_pressed", p)
	b.add_theme_stylebox_override("disabled", n)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.4))
	for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("icon_disabled_color", Color(fg, 0.35))


static func button(text: String, kind := "primary", size := 30, icon_name := "") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 92
	b.add_theme_font_override("font", Th.font_bold)
	b.add_theme_font_size_override("font_size", Settings.fs(size))
	if icon_name != "":
		b.icon = icon(icon_name)
		b.add_theme_constant_override("icon_max_width", 36)
		b.add_theme_constant_override("h_separation", 14)
	match kind:
		"primary": _style_button(b, Th.c.accent, Th.c.accent_text, 26)
		"secondary": _style_button(b, Th.c.surface, Th.c.text, 26)
		"outline": _style_button(b, Color(0, 0, 0, 0), Th.c.accent, 26, 3, Th.c.accent)
		"ghost": _style_button(b, Color(0, 0, 0, 0), Th.c.accent, 26)
		"danger": _style_button(b, Th.c.error, Color.WHITE, 26)
	press_fx(b)
	return b


static func icon_button(icon_name: String, color_key := "text", size := 88, icon_px := 44) -> Button:
	var b := Button.new()
	b.icon = icon(icon_name)
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.custom_minimum_size = Vector2(size, size)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", icon_px)
	_style_button(b, Color(0, 0, 0, 0), Th.c[color_key], size / 2)
	press_fx(b)
	return b


static func tool_button(icon_name: String, caption: String) -> Button:
	## Icon above caption — the game toolbar style.
	var b := Button.new()
	b.icon = icon(icon_name)
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 48)
	b.add_theme_constant_override("h_separation", 4)
	b.add_theme_font_override("font", Th.font)
	b.add_theme_font_size_override("font_size", Settings.fs(23))
	b.custom_minimum_size = Vector2(120, 112)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(b, Color(0, 0, 0, 0), Th.c.muted, 20)
	press_fx(b)
	return b


static func badge(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Th.pad(Th.box(color, 20, 3, Th.c.bg), 10, 1))
	var l := label(text, 20, "accent_text", true, HORIZONTAL_ALIGNMENT_CENTER)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func press_fx(c: Control) -> void:
	c.resized.connect(func(): c.pivot_offset = c.size / 2.0)
	if c is BaseButton:
		c.button_down.connect(func():
			Sfx.buzz(8)
			var t := c.create_tween()
			t.tween_property(c, "scale", Vector2(0.95, 0.95), 0.06))
		c.button_up.connect(func():
			var t := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(c, "scale", Vector2.ONE, 0.16))


static func tex(icon_name: String, px := 40, color_key := "text") -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon(icon_name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.modulate = Th.c[color_key] if Th.c.has(color_key) else Color.WHITE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func bg_rect(color_key := "bg") -> ColorRect:
	var r := ColorRect.new()
	r.color = Th.c[color_key]
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func app_bar(title: String, on_back: Callable, right: Array = []) -> Control:
	## 112px tall top bar with optional back button and right-side controls.
	var bar := hbox(4)
	bar.custom_minimum_size.y = 112
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	if on_back.is_valid():
		var b := icon_button("back")
		b.pressed.connect(func(): Sfx.play("tap"); on_back.call())
		bar.add_child(b)
	else:
		bar.add_child(spacer(24))
	var t := label(title, 36, "text", true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.clip_text = true
	bar.add_child(t)
	for r in right:
		bar.add_child(r)
	bar.add_child(spacer(8))
	return bar


static func scroll(child: Control) -> ScrollContainer:
	var s: ScrollContainer = preload("res://ui/smooth_scroll.gd").new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.follow_focus = false
	s.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	# Hide the scrollbar — touch drag scrolling feels native.
	s.get_v_scroll_bar().modulate.a = 0.0
	return s


static func screen_root(owner: Control) -> VBoxContainer:
	## Background + safe-area padded column filling the screen.
	owner.add_child(bg_rect())
	var ins := Router.safe_insets()
	var col := vbox(0)
	var m := margin(col, 0, int(ins.top), 0, int(ins.bottom))
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	owner.add_child(m)
	return col


static func switch(on: bool, cb: Callable) -> Control:
	var s := preload("res://ui/switch.gd").new()
	s.value = on
	s.toggled.connect(cb)
	return s


static func segmented(options: Array, labels: Array, current, cb: Callable) -> Control:
	## Pill-shaped segmented control; `options` are values, `labels` captions.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Th.pad(Th.box(Th.c.surface, 22), 6, 6))
	var row := hbox(6)
	p.add_child(row)
	for k in options.size():
		var b := Button.new()
		b.text = labels[k]
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 72
		b.add_theme_font_override("font", Th.font_bold)
		b.add_theme_font_size_override("font_size", Settings.fs(24))
		var sel: bool = options[k] == current
		_style_button(b, Th.c.bg if sel else Color(0, 0, 0, 0), Th.c.accent if sel else Th.c.muted, 18)
		if sel:
			var sb: StyleBoxFlat = b.get_theme_stylebox("normal")
			sb.shadow_color = Th.c.shadow
			sb.shadow_size = 6
		var val = options[k]
		b.pressed.connect(func(): Sfx.play("tap"); cb.call(val))
		row.add_child(b)
	return p


static func setting_row(title: String, subtitle: String, right: Control) -> Control:
	var row := hbox(20)
	row.custom_minimum_size.y = 96
	var t := vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(fit(label(title, 29, "text"), true))
	if subtitle != "":
		t.add_child(wrap_label(subtitle, 22, "muted"))
	row.add_child(t)
	if right:
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(right)
	return row


static func nav_row(icon_name: String, title: String, cb: Callable, value := "") -> Button:
	## Full-width tappable row with icon, title, optional value and chevron.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 96
	_style_button(b, Color(0, 0, 0, 0), Th.c.text, 18)
	var row := hbox(20)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tex(icon_name, 40, "accent"))
	var l := fit(label(title, 29, "text"))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	if value != "":
		var v := label(value, 26, "muted")
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(v)
	row.add_child(tex("chevron", 32, "faint"))
	b.add_child(row)
	b.pressed.connect(func(): Sfx.play("tap"); cb.call())
	return b


static func section_title(text: String) -> Label:
	var l := label(text.to_upper(), 22, "muted", true)
	l.add_theme_constant_override("line_spacing", 0)
	return l


static func bottom_nav(active: String) -> Control:
	var tabs := [["home", "home", "Home"], ["kids", "star", "Kids"], ["daily", "calendar", "Daily"], ["stats", "chart", "Stats"], ["settings", "settings", "Settings"]]
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Th.c.bg
	sb.border_width_top = 2
	sb.border_color = Th.c.surface2
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6 + Router.safe_insets().bottom
	p.add_theme_stylebox_override("panel", sb)
	var row := hbox(0)
	p.add_child(row)
	for t in tabs:
		var b := Button.new()
		b.icon = icon(t[1])
		b.text = t[2]
		b.focus_mode = Control.FOCUS_NONE
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 104
		b.add_theme_constant_override("icon_max_width", 42)
		b.add_theme_font_override("font", Th.font_bold if t[0] == active else Th.font)
		b.add_theme_font_size_override("font_size", Settings.fs(21))
		_style_button(b, Color(0, 0, 0, 0), Th.c.accent if t[0] == active else Th.c.muted, 20)
		var target: String = t[0]
		b.pressed.connect(func():
			if Router.current_name != target:
				Sfx.play("tap")
				Router.reset_to(target))
		row.add_child(b)
	return p


static func tab_screen(owner: Control, active: String, title: String, right: Array = []) -> VBoxContainer:
	## Tab screen scaffold: background, app bar, scrolling content, bottom nav.
	owner.add_child(bg_rect())
	var ins := Router.safe_insets()
	var outer := vbox(0)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	owner.add_child(outer)
	outer.add_child(spacer(ins.top))
	outer.add_child(app_bar(title, Callable(), right))
	var content := vbox(24)
	var sc := scroll(margin(content, 32, 8, 32, 40))
	outer.add_child(sc)
	outer.add_child(bottom_nav(active))
	return content


static func progress_bar(frac: float, color_key := "accent", h := 12) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 1.0
	pb.value = clampf(frac, 0.0, 1.0)
	pb.show_percentage = false
	pb.custom_minimum_size.y = h
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pb.add_theme_stylebox_override("background", Th.box(Th.c.surface2, h / 2))
	pb.add_theme_stylebox_override("fill", Th.box(Th.c[color_key], h / 2))
	return pb


static func plural(n: int, word: String) -> String:
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


static func fit(l: Label, wrap := false) -> Label:
	## Let a label shrink with its container instead of forcing width.
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 10
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


# ---------- Artwork ----------

const LEVEL_COLORS := {"beginner": Color("2fc77f"), "easy": Color("19b8b0"), "medium": Color("2f7bff"),
	"hard": Color("ff9d1c"), "expert": Color("f4505e"), "master": Color("8457f5")}


static func art(name: String, px := 120) -> TextureRect:
	## A 3D illustration from assets/art (see tools/render_art.gd).
	var t := TextureRect.new()
	t.texture = load("res://assets/art/%s.webp" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func level_art(diff: String) -> String:
	return "level%d" % (maxi(0, Stats.DIFFICULTIES.find(diff)) + 1)


static func tint(color: Color, k := 0.15) -> Color:
	## A soft card colour that works in light and dark mode.
	return (Th.c.bg as Color).lerp(color, k + (0.07 if Th.dark else 0.0))


static func bob(c: Control, by := 8.0) -> void:
	## Slow floating motion for hero artwork (its parent must not be a container).
	var y := c.position.y
	var t := c.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(c, "position:y", y - by, 1.6)
	t.tween_property(c, "position:y", y, 1.6)


static func ring(frac: float, px: int, color: Color, width := 16.0, bg = null) -> Control:
	return preload("res://ui/ring.gd").new().setup(frac, px, color, width, bg)


static func white(text: String, size: int, bold := true, alpha := 1.0) -> Label:
	var l := label(text, size, "accent_text", bold)
	l.add_theme_color_override("font_color", Color(1, 1, 1, alpha))
	return l


static func pill(text: String, bg: Color, fg: Color, size := 22, icon_name := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Th.pad(Th.box(bg, 40), 18, 7))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "":
		var ic := tex(icon_name, int(size * 1.15))
		ic.modulate = fg
		row.add_child(ic)
	var l := label(text, size, "text", true)
	l.add_theme_color_override("font_color", fg)
	row.add_child(l)
	p.add_child(row)
	return p


static func grow(b: Control, content: Control, pad: float) -> void:
	## Buttons ignore their children's size: keep one tall enough when text is large or wraps.
	var base := b.custom_minimum_size.y
	var fit_height := func(): b.custom_minimum_size.y = maxf(base, content.get_combined_minimum_size().y + pad)
	content.minimum_size_changed.connect(fit_height)
	content.ready.connect(fit_height)


static func hero(c1: Color, c2: Color, height: int, cb: Callable, art_node: Control = null, art_px := 0) -> Array:
	## Gradient card that is one big button, with artwork on the right.
	## Returns [button, column] - fill the column with the few words it needs.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = height
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var bg := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/grad.gdshader")
	m.set_shader_parameter("a", c1)
	m.set_shader_parameter("b", c2)
	bg.material = m
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.resized.connect(func(): m.set_shader_parameter("size", bg.size))
	b.add_child(bg)
	if art_node:
		var hold := Control.new()
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		hold.offset_left = -art_px - 16
		hold.offset_right = -16
		hold.offset_top = -art_px / 2.0
		hold.offset_bottom = art_px / 2.0
		art_node.size = Vector2(art_px, art_px)
		hold.add_child(art_node)
		b.add_child(hold)
		art_node.ready.connect(func(): bob(art_node))
	var col := vbox(8)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 32
	col.offset_top = 22
	col.offset_bottom = -22
	col.offset_right = -(art_px + 20)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow(b, col, 48)
	b.add_child(col)
	press_fx(b)
	b.pressed.connect(func(): Sfx.play("tap"); cb.call())
	return [b, col]


static func art_card(art_name: String, title: String, color: Color, cb: Callable, badge_text := "", h := 226, art_px := 150) -> Button:
	## Tinted tile: big artwork, a short name, and an optional badge.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(10, h)
	_style_button(b, tint(color), Th.c.text, 30)
	var col := vbox(0)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 10
	col.offset_right = -10
	col.offset_top = 12
	col.offset_bottom = -16
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := art(art_name, art_px)
	a.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(a)
	var l := fit(label(title, 26, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(l)
	grow(b, col, 28)
	b.add_child(col)
	if badge_text != "":
		var p := pill(badge_text, color.darkened(0.25), Color.WHITE, 19)
		p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		p.offset_top = 12
		p.offset_right = -12
		b.add_child(p)
	press_fx(b)
	b.pressed.connect(func(): Sfx.play("tap"); cb.call())
	return b


static func grid(columns: int, sep := 18) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", sep)
	g.add_theme_constant_override("v_separation", sep)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g


static func icon_chip(icon_name: String, color: Color, px := 56) -> PanelContainer:
	## White icon on a coloured rounded square, as in iOS Settings.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Th.pad(Th.box(color, int(px * 0.28)), px * 0.2, px * 0.2))
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tex(icon_name, int(px * 0.6), "accent_text"))
	return p


static func style_field(f: LineEdit) -> void:
	f.add_theme_stylebox_override("normal", Th.pad(Th.box(Th.c.surface, 20), 24, 12))
	f.add_theme_stylebox_override("focus", Th.pad(Th.box(Color(0, 0, 0, 0), 20, 3, Th.c.accent), 24, 12))
	f.add_theme_color_override("font_color", Th.c.text)
	f.add_theme_color_override("caret_color", Th.c.accent)
	f.add_theme_color_override("font_placeholder_color", Th.c.muted)
