extends Control
## Progress ring with an optional centre caption or artwork.

var frac := 0.0
var color := Color.WHITE
var track := Color.GRAY
var width := 16.0


func setup(f: float, px: int, c: Color, w := 16.0, bg = null) -> Control:
	frac = clampf(f, 0.0, 1.0)
	color = c
	track = bg if bg != null else Th.c.surface2
	width = w
	custom_minimum_size = Vector2(px, px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func with(child: Control) -> Control:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(child)
	add_child(cc)
	return self


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - width / 2.0 - 1.0
	draw_arc(c, r, 0, TAU, 96, track, width, true)
	if frac <= 0.0:
		return
	var a := -PI / 2
	var b := a + TAU * frac
	draw_arc(c, r, a, b, 96, color, width, true)
	for t in [a, b]:
		draw_circle(c + Vector2(cos(t), sin(t)) * r, width / 2.0, color, true, -1.0, true)
