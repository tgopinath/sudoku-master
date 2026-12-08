extends Control
## Modal confirm dialog: dimmed backdrop + centred card.

var _cb: Callable
var _done := false
var _card: Control


func setup(title: String, body: String, yes: String, no: String, cb: Callable) -> void:
	_cb = cb
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _finish(false))
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var col := UI.vbox(20)
	col.custom_minimum_size.x = 560
	col.add_child(UI.label(title, 36, "text", true))
	if body != "":
		col.add_child(UI.wrap_label(body, 27))
	col.add_child(UI.spacer(8))
	var row := UI.hbox(16)
	if no != "":
		var n := UI.button(no, "secondary")
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.pressed.connect(func(): Sfx.play("tap"); _finish(false))
		row.add_child(n)
	var y := UI.button(yes, "primary")
	y.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	y.pressed.connect(func(): Sfx.play("tap"); _finish(true))
	row.add_child(y)
	col.add_child(row)
	_card = UI.card(col, 36, 34, "bg", 30)
	_card.get_theme_stylebox("panel").shadow_color = Th.c.shadow
	_card.get_theme_stylebox("panel").shadow_size = 24
	center.add_child(_card)

	modulate.a = 0.0
	_card.scale = Vector2(0.94, 0.94)
	_card.resized.connect(func(): _card.pivot_offset = _card.size / 2)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate:a", 1.0, 0.15)
	t.tween_property(_card, "scale", Vector2.ONE, 0.22)


func on_back() -> bool:
	_finish(false)
	return true


func _finish(ok: bool) -> void:
	if _done:
		return
	_done = true
	queue_free()
	if _cb.is_valid():
		_cb.call(ok)
