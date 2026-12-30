extends Control
## A medal drawn in code: ribbon, disc and star. medal = "bronze" | "silver" |
## "gold" | "" (empty outline for one not won yet).

var medal := ""
var px := 48.0


func setup(m: String, size_px := 48) -> void:
	medal = m
	px = size_px
	custom_minimum_size = Vector2(px, px * 1.25)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var r := minf(w, size.y / 1.25) * 0.36
	var c := Vector2(w / 2.0, size.y - r - 2.0)
	var col: Color = Seasons.MEDAL_COLORS.get(medal, Th.c.faint)
	if medal == "":
		c.y = size.y / 2.0
		# Not won yet: dashed outline disc, no ribbon.
		draw_arc(c, r, 0, TAU, 40, Color(Th.c.faint, 0.9), maxf(2.0, r * 0.1), true)
		_star(c, r * 0.5, Color(Th.c.faint, 0.6))
		return
	var rib := Color("d64545") if medal == "gold" else (Color("3b6fd6") if medal == "silver" else Color("2e9a6a"))
	var top := c.y - r * 2.1
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - r * 0.75, top), Vector2(c.x - r * 0.15, top),
		Vector2(c.x + r * 0.25, c.y - r * 0.6), Vector2(c.x - r * 0.35, c.y - r * 0.6)]), rib)
	draw_colored_polygon(PackedVector2Array([Vector2(c.x + r * 0.15, top), Vector2(c.x + r * 0.75, top),
		Vector2(c.x + r * 0.35, c.y - r * 0.6), Vector2(c.x - r * 0.25, c.y - r * 0.6)]), rib.darkened(0.2))
	draw_circle(c, r, col.darkened(0.25))
	draw_circle(c, r * 0.84, col)
	draw_arc(c, r * 0.7, -2.6, -1.2, 12, Color(1, 1, 1, 0.45), maxf(1.5, r * 0.08), true)
	_star(c, r * 0.48, col.darkened(0.3))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2 + k * PI / 5
		var rr := r if k % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
