extends Node3D
## Renders the 3D artwork in assets/art. Everything is modelled here in code.
##   tools/render_art.sh            (all)      tools/render_art.sh crown,flame   (some)
## Forward+ renderer only; the game itself just shows the baked images.

const PX := 1024
const RED := Color("f4505e")
const CORAL := Color("ff7a59")
const AMBER := Color("ffb020")
const YELLOW := Color("ffd23f")
const GREEN := Color("2fc77f")
const TEAL := Color("19b8b0")
const BLUE := Color("2f7bff")
const SKY := Color("4cc3ff")
const VIOLET := Color("8457f5")
const PINK := Color("ff7fb2")
const WHITE := Color("f7f8fc")
const INK := Color("26304a")
const GOLD := Color("ffbe2e")
const CUBES := [RED, AMBER, GREEN, BLUE, VIOLET, PINK, TEAL, CORAL, SKY]

var root: Node3D
var vp: SubViewport
var font: SystemFont


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Arial Rounded MT Bold", "Arial Rounded Bold", "Nunito"])
	vp = SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_stage()
	var only := OS.get_environment("ART").split(",", false)
	var out := OS.get_environment("ART_OUT")
	for n in ["crown", "bolt", "stopwatch", "shield", "cage", "library", "calendar", "flame", "trophy", "bulb",
			"star", "gift", "heart", "pencil", "target", "lock", "level1", "level2", "level3", "level4", "level5", "level6",
			"hero", "world1", "world2", "world3", "world4", "world5", "world6", "world7"]:
		if not only.is_empty() and not n in only:
			continue
		root = Node3D.new()
		vp.add_child(root)
		call("_" + n)
		await get_tree().process_frame
		for i in 4: RenderingServer.force_draw(false)   # works even if the window is covered
		print(n, " ", error_string(vp.get_texture().get_image().save_png("%s/%s.png" % [out, n])))
		root.free()
	get_tree().quit()


func _stage() -> void:
	var cam := Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(-3.4, 3.6, 8.2), Vector3(0, 0, 0))
	var sky_img := Image.create(256, 128, false, Image.FORMAT_RGBF)
	for y in 128:
		for x in 256:
			var v := lerpf(0.95, 0.4, y / 127.0)
			var c := Color(v, v, v * 1.05)
			# Two softboxes give the glossy highlights.
			if y > 18 and y < 52 and ((x > 20 and x < 60) or (x > 160 and x < 180)):
				c = Color(2.6, 2.6, 2.6)
			sky_img.set_pixel(x, y, c)
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = ImageTexture.create_from_image(sky_img)
	var env := Environment.new()
	env.sky = Sky.new()
	env.sky.sky_material = pano
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 2.2
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	_light(Vector3(-50, -38, 0), 0.72, Color("fff4e6"), true)
	_light(Vector3(-15, 140, 0), 0.35, Color("dbe6ff"), false)


func _light(rot: Vector3, e: float, c: Color, shadow: bool) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot
	l.light_energy = e
	l.light_color = c
	l.shadow_enabled = shadow
	l.light_angular_distance = 4.0
	l.shadow_blur = 2.0
	l.directional_shadow_max_distance = 20.0
	vp.add_child(l)


# ------------------------------------------------------------- modelling kit

func mat(c: Color, metal := 0.0, rough := 0.32) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	m.clearcoat_enabled = metal == 0.0 and rough < 0.6
	m.clearcoat = 0.35
	m.clearcoat_roughness = 0.1
	m.metallic_specular = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func gold() -> StandardMaterial3D:
	return mat(GOLD, 0.55, 0.24)


func put(mesh: Mesh, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.rotation_degrees = rot
	(parent if parent else root).add_child(n)
	return n


func group(at := Vector3.ZERO, rot := Vector3.ZERO, s := 1.0) -> Node3D:
	var g := Node3D.new()
	g.position = at
	g.rotation_degrees = rot
	g.scale = Vector3.ONE * s
	root.add_child(g)
	return g


func rbox(size: Vector3, r: float) -> ArrayMesh:
	var h := size / 2.0
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.999)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for f in 6:
		var ax: int = f / 2
		var sgn := 1.0 if f % 2 == 0 else -1.0
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		var lu := _edge(h[u], r)
		var lv := _edge(h[v], r)
		for a in lu:
			for b in lv:
				var p := Vector3.ZERO
				p[ax] = h[ax] * sgn
				p[u] = a
				p[v] = b
				var core := p.clamp(-(h - Vector3.ONE * r), h - Vector3.ONE * r)
				var nn := (p - core).normalized()
				st.set_normal(nn)
				st.add_vertex(core + nn * r)
		for i in lu.size() - 1:
			for j in lv.size() - 1:
				var q := base + i * lv.size() + j
				for k in ([q, q + lv.size(), q + 1, q + 1, q + lv.size(), q + lv.size() + 1]):
					st.add_index(k)
		base += lu.size() * lv.size()
	return st.commit()


func _edge(h: float, r: float) -> Array:
	var out := []
	for k in 9: out.append(-(h - r) - r * tan(PI / 4 * (1.0 - k / 8.0)))
	for k in 9: out.append((h - r) + r * tan(PI / 4 * (k / 8.0)))
	return out


func round_poly(p: PackedVector2Array, r: float) -> PackedVector2Array:
	## Rounds inner and outer corners.
	for d in [-r, r, r * 0.6, -r * 0.6]:
		var o := Geometry2D.offset_polygon(p, d, Geometry2D.JOIN_ROUND)
		if not o.is_empty(): p = o[0]
	# Even spacing keeps the bevel smooth.
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		if a.distance_to(b) < 0.004: continue
		var n := maxi(1, int(a.distance_to(b) / 0.05))
		for k in n: out.append(a.lerp(b, float(k) / n))
	return out


func extrude(p: PackedVector2Array, depth: float, bevel := 0.1, puff := 0.0) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(p): p.reverse()
	var n := p.size()
	var nor := PackedVector2Array()
	for i in n:
		var d := (p[(i + 1) % n] - p[(i - 1 + n) % n]).normalized()
		nor.append(Vector2(d.y, -d.x))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for k in 9: rings.append([PI / 2 * k / 8.0 - PI / 2, -1.0])
	for k in 9: rings.append([PI / 2 * k / 8.0, 1.0])
	for rg in rings:
		var a: float = rg[0]
		for i in n:
			var q := p[i] - nor[i] * bevel * (1.0 - cos(a))
			st.set_normal(Vector3(nor[i].x * cos(a), nor[i].y * cos(a), sin(a)).normalized())
			st.add_vertex(Vector3(q.x, q.y, rg[1] * (depth / 2 - bevel) + sin(a) * bevel))
	for r in rings.size() - 1:
		for i in n:
			var a := r * n + i
			var b := r * n + (i + 1) % n
			for k in [a, a + n, b, b, a + n, b + n]: st.add_index(k)
	var tri := Geometry2D.triangulate_polygon(p)
	for side in [0, rings.size() - 1]:
		var base := rings.size() * n + (0 if side == 0 else n)
		for i in n:
			st.set_normal(Vector3(0, 0, -1 if side == 0 else 1))
			var q := p[i] - nor[i] * bevel
			st.add_vertex(Vector3(q.x, q.y, (-1 if side == 0 else 1) * depth / 2))
		for t in tri: st.add_index(base + t)
	return st.commit()


func puff(p: PackedVector2Array, depth: float, bevel: float) -> ArrayMesh:
	## A cushion: thickness grows with the distance to the outline.
	var pts := PackedVector2Array(p)
	var step := 0.045
	var lo := Vector2(1e3, 1e3)
	var hi := -lo
	for v in p:
		lo = lo.min(v)
		hi = hi.max(v)
	var hs := PackedFloat32Array()
	hs.resize(p.size())
	var y := lo.y
	var row := 0
	while y < hi.y:
		var x := lo.x + (step / 2 if row % 2 else 0.0)
		while x < hi.x:
			var v := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(v, p):
				var d := 1e3
				for i in p.size(): d = minf(d, v.distance_to(Geometry2D.get_closest_point_to_segment(v, p[i], p[(i + 1) % p.size()])))
				if d > step * 0.4:
					pts.append(v)
					var k := 1.0 - minf(d / bevel, 1.0)
					hs.append(depth / 2 * sqrt(1.0 - k * k))
			x += step
		y += step * 0.866
		row += 1
	var tri := Geometry2D.triangulate_delaunay(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1.0, -1.0]:
		var base := 0 if side > 0 else pts.size()
		for i in pts.size(): st.add_vertex(Vector3(pts[i].x, pts[i].y, hs[i] * side))
		for t in range(0, tri.size(), 3):
			var a := pts[tri[t]]
			var b := pts[tri[t + 1]]
			var c := pts[tri[t + 2]]
			if not Geometry2D.is_point_in_polygon((a + b + c) / 3.0, p): continue
			var flip: bool = ((b - a).cross(c - a) > 0) == (side > 0)
			for k in ([0, 2, 1] if flip else [0, 1, 2]): st.add_index(base + tri[t + k])
	st.generate_normals()
	return st.commit()


func lathe(prof: Array, seg := 72) -> ArrayMesh:
	## prof: Vector2(radius, y) points, smoothed along the curve.
	var c := Curve2D.new()
	for i in prof.size():
		var pr: Vector2 = prof[maxi(i - 1, 0)]
		var nx: Vector2 = prof[mini(i + 1, prof.size() - 1)]
		var tan := (nx - pr) * 0.16
		c.add_point(prof[i], -tan, tan)
	var pts := c.tessellate(5, 2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		for s in seg + 1:
			var a := TAU * s / seg
			st.set_normal(Vector3(d.y * cos(a), -d.x, d.y * sin(a)))
			st.add_vertex(Vector3(maxf(pts[i].x, 0) * cos(a), pts[i].y, maxf(pts[i].x, 0) * sin(a)))
	for i in pts.size() - 1:
		for s in seg:
			var q := i * (seg + 1) + s
			for k in [q, q + seg + 1, q + 1, q + 1, q + seg + 1, q + seg + 2]: st.add_index(k)
	return st.commit()


func ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 64
	s.rings = 32
	return s


func cyl(r: float, h: float, bevel := 0.05) -> ArrayMesh:
	return lathe([Vector2(0, -h / 2), Vector2(r - bevel, -h / 2), Vector2(r, -h / 2 + bevel), Vector2(r, h / 2 - bevel), Vector2(r - bevel, h / 2), Vector2(0, h / 2)])


func torus(r: float, t: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = r - t
	m.outer_radius = r + t
	m.rings = 72
	m.ring_segments = 32
	return m


func tube(pts: Array, r: float, m: Material, parent: Node3D = null) -> void:
	for i in pts.size():
		put(ball(r), m, pts[i], Vector3.ZERO, parent)
		if i == 0: continue
		var a: Vector3 = pts[i - 1]
		var b: Vector3 = pts[i]
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = a.distance_to(b)
		var n := put(c, m, (a + b) / 2, Vector3.ZERO, parent)
		var y := (b - a).normalized()
		n.quaternion = Quaternion(Vector3.UP, y)


func text(s: String, size: float, m: Material, at: Vector3, rot := Vector3.ZERO, parent: Node3D = null) -> void:
	var t := TextMesh.new()
	t.text = s
	t.font = font
	t.font_size = 64
	t.pixel_size = size / 46.0
	t.depth = 0.05
	t.curve_step = 0.5
	put(t, m, at, rot, parent)


func cube(d: int, c: Color, at: Vector3, s := 1.0, rot := Vector3.ZERO, ink := Color.WHITE, parent: Node3D = null) -> void:
	## A number block: digit on the front, left side and top.
	var g := Node3D.new()
	g.position = at
	g.rotation_degrees = rot
	(parent if parent else root).add_child(g)
	put(rbox(Vector3.ONE * s, s * 0.17), mat(c), Vector3.ZERO, Vector3.ZERO, g)
	var m := mat(ink, 0, 0.4)
	text(str(d), s * 0.62, m, Vector3(0, 0, s * 0.5), Vector3.ZERO, g)
	text(str((d + 3) % 9 + 1), s * 0.62, m, Vector3(-s * 0.5, 0, 0), Vector3(0, -90, 0), g)
	text(str((d + 6) % 9 + 1), s * 0.62, m, Vector3(0, s * 0.5, 0), Vector3(-90, 0, 0), g)


func board(n: int, br: int, bc: int, grid: Array, size: float, parent: Node3D, frame := INK, tint := []) -> void:
	## A chunky Sudoku board lying in the XZ plane.
	put(rbox(Vector3(size + 0.24, 0.3, size + 0.24), 0.14), mat(frame), Vector3.ZERO, Vector3.ZERO, parent)
	var gap := 0.05 * 3.0 / n
	var u := (size - gap * (n - 1) - gap * 2 * (n / bc - 1)) / n
	var uz := (size - gap * (n - 1) - gap * 2 * (n / br - 1)) / n
	for r in n:
		for c in n:
			var x := -size / 2 + u / 2 + c * (u + gap) + (c / bc) * gap * 2
			var z := -size / 2 + uz / 2 + r * (uz + gap) + (r / br) * gap * 2
			var d: int = grid[r][c]
			var bi := (r / br) * (n / bc) + c / bc
			var col := WHITE
			if not tint.is_empty() and d > 0: col = tint[(d - 1) % tint.size()]
			elif bi % 2 == 1: col = Color("dfe8fb")
			put(rbox(Vector3(u, 0.24, uz), u * 0.16), mat(col, 0, 0.75), Vector3(x, 0.14 + (0.07 if d > 0 else 0.0), z), Vector3.ZERO, parent)
			if d > 0:
				text(str(d), u * 0.62, mat(Color.WHITE if not tint.is_empty() else BLUE.darkened(0.1), 0, 0.4), Vector3(x, 0.33, z), Vector3(-90, 0, 0), parent)


func star_poly(r: float, inner := 0.52, n := 5) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in n * 2:
		var a := PI / 2 + k * PI / n
		p.append(Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * inner))
	return p


# ------------------------------------------------------------------ the art

func _crown() -> void:
	var g := group(Vector3(0, -0.1, 0), Vector3(0, -4, -6))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Wall with five points, made of an inner and outer skin.
	var seg := 180
	for skin in [1.18, 1.08]:
		var base := 0 if skin > 1.1 else (seg + 1) * 2
		for s in seg + 1:
			var a := TAU * s / seg
			var t := absf(fmod(s / float(seg) * 5.0, 1.0) - 0.5) * 2.0
			var top := lerpf(0.02, 1.0, pow(t, 1.25))
			for y in [-0.75, top]:
				var r: float = skin * (1.0 + (y + 0.75) * 0.14)
				st.set_normal(Vector3(cos(a), -0.12, sin(a)).normalized() * (1 if skin > 1.1 else -1))
				st.add_vertex(Vector3(cos(a + PI / 2) * r, y, sin(a + PI / 2) * r))
		for s in seg:
			var q: int = base + s * 2
			for k in [q, q + 1, q + 2, q + 2, q + 1, q + 3]: st.add_index(k)
	put(st.commit(), gold(), Vector3.ZERO, Vector3.ZERO, g)
	put(torus(1.14, 0.13), gold(), Vector3(0, -0.72, 0), Vector3.ZERO, g)
	put(cyl(1.08, 0.9), mat(RED, 0, 0.7), Vector3(0, -0.4, 0), Vector3.ZERO, g)
	for k in 5:
		var a := TAU * k / 5 + PI / 2
		put(ball(0.17), gold(), Vector3(cos(a) * 1.44, 1.1, sin(a) * 1.44), Vector3.ZERO, g)
	for k in 10:
		var a := TAU * (k + 0.5) / 10 + PI / 2
		put(ball(0.13), mat([RED, BLUE, GREEN][k % 3], 0, 0.1), Vector3(cos(a) * 1.2, -0.38, sin(a) * 1.2), Vector3.ZERO, g)


func _bolt() -> void:
	var p := PackedVector2Array([Vector2(0.35, 1.6), Vector2(-0.95, -0.2), Vector2(-0.1, -0.2), Vector2(-0.4, -1.6), Vector2(0.95, 0.35), Vector2(0.12, 0.35), Vector2(0.75, 1.6)])
	put(extrude(round_poly(p, 0.07), 0.62, 0.14), mat(YELLOW), Vector3.ZERO, Vector3(0, 6, -8))
	put(ball(0.16), mat(CORAL), Vector3(-1.3, 0.8, 0))
	put(ball(0.11), mat(SKY), Vector3(1.25, -0.85, 0.3))
	put(ball(0.09), mat(PINK), Vector3(1.2, 1.15, 0))


func _clock_face(g: Node3D, r: float, rim: Material) -> void:
	put(cyl(r, 0.55, 0.12), rim, Vector3.ZERO, Vector3(90, 0, 0), g)
	put(cyl(r * 0.8, 0.1, 0.03), mat(WHITE), Vector3(0, 0, 0.27), Vector3(90, 0, 0), g)
	for k in 12:
		var a := TAU * k / 12
		put(rbox(Vector3(0.06, 0.18 if k % 3 == 0 else 0.1, 0.05), 0.02), mat(INK), Vector3(sin(a), cos(a), 0) * r * 0.66 + Vector3(0, 0, 0.34), Vector3(0, 0, -rad_to_deg(a)), g)


func _stopwatch() -> void:
	var g := group(Vector3(0, -0.2, 0), Vector3(-6, -6, 8))
	_clock_face(g, 1.25, mat(CORAL))
	put(cyl(0.16, 0.4), mat(INK), Vector3(0, 1.4, 0), Vector3.ZERO, g)
	put(cyl(0.3, 0.26, 0.07), mat(AMBER), Vector3(0, 1.66, 0), Vector3.ZERO, g)
	put(cyl(0.18, 0.3, 0.05), mat(AMBER), Vector3(0.98, 1.05, 0), Vector3(0, 0, -43), g)
	put(rbox(Vector3(0.1, 0.8, 0.07), 0.04), mat(RED), Vector3(0.2, 0.28, 0.38), Vector3(0, 0, -35), g)
	put(ball(0.12), mat(INK), Vector3(0, 0, 0.38), Vector3.ZERO, g)


func _shield() -> void:
	var p := PackedVector2Array()
	for k in 25:
		var t := k / 24.0
		p.append(Vector2(1.2 * cos(t * PI / 2) , -1.55 * pow(sin(t * PI / 2), 1.0) + 0.1))
	for k in range(23, -1, -1): p.append(Vector2(-p[k].x, p[k].y))
	p.append_array([Vector2(-1.2, 1.1), Vector2(-0.6, 1.2), Vector2(0, 1.5), Vector2(0.6, 1.2), Vector2(1.2, 1.1)])
	p = round_poly(p, 0.08)
	var g := group(Vector3.ZERO, Vector3(0, 0, -4))
	put(extrude(p, 0.5, 0.16), mat(WHITE), Vector3.ZERO, Vector3.ZERO, g)
	var q := PackedVector2Array()
	for v in p: q.append(v * 0.82)
	put(extrude(q, 0.3, 0.1), mat(GREEN), Vector3(0, 0, 0.2), Vector3.ZERO, g)
	var ck := PackedVector2Array([Vector2(-0.6, 0.02), Vector2(-0.36, 0.26), Vector2(-0.12, 0.02), Vector2(0.42, 0.56), Vector2(0.66, 0.32), Vector2(-0.12, -0.46)])
	put(extrude(round_poly(ck, 0.05), 0.2, 0.07), mat(WHITE), Vector3(0, 0.02, 0.42), Vector3.ZERO, g)


func _cage() -> void:
	# Killer Sudoku: number blocks fenced in by a dashed cage with its sum.
	var g := group(Vector3(0, -0.45, 0), Vector3(0, -8, 0))
	put(rbox(Vector3(3.0, 0.24, 2.2), 0.11), mat(INK), Vector3(0, -0.62, 0), Vector3.ZERO, g)
	cube(4, VIOLET, Vector3(-0.62, 0.02, 0), 1.0, Vector3.ZERO, Color.WHITE, g)
	cube(8, PINK, Vector3(0.62, 0.02, 0), 1.0, Vector3(0, 6, 0), Color.WHITE, g)
	var m := mat(YELLOW)
	for k in 6:
		for z in [-0.92, 0.92]:
			put(rbox(Vector3(0.32, 0.2, 0.14), 0.06), m, Vector3(-1.2 + k * 0.48, -0.42, z), Vector3.ZERO, g)
	for k in 4:
		for x in [-1.34, 1.34]:
			put(rbox(Vector3(0.14, 0.2, 0.3), 0.06), m, Vector3(x, -0.42, -0.66 + k * 0.44), Vector3.ZERO, g)
	put(cyl(0.52, 0.22, 0.08), mat(YELLOW), Vector3(-1.0, 1.3, 0.3), Vector3(90, 0, 0), g)
	text("12", 0.5, mat(INK), Vector3(-1.0, 1.3, 0.42), Vector3.ZERO, g)


func _library() -> void:
	var g := group(Vector3(0, -0.15, 0), Vector3(0, -10, 0))
	var y := -1.0
	for b in [[BLUE, 2.5, 0.0, 0.5], [CORAL, 2.2, 7.0, 0.42], [GREEN, 2.35, -9.0, 0.46]]:
		var h: float = b[3]
		var s := Node3D.new()
		s.position = Vector3(0, y + h / 2, 0)
		s.rotation_degrees.y = b[2]
		g.add_child(s)
		put(rbox(Vector3(b[1] - 0.16, h - 0.14, 1.5), 0.04), mat(Color("fff6e0"), 0, 0.8), Vector3(0.03, 0, -0.03), Vector3.ZERO, s)
		for e in [-1, 1]: put(rbox(Vector3(b[1], 0.1, 1.66), 0.05), mat(b[0]), Vector3(0, e * (h / 2 - 0.05), 0), Vector3.ZERO, s)
		put(rbox(Vector3(b[1], h, 0.14), 0.06), mat(b[0]), Vector3(0, 0, 0.8), Vector3.ZERO, s)
		put(rbox(Vector3(0.5, h * 0.4, 0.04), 0.02), mat(YELLOW), Vector3(-0.5, 0, 0.88), Vector3.ZERO, s)
		y += h
	cube(9, AMBER, Vector3(0.15, y + 0.43, 0), 0.86, Vector3(0, 14, 0), Color.WHITE, g)


func _calendar() -> void:
	var g := group(Vector3(0, -0.05, 0), Vector3(-8, 0, 4))
	put(rbox(Vector3(2.5, 2.4, 0.42), 0.18), mat(WHITE), Vector3.ZERO, Vector3.ZERO, g)
	put(rbox(Vector3(2.54, 0.72, 0.48), 0.18), mat(RED), Vector3(0, 0.88, 0), Vector3.ZERO, g)
	for x in [-0.62, 0.62]:
		put(torus(0.2, 0.065), mat(INK, 0.4), Vector3(x, 1.22, 0), Vector3(0, 0, 90), g)
	for r in 3:
		for c in 4:
			var k := r * 4 + c
			var col: Color = Color("dce4f3")
			if k in [0, 1, 4]: col = GREEN
			if k == 6: col = AMBER
			put(rbox(Vector3(0.42, 0.36, 0.14), 0.06), mat(col), Vector3(-0.81 + c * 0.54, 0.24 - r * 0.47, 0.22), Vector3.ZERO, g)
	put(extrude(round_poly(star_poly(0.42), 0.03), 0.2, 0.06), gold(), Vector3(0.95, -0.85, 0.42), Vector3(0, 0, 12), g)


func _flame_poly(s: float) -> PackedVector2Array:
	var c := Curve2D.new()
	c.add_point(Vector2(0.12, 1.65) * s, Vector2.ZERO, Vector2(0.1, -0.55) * s)
	c.add_point(Vector2(1.08, -0.35) * s, Vector2(0.02, 0.62) * s, Vector2(0, -0.75) * s)
	c.add_point(Vector2(0, -1.45) * s, Vector2(0.62, 0) * s, Vector2(-0.62, 0) * s)
	c.add_point(Vector2(-1.08, -0.35) * s, Vector2(0, -0.75) * s, Vector2(0, 0.42) * s)
	c.add_point(Vector2(-0.55, 0.62) * s, Vector2(-0.28, -0.28) * s, Vector2(0.08, -0.3) * s)
	c.add_point(Vector2(-0.2, 0.3) * s, Vector2(-0.16, 0.0) * s, Vector2(0.28, 0.35) * s)
	return c.tessellate(5, 3)


func _flame() -> void:
	put(puff(round_poly(_flame_poly(1.0), 0.05), 0.8, 0.5), mat(CORAL), Vector3.ZERO)
	put(puff(round_poly(_flame_poly(0.64), 0.04), 0.6, 0.34), mat(AMBER), Vector3(0.02, -0.42, 0.28))
	put(puff(round_poly(_flame_poly(0.34), 0.02), 0.42, 0.2), mat(Color("fff0a8")), Vector3(0.03, -0.78, 0.5))


func _cup(g: Node3D) -> void:
	put(lathe([Vector2(0, -0.35), Vector2(0.35, -0.3), Vector2(0.75, 0.1), Vector2(0.92, 0.7), Vector2(0.96, 1.25), Vector2(1.02, 1.3), Vector2(0.96, 1.36), Vector2(0.86, 1.3), Vector2(0.82, 0.8), Vector2(0, 0.3)]), gold(), Vector3.ZERO, Vector3.ZERO, g)
	put(lathe([Vector2(0.14, -0.3), Vector2(0.12, -0.7), Vector2(0.3, -0.95), Vector2(0.62, -1.0), Vector2(0.62, -1.08), Vector2(0, -1.1)]), gold(), Vector3.ZERO, Vector3.ZERO, g)
	put(cyl(0.72, 0.42, 0.07), mat(INK), Vector3(0, -1.28, 0), Vector3.ZERO, g)
	for s in [-1, 1]:
		var pts := []
		for k in 17:
			var a := lerpf(-1.75, 1.75, k / 16.0)
			pts.append(Vector3(s * (0.84 + cos(a) * 0.52), 0.68 + sin(a) * 0.42, 0))
		tube(pts, 0.09, gold(), g)
	put(extrude(round_poly(star_poly(0.42), 0.03), 0.16, 0.05), mat(WHITE), Vector3(0, 0.72, 0.95), Vector3(8, 0, 0), g)


func _trophy() -> void:
	_cup(group(Vector3(0, 0.05, 0), Vector3(0, -22, 0)))


func _bulb() -> void:
	var g := group(Vector3(0, 0.1, 0), Vector3(0, 0, -10))
	put(lathe([Vector2(0, 1.45), Vector2(0.55, 1.35), Vector2(1.0, 0.95), Vector2(1.14, 0.4), Vector2(0.95, -0.15), Vector2(0.6, -0.55), Vector2(0.46, -0.85), Vector2(0, -0.87)]), mat(YELLOW, 0, 0.15), Vector3.ZERO, Vector3.ZERO, g)
	for k in 3: put(torus(0.4, 0.1), mat(Color("9aa8c4"), 0.6, 0.25), Vector3(0, -0.96 - k * 0.17, 0), Vector3.ZERO, g)
	put(cyl(0.4, 0.5), mat(Color("8492b0"), 0.6, 0.3), Vector3(0, -1.12, 0), Vector3.ZERO, g)
	put(ball(0.22), mat(INK), Vector3(0, -1.42, 0), Vector3.ZERO, g)
	put(extrude(round_poly(star_poly(0.42), 0.03), 0.16, 0.05), mat(WHITE), Vector3(-0.3, 0.42, 1.08), Vector3(0, -18, 10), g)


func _star() -> void:
	put(puff(round_poly(star_poly(1.6, 0.56), 0.12), 0.95, 0.62), gold(), Vector3(0, -0.1, 0), Vector3(0, 4, 6))


func _gift() -> void:
	var g := group(Vector3(0, -0.3, 0), Vector3(0, -8, 0))
	put(rbox(Vector3(2.0, 1.5, 2.0), 0.12), mat(PINK), Vector3(0, -0.4, 0), Vector3.ZERO, g)
	put(rbox(Vector3(2.24, 0.46, 2.24), 0.12), mat(PINK.lightened(0.18)), Vector3(0, 0.5, 0), Vector3.ZERO, g)
	put(rbox(Vector3(0.42, 1.92, 2.28), 0.05), mat(YELLOW), Vector3(0, -0.2, 0), Vector3.ZERO, g)
	put(rbox(Vector3(2.28, 1.92, 0.42), 0.05), mat(YELLOW), Vector3(0, -0.2, 0), Vector3.ZERO, g)
	for s in [-1, 1]:
		var pts := []
		for k in 25:
			var a := TAU * k / 24
			pts.append(Vector3(s * (0.42 - cos(a) * 0.42), 0.95 + sin(a) * 0.26 + (0.42 - cos(a) * 0.42) * 0.35, 0))
		tube(pts, 0.13, mat(YELLOW), g)
	put(ball(0.22), mat(AMBER), Vector3(0, 0.95, 0.04), Vector3.ZERO, g)


func _heart() -> void:
	var p := PackedVector2Array()
	for k in 80:
		var t := TAU * k / 80
		p.append(Vector2(16 * pow(sin(t), 3), 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) * 0.088)
	put(puff(round_poly(p, 0.05), 1.2, 0.75), mat(RED), Vector3(0, 0.15, 0), Vector3(0, 6, -6))


func _pencil() -> void:
	var g := group(Vector3.ZERO, Vector3(0, 0, -38))
	var hex := func(r: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		for k in 6: p.append(Vector2(cos(TAU * k / 6), sin(TAU * k / 6)) * r)
		return p
	put(extrude(round_poly(hex.call(0.44), 0.05), 2.0, 0.03), mat(AMBER), Vector3(0, 0.15, 0), Vector3(90, 0, 0), g)
	put(cyl(0.43, 0.3, 0.04), mat(Color("b7c2d8"), 0.6, 0.25), Vector3(0, 1.28, 0), Vector3.ZERO, g)
	put(cyl(0.42, 0.45, 0.14), mat(PINK), Vector3(0, 1.6, 0), Vector3.ZERO, g)
	put(lathe([Vector2(0.4, 0), Vector2(0.14, -0.68)]), mat(Color("ffe3b8"), 0, 0.7), Vector3(0, -0.84, 0), Vector3.ZERO, g)
	put(lathe([Vector2(0.15, 0), Vector2(0.03, -0.3), Vector2(0, -0.31)]), mat(INK), Vector3(0, -1.5, 0), Vector3.ZERO, g)


func _target() -> void:
	var g := group(Vector3.ZERO, Vector3(-4, 4, 0))
	for k in 5:
		put(cyl(1.45 - k * 0.29, 0.34 + k * 0.07, 0.05), mat(RED if k % 2 == 0 else WHITE), Vector3.ZERO, Vector3(90, 0, 0), g)
	var a := Vector3(0, 0, 0.3)
	var b := Vector3(-0.95, 0.85, 1.7)
	tube([a, b], 0.055, mat(INK), g)
	for t in 3:
		put(ball(0.15), mat(YELLOW), a.lerp(b, 0.86 + t * 0.07), Vector3.ZERO, g)


func _lock() -> void:
	var g := group(Vector3(0, -0.3, 0), Vector3(0, 0, -5))
	put(rbox(Vector3(2.0, 1.6, 0.9), 0.26), mat(AMBER), Vector3(0, -0.35, 0), Vector3.ZERO, g)
	var pts := [Vector3(-0.58, 0.3, 0)]
	for k in 13:
		var a := PI - PI * k / 12
		pts.append(Vector3(cos(a) * 0.58, 1.0 + sin(a) * 0.58, 0))
	pts.append(Vector3(0.58, 0.3, 0))
	tube(pts, 0.16, mat(Color("aebad2"), 0.6, 0.22), g)
	put(ball(0.2), mat(INK), Vector3(0, -0.2, 0.42), Vector3.ZERO, g)
	put(rbox(Vector3(0.16, 0.5, 0.12), 0.05), mat(INK), Vector3(0, -0.5, 0.45), Vector3.ZERO, g)


func _stack(n: int, c: Color) -> void:
	## Difficulty = height of the tower.
	var rows: Array = [[1], [2], [2, 1], [3, 1], [3, 2], [3, 2, 1]][n - 1]
	var s := 0.98
	var y := -rows.size() * s / 2 + s / 2
	var d := n
	for r in rows.size():
		for k in rows[r]:
			cube((d * 4) % 9 + 1, c.lightened(0.09 * r).darkened(0.07 * (k % 2)), Vector3((k - (rows[r] - 1) / 2.0) * (s + 0.05), y, 0), s, Vector3(0, (k * 7 + r * 11) % 13 - 6, 0))
			d += 1
		y += s


func _level1() -> void: _stack(1, GREEN)
func _level2() -> void: _stack(2, TEAL)
func _level3() -> void: _stack(3, BLUE)
func _level4() -> void: _stack(4, AMBER)
func _level5() -> void: _stack(5, RED)
func _level6() -> void: _stack(6, VIOLET)


const NINE := [[5, 3, 0, 0, 7, 0, 0, 0, 2], [6, 0, 0, 1, 9, 5, 0, 4, 0], [0, 9, 8, 0, 0, 0, 5, 6, 0], [8, 0, 0, 0, 6, 0, 0, 0, 3], [4, 0, 6, 8, 0, 3, 0, 0, 1],
	[7, 0, 0, 0, 2, 0, 8, 0, 6], [0, 6, 0, 0, 3, 0, 2, 8, 0], [0, 8, 0, 4, 1, 9, 0, 0, 5], [3, 0, 5, 0, 8, 0, 0, 7, 9]]


func _hero() -> void:
	var g := group(Vector3(0, -0.5, 0), Vector3(14, 12, -3))
	board(3, 3, 3, [[5, 3, 0], [0, 7, 2], [1, 0, 8]], 2.6, g, Color("1f3f9e"))
	cube(4, AMBER, Vector3(0.93, 0.95, -0.95), 0.86, Vector3(8, -14, 10), Color.WHITE, g)
	cube(9, RED, Vector3(-0.98, 0.78, 0.05), 0.72, Vector3(-4, 16, -8), Color.WHITE, g)
	cube(6, GREEN, Vector3(0.1, 1.72, -0.3), 0.6, Vector3(12, 24, -14), Color.WHITE, g)


func _world1() -> void:
	# Number Line: a little train of numbers.
	var g := group(Vector3(0, -0.25, 0), Vector3(0, 14, 0))
	for k in 3:
		cube(k + 1, [RED, AMBER, GREEN][k], Vector3(-1.25 + k * 0.98, 0.18, 0), 0.8, Vector3.ZERO, Color.WHITE, g)
		put(rbox(Vector3(0.88, 0.16, 0.86), 0.06), mat(INK), Vector3(-1.25 + k * 0.98, -0.3, 0), Vector3.ZERO, g)
		for x in [-0.24, 0.24]: put(cyl(0.18, 0.14), mat(YELLOW), Vector3(-1.25 + k * 0.98 + x, -0.45, 0.45), Vector3(90, 0, 0), g)
	put(rbox(Vector3(0.62, 1.15, 0.8), 0.12), mat(BLUE), Vector3(1.55, 0.35, 0), Vector3.ZERO, g)
	put(rbox(Vector3(0.36, 0.36, 0.1), 0.05), mat(Color("d8f1ff")), Vector3(1.55, 0.6, 0.38), Vector3.ZERO, g)
	put(cyl(0.34, 0.75, 0.08), mat(BLUE.lightened(0.15)), Vector3(2.05, 0.08, 0), Vector3(0, 0, 90), g)
	put(cyl(0.13, 0.5), mat(INK), Vector3(2.15, 0.6, 0), Vector3.ZERO, g)
	put(ball(0.17), mat(WHITE), Vector3(2.1, 1.1, 0), Vector3.ZERO, g)
	put(ball(0.24), mat(WHITE), Vector3(1.85, 1.42, 0), Vector3.ZERO, g)
	for x in [1.5, 2.1]: put(cyl(0.26, 0.16), mat(YELLOW), Vector3(x, -0.38, 0.42), Vector3(90, 0, 0), g)


func _world2() -> void:
	# Little Box: a toy box of blocks.
	var g := group(Vector3(0, -0.35, 0), Vector3(0, -6, 0))
	for z in [-0.95, 0.95]: put(rbox(Vector3(2.3, 1.1, 0.18), 0.08), mat(GREEN), Vector3(0, -0.4, z), Vector3.ZERO, g)
	for x in [-1.08, 1.08]: put(rbox(Vector3(0.18, 1.1, 2.0), 0.08), mat(GREEN.lightened(0.12)), Vector3(x, -0.4, 0), Vector3.ZERO, g)
	put(rbox(Vector3(2.1, 0.2, 1.9), 0.05), mat(GREEN.darkened(0.3)), Vector3(0, -0.8, 0), Vector3.ZERO, g)
	put(extrude(round_poly(star_poly(0.36), 0.03), 0.12, 0.04), mat(WHITE), Vector3(0, -0.4, 1.06), Vector3.ZERO, g)
	cube(1, RED, Vector3(-0.52, 0.25, 0.35), 0.82, Vector3(0, 10, 9), Color.WHITE, g)
	cube(2, AMBER, Vector3(0.5, 0.22, 0.4), 0.82, Vector3(4, -12, -7), Color.WHITE, g)
	cube(3, BLUE, Vector3(-0.42, 0.35, -0.5), 0.82, Vector3(0, -8, 4), Color.WHITE, g)
	cube(4, PINK, Vector3(0.3, 0.98, -0.25), 0.78, Vector3(6, 22, -10), Color.WHITE, g)


func _world3() -> void:
	var g := group(Vector3(0, -0.1, 0), Vector3(22, 12, -3))
	board(3, 3, 3, [[1, 2, 3], [3, 1, 2], [2, 3, 0]], 2.5, g, Color("c94b58"), [RED, AMBER, BLUE])
	cube(1, RED, Vector3(0.85, 0.95, 0.75), 0.74, Vector3(8, 14, -12), Color.WHITE, g)


func _world4() -> void:
	var g := group(Vector3(0, -0.1, 0), Vector3(22, 12, -3))
	board(4, 2, 2, [[1, 2, 3, 4], [3, 4, 0, 2], [2, 0, 4, 3], [4, 3, 2, 1]], 2.7, g, Color("1b7fb8"), [RED, AMBER, GREEN, BLUE])


func _world5() -> void:
	var g := group(Vector3(0, -0.1, 0), Vector3(22, 12, -3))
	board(6, 2, 3, [[1, 0, 3, 4, 5, 0], [4, 5, 6, 0, 2, 3], [0, 3, 1, 5, 6, 4], [5, 6, 0, 2, 3, 1], [3, 1, 2, 6, 0, 5], [6, 0, 5, 3, 1, 2]], 2.8, g, Color("c56a12"), [RED, AMBER, GREEN, BLUE, VIOLET, PINK])


func _world6() -> void:
	var g := group(Vector3(0, -0.1, 0), Vector3(22, 12, -3))
	board(9, 3, 3, NINE, 2.9, g, Color("5b3fc4"), CUBES)


func _world7() -> void:
	_cup(group(Vector3(0, 0.3, -0.2), Vector3(0, -22, 0), 0.92))
	cube(9, VIOLET, Vector3(-1.0, -0.86, 0.35), 0.68, Vector3(0, 16, 0))
	cube(7, TEAL, Vector3(0.98, -0.88, 0.35), 0.64, Vector3(0, -14, 0))
