extends Control
## One burst of falling confetti.

var _bits := []
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in 70:
		_bits.append([randf(), randf_range(-0.6, -0.02), randf_range(0.25, 0.5), randf_range(8, 16), randf() * TAU,
			[Color("f4505e"), Color("ffb020"), Color("2fc77f"), Color("2f7bff"), Color("8457f5"), Color("ff7fb2")][k % 6]])


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t > 5.0:
		queue_free()


func _draw() -> void:
	for b in _bits:
		var y: float = b[1] + b[2] * _t
		if y > 1.05 or y < -0.05:
			continue
		draw_set_transform(Vector2(b[0] * size.x + sin(_t * 2.0 + b[4]) * 18.0, y * size.y), b[4] + _t * 3.0, Vector2(1.0, cos(_t * 6.0 + b[4])))
		draw_rect(Rect2(-b[3] / 2, -b[3] / 3, b[3], b[3] * 0.66), b[5])
	draw_set_transform(Vector2.ZERO)
