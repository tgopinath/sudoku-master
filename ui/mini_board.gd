extends Control
## A small picture of a real puzzle: clues in ink, the player's digits in colour.

var givens := PackedInt32Array()
var values := PackedInt32Array()
var color := Color.WHITE


func setup(g: PackedInt32Array, v: PackedInt32Array, px: int, c: Color) -> Control:
	givens = g
	values = v
	color = c
	custom_minimum_size = Vector2(px, px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) / 2.0
	draw_style_box(Th.box(Th.c.board, int(s * 0.09), 2, Color(color, 0.45)), Rect2(o, Vector2(s, s)))
	var pad := s * 0.055
	var u := (s - pad * 2) / 9.0
	o += Vector2(pad, pad)
	for b in 9:
		if b % 2 == 0:
			draw_rect(Rect2(o + Vector2(b % 3, b / 3) * u * 3, Vector2(u, u) * 3), Color(color, 0.1))
	for k in [3, 6]:
		draw_line(o + Vector2(k * u, 0), o + Vector2(k * u, 9 * u), Color(color, 0.5), 1.5, true)
		draw_line(o + Vector2(0, k * u), o + Vector2(9 * u, k * u), Color(color, 0.5), 1.5, true)
	var fs := int(u * 0.92)
	for i in mini(81, values.size()):
		if values[i] == 0:
			continue
		var given := givens[i] != 0
		var at := o + Vector2(i % 9, i / 9) * u
		if not given:
			draw_rect(Rect2(at + Vector2(0.5, 0.5), Vector2(u - 1, u - 1)), Color(color, 0.3))
		draw_string(Th.font_bold, at + Vector2(0, u * 0.83), str(values[i]), HORIZONTAL_ALIGNMENT_CENTER, u, fs, Th.c.text if given else color)
