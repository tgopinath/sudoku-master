extends Control
## A player avatar drawn in code (no image files): a round badge with an
## animal or robot face. Ids are listed in engine/profile.gd.

var avatar_id := Profile.DEFAULT
var ring := false


func setup(id: String, size_px := 96, with_ring := false) -> void:
	avatar_id = id if Profile.is_valid(id) else Profile.DEFAULT
	ring = with_ring
	custom_minimum_size = Vector2(size_px, size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


const BG := {
	"fox": "1f8a8a", "cat": "8e7cc3", "owl": "4a90c8", "panda": "3f9a5a",
	"bear": "e3b23c", "penguin": "7cc6e8", "frog": "f2a0b5", "bunny": "5fc4a8",
	"tiger": "2c3e70", "elephant": "f4b183", "robot": "6b4fbb", "koala": "2a9d8f",
}


func _draw() -> void:
	var r := minf(size.x, size.y) / 2.0
	var c := size / 2.0
	draw_circle(c, r, Color(BG.get(avatar_id, "888888")))
	if ring:
		draw_arc(c, r - maxf(2.0, r * 0.05), 0, TAU, 48, Th.c.accent, maxf(3.0, r * 0.1), true)
	var s := r * 0.78   # face scale
	match avatar_id:
		"fox": _fox(c, s)
		"cat": _cat(c, s)
		"owl": _owl(c, s)
		"panda": _panda(c, s)
		"bear": _bear(c, s)
		"penguin": _penguin(c, s)
		"frog": _frog(c, s)
		"bunny": _bunny(c, s)
		"tiger": _tiger(c, s)
		"elephant": _elephant(c, s)
		"robot": _robot(c, s)
		"koala": _koala(c, s)


# ---------- helpers ----------

func _ell(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	draw_colored_polygon(pts, col)


func _tri(a: Vector2, b: Vector2, d: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, d]), col)


func _eyes(c: Vector2, s: float, dx: float, dy: float, rad: float, col := Color("1b1b1f")) -> void:
	draw_circle(c + Vector2(-dx, dy) * s, rad * s, col)
	draw_circle(c + Vector2(dx, dy) * s, rad * s, col)
	draw_circle(c + Vector2(-dx + rad * 0.35, dy - rad * 0.35) * s, rad * 0.35 * s, Color(1, 1, 1, 0.9))
	draw_circle(c + Vector2(dx + rad * 0.35, dy - rad * 0.35) * s, rad * 0.35 * s, Color(1, 1, 1, 0.9))


func _smile(c: Vector2, s: float, y: float, w: float, col := Color("1b1b1f")) -> void:
	draw_arc(c + Vector2(0, y) * s, w * s, 0.35, PI - 0.35, 16, col, maxf(1.5, s * 0.05), true)


# ---------- faces ----------

func _fox(c: Vector2, s: float) -> void:
	var o := Color("f07f2a")
	_tri(c + Vector2(-0.85, -0.25) * s, c + Vector2(-0.55, -0.95) * s, c + Vector2(-0.2, -0.45) * s, o)
	_tri(c + Vector2(0.85, -0.25) * s, c + Vector2(0.55, -0.95) * s, c + Vector2(0.2, -0.45) * s, o)
	_tri(c + Vector2(-0.62, -0.4) * s, c + Vector2(-0.52, -0.78) * s, c + Vector2(-0.35, -0.5) * s, Color("3a2a22"))
	_tri(c + Vector2(0.62, -0.4) * s, c + Vector2(0.52, -0.78) * s, c + Vector2(0.35, -0.5) * s, Color("3a2a22"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, -0.35) * s, c + Vector2(0.9, -0.35) * s,
		c + Vector2(0.55, 0.35) * s, c + Vector2(0, 0.85) * s, c + Vector2(-0.55, 0.35) * s]), o)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.88, -0.1) * s, c + Vector2(-0.1, 0.25) * s,
		c + Vector2(0, 0.85) * s, c + Vector2(-0.55, 0.35) * s]), Color("fff4e8"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0.88, -0.1) * s, c + Vector2(0.1, 0.25) * s,
		c + Vector2(0, 0.85) * s, c + Vector2(0.55, 0.35) * s]), Color("fff4e8"))
	_eyes(c, s, 0.3, -0.05, 0.1)
	_ell(c + Vector2(0, 0.72) * s, 0.12 * s, 0.09 * s, Color("1b1b1f"))


func _cat(c: Vector2, s: float) -> void:
	var g := Color("b9bcc6")
	_tri(c + Vector2(-0.8, -0.2) * s, c + Vector2(-0.7, -0.95) * s, c + Vector2(-0.2, -0.65) * s, g)
	_tri(c + Vector2(0.8, -0.2) * s, c + Vector2(0.7, -0.95) * s, c + Vector2(0.2, -0.65) * s, g)
	_tri(c + Vector2(-0.68, -0.38) * s, c + Vector2(-0.64, -0.78) * s, c + Vector2(-0.36, -0.6) * s, Color("f2a7b8"))
	_tri(c + Vector2(0.68, -0.38) * s, c + Vector2(0.64, -0.78) * s, c + Vector2(0.36, -0.6) * s, Color("f2a7b8"))
	_ell(c + Vector2(0, 0.08) * s, 0.85 * s, 0.72 * s, g)
	_ell(c + Vector2(-0.3, -0.05) * s, 0.13 * s, 0.17 * s, Color("7fcf6a"))
	_ell(c + Vector2(0.3, -0.05) * s, 0.13 * s, 0.17 * s, Color("7fcf6a"))
	_ell(c + Vector2(-0.3, -0.05) * s, 0.04 * s, 0.14 * s, Color("1b1b1f"))
	_ell(c + Vector2(0.3, -0.05) * s, 0.04 * s, 0.14 * s, Color("1b1b1f"))
	_tri(c + Vector2(-0.08, 0.2) * s, c + Vector2(0.08, 0.2) * s, c + Vector2(0, 0.3) * s, Color("e57f9a"))
	var w := maxf(1.0, s * 0.03)
	for k in [-1, 1]:
		draw_line(c + Vector2(0.2 * k, 0.32) * s, c + Vector2(0.75 * k, 0.24) * s, Color("50535c"), w, true)
		draw_line(c + Vector2(0.2 * k, 0.38) * s, c + Vector2(0.75 * k, 0.44) * s, Color("50535c"), w, true)


func _owl(c: Vector2, s: float) -> void:
	var b := Color("8a5a3c")
	_tri(c + Vector2(-0.75, -0.45) * s, c + Vector2(-0.6, -0.95) * s, c + Vector2(-0.3, -0.6) * s, b)
	_tri(c + Vector2(0.75, -0.45) * s, c + Vector2(0.6, -0.95) * s, c + Vector2(0.3, -0.6) * s, b)
	_ell(c + Vector2(0, 0.12) * s, 0.82 * s, 0.82 * s, b)
	_ell(c + Vector2(0, 0.45) * s, 0.5 * s, 0.38 * s, Color("e9c9a3"))
	for k in [-1, 1]:
		draw_circle(c + Vector2(0.34 * k, -0.12) * s, 0.3 * s, Color("fff6e5"))
		draw_circle(c + Vector2(0.34 * k, -0.12) * s, 0.15 * s, Color("f2b134"))
		draw_circle(c + Vector2(0.34 * k, -0.12) * s, 0.08 * s, Color("1b1b1f"))
	_tri(c + Vector2(-0.1, 0.1) * s, c + Vector2(0.1, 0.1) * s, c + Vector2(0, 0.3) * s, Color("f2a23a"))


func _panda(c: Vector2, s: float) -> void:
	var k := Color("1f1f24")
	draw_circle(c + Vector2(-0.62, -0.6) * s, 0.25 * s, k)
	draw_circle(c + Vector2(0.62, -0.6) * s, 0.25 * s, k)
	_ell(c + Vector2(0, 0.05) * s, 0.86 * s, 0.78 * s, Color("fbfbfb"))
	_ell(c + Vector2(-0.32, -0.02) * s, 0.17 * s, 0.24 * s, k, 0.5)
	_ell(c + Vector2(0.32, -0.02) * s, 0.17 * s, 0.24 * s, k, -0.5)
	draw_circle(c + Vector2(-0.3, -0.06) * s, 0.06 * s, Color.WHITE)
	draw_circle(c + Vector2(0.3, -0.06) * s, 0.06 * s, Color.WHITE)
	_ell(c + Vector2(0, 0.28) * s, 0.12 * s, 0.08 * s, k)
	_smile(c, s, 0.3, 0.14, k)


func _bear(c: Vector2, s: float) -> void:
	var b := Color("8b5a2b")
	draw_circle(c + Vector2(-0.62, -0.58) * s, 0.26 * s, b)
	draw_circle(c + Vector2(0.62, -0.58) * s, 0.26 * s, b)
	draw_circle(c + Vector2(-0.62, -0.58) * s, 0.13 * s, Color("d9a066"))
	draw_circle(c + Vector2(0.62, -0.58) * s, 0.13 * s, Color("d9a066"))
	_ell(c + Vector2(0, 0.05) * s, 0.84 * s, 0.78 * s, b)
	_ell(c + Vector2(0, 0.35) * s, 0.36 * s, 0.28 * s, Color("e3b47c"))
	_eyes(c, s, 0.32, -0.12, 0.09)
	_ell(c + Vector2(0, 0.24) * s, 0.13 * s, 0.09 * s, Color("2a1a10"))
	_smile(c, s, 0.3, 0.12, Color("2a1a10"))


func _penguin(c: Vector2, s: float) -> void:
	_ell(c + Vector2(0, 0.05) * s, 0.84 * s, 0.84 * s, Color("23272f"))
	_ell(c + Vector2(-0.26, 0.12) * s, 0.34 * s, 0.44 * s, Color("fbfbfb"))
	_ell(c + Vector2(0.26, 0.12) * s, 0.34 * s, 0.44 * s, Color("fbfbfb"))
	_ell(c + Vector2(0, 0.38) * s, 0.4 * s, 0.32 * s, Color("fbfbfb"))
	_eyes(c, s, 0.26, 0.0, 0.08)
	_tri(c + Vector2(-0.14, 0.18) * s, c + Vector2(0.14, 0.18) * s, c + Vector2(0, 0.38) * s, Color("f59f2a"))
	draw_circle(c + Vector2(-0.48, 0.32) * s, 0.09 * s, Color("f7a8b8", 0.8))
	draw_circle(c + Vector2(0.48, 0.32) * s, 0.09 * s, Color("f7a8b8", 0.8))


func _frog(c: Vector2, s: float) -> void:
	var g := Color("5cb85c")
	draw_circle(c + Vector2(-0.42, -0.42) * s, 0.3 * s, g)
	draw_circle(c + Vector2(0.42, -0.42) * s, 0.3 * s, g)
	_ell(c + Vector2(0, 0.15) * s, 0.92 * s, 0.66 * s, g)
	for k in [-1, 1]:
		draw_circle(c + Vector2(0.42 * k, -0.44) * s, 0.2 * s, Color.WHITE)
		draw_circle(c + Vector2(0.42 * k, -0.42) * s, 0.1 * s, Color("1b1b1f"))
		draw_circle(c + Vector2(0.62 * k, 0.25) * s, 0.12 * s, Color("f29bb0", 0.85))
	draw_arc(c + Vector2(0, 0.05) * s, 0.45 * s, 0.4, PI - 0.4, 20, Color("2d6a2d"), maxf(2.0, s * 0.06), true)


func _bunny(c: Vector2, s: float) -> void:
	var w := Color("fafafa")
	_ell(c + Vector2(-0.3, -0.75) * s, 0.17 * s, 0.45 * s, w, -0.15)
	_ell(c + Vector2(0.3, -0.75) * s, 0.17 * s, 0.45 * s, w, 0.15)
	_ell(c + Vector2(-0.3, -0.72) * s, 0.08 * s, 0.32 * s, Color("f6b6c6"), -0.15)
	_ell(c + Vector2(0.3, -0.72) * s, 0.08 * s, 0.32 * s, Color("f6b6c6"), 0.15)
	_ell(c + Vector2(0, 0.2) * s, 0.74 * s, 0.66 * s, w)
	_eyes(c, s, 0.28, 0.1, 0.09)
	_tri(c + Vector2(-0.08, 0.3) * s, c + Vector2(0.08, 0.3) * s, c + Vector2(0, 0.4) * s, Color("ef8aa5"))
	draw_circle(c + Vector2(-0.45, 0.42) * s, 0.1 * s, Color("f6b6c6", 0.8))
	draw_circle(c + Vector2(0.45, 0.42) * s, 0.1 * s, Color("f6b6c6", 0.8))


func _tiger(c: Vector2, s: float) -> void:
	var o := Color("f28c28")
	draw_circle(c + Vector2(-0.6, -0.6) * s, 0.22 * s, o)
	draw_circle(c + Vector2(0.6, -0.6) * s, 0.22 * s, o)
	_ell(c + Vector2(0, 0.05) * s, 0.86 * s, 0.78 * s, o)
	var k := Color("2a1a10")
	for x in [-1, 1]:
		_tri(c + Vector2(0.86 * x, -0.05) * s, c + Vector2(0.86 * x, 0.12) * s, c + Vector2(0.5 * x, 0.04) * s, k)
		_tri(c + Vector2(0.78 * x, 0.25) * s, c + Vector2(0.72 * x, 0.4) * s, c + Vector2(0.45 * x, 0.28) * s, k)
	_tri(c + Vector2(-0.12, -0.72) * s, c + Vector2(0.12, -0.72) * s, c + Vector2(0, -0.45) * s, k)
	_ell(c + Vector2(0, 0.38) * s, 0.4 * s, 0.28 * s, Color("fff4e8"))
	_eyes(c, s, 0.3, -0.12, 0.09)
	_ell(c + Vector2(0, 0.24) * s, 0.12 * s, 0.08 * s, Color("d9576b"))


func _elephant(c: Vector2, s: float) -> void:
	var g := Color("9aa3b5")
	_ell(c + Vector2(-0.62, 0.0) * s, 0.36 * s, 0.48 * s, g)
	_ell(c + Vector2(0.62, 0.0) * s, 0.36 * s, 0.48 * s, g)
	_ell(c + Vector2(-0.62, 0.0) * s, 0.22 * s, 0.34 * s, Color("e7b6c4"))
	_ell(c + Vector2(0.62, 0.0) * s, 0.22 * s, 0.34 * s, Color("e7b6c4"))
	_ell(c + Vector2(0, -0.05) * s, 0.55 * s, 0.6 * s, g)
	draw_polyline(PackedVector2Array([c + Vector2(0, 0.2) * s, c + Vector2(0, 0.55) * s, c + Vector2(0.12, 0.78) * s,
		c + Vector2(0.3, 0.8) * s]), g, 0.22 * s, true)
	_eyes(c, s, 0.22, -0.12, 0.08)


func _robot(c: Vector2, s: float) -> void:
	draw_line(c + Vector2(0, -0.6) * s, c + Vector2(0, -0.9) * s, Color("c8ccd6"), maxf(2.0, s * 0.06))
	draw_circle(c + Vector2(0, -0.92) * s, 0.09 * s, Color("ff5c7a"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("d5d9e2")
	box.set_corner_radius_all(int(s * 0.22))
	box.anti_aliasing = true
	draw_style_box(box, Rect2(c + Vector2(-0.68, -0.6) * s, Vector2(1.36, 1.2) * s))
	var eye := StyleBoxFlat.new()
	eye.bg_color = Color("34d3e8")
	eye.set_corner_radius_all(int(s * 0.06))
	draw_style_box(eye, Rect2(c + Vector2(-0.48, -0.3) * s, Vector2(0.3, 0.22) * s))
	draw_style_box(eye, Rect2(c + Vector2(0.18, -0.3) * s, Vector2(0.3, 0.22) * s))
	for k in 5:
		draw_rect(Rect2(c + Vector2(-0.4 + k * 0.17, 0.18) * s, Vector2(0.1, 0.2) * s), Color("6b7080"))
	draw_circle(c + Vector2(-0.68, 0) * s, 0.1 * s, Color("a9afbd"))
	draw_circle(c + Vector2(0.68, 0) * s, 0.1 * s, Color("a9afbd"))


func _koala(c: Vector2, s: float) -> void:
	var g := Color("a7adb8")
	for k in [-1, 1]:
		draw_circle(c + Vector2(0.62 * k, -0.42) * s, 0.36 * s, g)
		draw_circle(c + Vector2(0.62 * k, -0.42) * s, 0.2 * s, Color("e8dfe6"))
	_ell(c + Vector2(0, 0.1) * s, 0.7 * s, 0.68 * s, g)
	_eyes(c, s, 0.26, -0.02, 0.08)
	_ell(c + Vector2(0, 0.24) * s, 0.16 * s, 0.22 * s, Color("3a3d45"))
