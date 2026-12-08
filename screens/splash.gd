extends Control
## Branded splash: gradient, animated logo tiles, then Home.

const BLUE_A := Color("3b7bf0")
const BLUE_B := Color("1d4fc4")


func _ready() -> void:
	var grad := Gradient.new()
	grad.set_color(0, BLUE_A)
	grad.set_color(1, BLUE_B)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 1)
	var bg := TextureRect.new()
	bg.texture = gt
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := UI.vbox(36)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(col)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/icon.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(260, 260)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(logo)

	var title := Label.new()
	title.text = "Sudoku Master"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Th.font_bold)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color.WHITE)
	col.add_child(title)
	var tag := Label.new()
	tag.text = "Calm logic, every day"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_override("font", Th.font)
	tag.add_theme_font_size_override("font_size", 30)
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	col.add_child(tag)

	logo.pivot_offset = Vector2(130, 130)
	logo.scale = Vector2(0.6, 0.6)
	logo.modulate.a = 0
	title.modulate.a = 0
	tag.modulate.a = 0
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(logo, "scale", Vector2.ONE, 0.5)
	t.parallel().tween_property(logo, "modulate:a", 1.0, 0.3)
	t.tween_property(title, "modulate:a", 1.0, 0.25)
	t.tween_property(tag, "modulate:a", 1.0, 0.25)
	t.tween_interval(0.7)
	t.tween_callback(func(): Router.reset_to("home"))


func on_back() -> bool:
	return true
