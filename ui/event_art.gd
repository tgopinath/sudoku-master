extends Control
## Seasonal event motif drawn in code: "pot" (Pongal), "sun" (Summer),
## "diya" (Deepavali), "star" (Christmas & New Year). Gently animated.

var motif := "star"
var c1 := Color.WHITE
var c2 := Color.WHITE
var _t := 0.0


func setup(ev: Dictionary, size_px := 160) -> void:
	motif = ev.get("motif", "star")
	c1 = ev.get("color", Color.WHITE)
	c2 = ev.get("color2", Color.WHITE)
	custom_minimum_size = Vector2(size_px, size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) / 2.0
	var c := size / 2.0
	draw_circle(c, r, Color(1, 1, 1, 0.92))
	match motif:
		"pot": _pot(c, r)
		"sun": _sun(c, r)
		"diya": _diya(c, r)
		_: _star(c, r)


func _pot(c: Vector2, r: float) -> void:
	# Pongal pot boiling over, with sugarcane behind it.
	draw_line(c + Vector2(-0.55, 0.6) * r, c + Vector2(-0.35, -0.75) * r, c2, r * 0.09)
	draw_line(c + Vector2(0.55, 0.6) * r, c + Vector2(0.35, -0.75) * r, c2, r * 0.09)
	var body := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		body.append(c + Vector2(cos(a) * 0.48, 0.18 + sin(a) * 0.4) * r)
	draw_colored_polygon(body, c1)
	draw_rect(Rect2(c + Vector2(-0.3, -0.32) * r, Vector2(0.6, 0.16) * r), c1.darkened(0.15))
	for k in 3:
		var bob := sin(_t * 2.0 + k) * 0.04
		draw_circle(c + Vector2(-0.18 + k * 0.18, -0.4 + bob) * r, 0.12 * r, Color("fffaf0"))
	draw_line(c + Vector2(-0.42, 0.18) * r, c + Vector2(0.42, 0.18) * r, Color("f5d142"), r * 0.06)


func _sun(c: Vector2, r: float) -> void:
	var rot := _t * 0.3
	for k in 12:
		var a := rot + TAU * k / 12.0
		var p := c + Vector2(cos(a), sin(a)) * r * 0.42
		var q := c + Vector2(cos(a), sin(a)) * r * 0.78
		draw_line(p, q, c1, r * 0.08, true)
	draw_circle(c, r * 0.4, c1)
	draw_circle(c, r * 0.32, Color("ffc94a"))
	draw_arc(c + Vector2(0, 0.62) * r, r * 0.55, PI + 0.5, TAU - 0.5, 20, c2, r * 0.07, true)


func _diya(c: Vector2, r: float) -> void:
	var flick := 1.0 + sin(_t * 9.0) * 0.06
	var flame := PackedVector2Array()
	for k in 20:
		var a := TAU * k / 20.0
		var y := sin(a)
		var w := 0.13 * (1.0 - maxf(0.0, -y) * 0.75)
		flame.append(c + Vector2(cos(a) * w, -0.32 + y * 0.28 * flick) * r)
	draw_colored_polygon(flame, c2)
	draw_circle(c + Vector2(0, -0.22) * r, 0.06 * r, Color("fff2b0"))
	var bowl := PackedVector2Array([c + Vector2(-0.6, 0.05) * r, c + Vector2(0.6, 0.05) * r,
		c + Vector2(0.4, 0.42) * r, c + Vector2(-0.4, 0.42) * r])
	draw_colored_polygon(bowl, c1)
	draw_line(c + Vector2(-0.6, 0.05) * r, c + Vector2(0.6, 0.05) * r, c1.lightened(0.25), r * 0.06)
	for k in 3:
		draw_circle(c + Vector2(-0.25 + k * 0.25, 0.22) * r, 0.05 * r, Color("f5b800"))


func _star(c: Vector2, r: float) -> void:
	var pulse := 1.0 + sin(_t * 2.2) * 0.04
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2 + k * PI / 5
		var rr := (0.62 if k % 2 == 0 else 0.26) * r * pulse
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, Color("f5c542"))
	for k in 6:
		var a := TAU * k / 6.0 + _t * 0.2
		var p := c + Vector2(cos(a), sin(a)) * r * 0.82
		draw_circle(p, r * 0.06, c1 if k % 2 == 0 else c2)
