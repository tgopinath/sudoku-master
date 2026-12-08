extends Control
## iOS/Material-style toggle switch with an animated knob.

signal toggled(on: bool)

var value := false
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(96, 56)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_t = 1.0 if value else 0.0


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) \
			or (e is InputEventScreenTouch and e.pressed):
		value = not value
		Sfx.play("tap")
		Sfx.buzz(10)
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(x): _t = x; queue_redraw(), _t, 1.0 if value else 0.0, 0.16)
		toggled.emit(value)
		accept_event()


func _draw() -> void:
	var h := 48.0
	var w := 88.0
	var o := (size - Vector2(w, h)) / 2.0
	var track: Color = Th.c.surface2.lerp(Th.c.accent, _t)
	var sb := StyleBoxFlat.new()
	sb.bg_color = track
	sb.set_corner_radius_all(int(h / 2))
	sb.anti_aliasing = true
	draw_style_box(sb, Rect2(o, Vector2(w, h)))
	var r := h / 2.0 - 5.0
	var cx := o.x + h / 2.0 + (w - h) * _t
	draw_circle(Vector2(cx, o.y + h / 2.0 + 1.5), r, Color(0, 0, 0, 0.12))
	draw_circle(Vector2(cx, o.y + h / 2.0), r, Color.WHITE)
