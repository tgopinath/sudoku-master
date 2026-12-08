extends PanelContainer
## Transient message pill near the bottom of the screen.


func setup(text: String, seconds: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Th.pad(Th.box(Th.c.text.lerp(Th.c.bg, 0.1), 40), 32, 18))
	var l := UI.label(text, 26, "bg", false, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 300
	add_child(l)
	set_meta("seconds", seconds)


func _ready() -> void:
	var seconds: float = get_meta("seconds", 2.2)
	modulate.a = 0.0
	await get_tree().process_frame
	var vp: Vector2 = (get_parent() as Control).size if get_parent() is Control else get_viewport_rect().size
	var w := minf(size.x, vp.x - 64)
	size.x = w
	await get_tree().process_frame
	position = Vector2((vp.x - size.x) / 2.0, vp.y - size.y - 220 - Router.safe_insets().bottom)
	modulate.a = 0.0
	var t := create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.18)
	t.tween_interval(seconds)
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)
