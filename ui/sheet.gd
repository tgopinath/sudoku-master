extends Control
## Bottom sheet: slides up from the bottom, tap outside or Back to close.

signal closed

var _panel: PanelContainer


func setup(title: String, content: Control) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close())
	add_child(dim)

	var col := UI.vbox(18)
	var grip := ColorRect.new()
	grip.color = Th.c.line
	grip.custom_minimum_size = Vector2(72, 8)
	grip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(grip)
	if title != "":
		col.add_child(UI.label(title, 36, "text", true, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(content)
	var ins := Router.safe_insets()
	_panel = PanelContainer.new()
	var sb := Th.box(Th.c.bg, 36)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.shadow_color = Th.c.shadow
	sb.shadow_size = 24
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 18
	sb.content_margin_bottom = 36 + ins.bottom
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.add_child(col)
	add_child(_panel)
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	modulate.a = 0.0


func _ready() -> void:
	await get_tree().process_frame
	var h := _panel.size.y
	_panel.position.y = size.y
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate:a", 1.0, 0.15)
	t.tween_property(_panel, "position:y", size.y - h, 0.26)


func on_back() -> bool:
	close()
	return true


func close() -> void:
	if is_queued_for_deletion():
		return
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 0.0, 0.14)
	t.tween_property(_panel, "position:y", size.y, 0.18)
	t.chain().tween_callback(queue_free)
	closed.emit()
