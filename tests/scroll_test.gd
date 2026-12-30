extends Node
## Drives real touch events through the app and checks scrolling.
##   godot --headless --path . res://tests/scroll_test.tscn

var bad := 0
var presses := 0

func ok(c: bool, n: String) -> void:
	print("  ok   " if c else "  FAIL ", n)
	if not c: bad += 1

func wait(n: int) -> void:
	for i in n: await get_tree().process_frame

func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = get_viewport().get_final_transform() * p
	e.pressed = down
	Input.parse_input_event(e)

func drag(from: Vector2, to: Vector2, frames := 10, hold := 0) -> void:
	touch(from, true)
	await wait(1)
	var last := from
	for i in range(1, frames + 1):
		var e := InputEventScreenDrag.new()
		var p := from.lerp(to, float(i) / frames)
		e.position = get_viewport().get_final_transform() * p
		e.relative = p - last
		last = p
		Input.parse_input_event(e)
		await wait(1)
	await wait(hold)
	touch(to, false)
	await wait(1)

func find(n: Node, f: Callable) -> Array:
	var out := []
	if f.call(n): out.append(n)
	for c in n.get_children(): out.append_array(find(c, f))
	return out

func scrollers() -> Array:
	return find(Router.current, func(n): return n is ScrollContainer)

func _ready() -> void:
	Engine.max_fps = 60
	Store.section("meta")["onboarded"] = true
	add_child(load("res://screens/main.tscn").instantiate())
	while Router.current_name != "home": await wait(5)
	for s in ["home", "kids", "daily", "stats", "settings", "achievements", "event", "store"]:
		Router.reset_to(s)
		await wait(40)
		var v: Array = scrollers().filter(func(n): return n.vertical_scroll_mode != 0)
		if v.is_empty() or v[0]._limit() <= 0:
			print("  --   ", s, ": fits on screen / no list")
			continue
		var sc = v[0]
		sc.scroll_vertical = 0
		await wait(2)
		var clicked := [0]
		var hits := find(sc, func(n): return n is BaseButton and n.is_visible_in_tree() and sc.get_global_rect().grow(-40).has_point(n.get_global_rect().get_center()))
		for b in hits: b.pressed.connect(func(): clicked[0] += 1)
		var c: Vector2 = hits[-1].get_global_rect().get_center() if hits else sc.get_global_rect().get_center()
		await drag(c, c - Vector2(0, 150), 10, 12)
		await wait(3)
		ok(sc.scroll_vertical > 0 and clicked[0] == 0 and Router.current_name == s, "%s: drag from %s scrolls to %d, no click" % [s, "a button" if hits else "content", sc.scroll_vertical])

	Router.reset_to("settings")
	await wait(40)
	var sc = scrollers()[0]
	var mid: Vector2 = sc.get_global_rect().get_center()
	await drag(mid, mid - Vector2(0, 220), 6)
	var a: float = sc._pos
	var steps := []
	var last := a
	while sc.is_processing():
		await wait(1)
		steps.append(sc._pos - last)
		last = sc._pos
	ok(last > a + 100, "flick coasts on: %.0f -> %.0f in %d frames" % [a, last, steps.size()])
	await drag(mid, mid + Vector2(0, 400), 6)
	await drag(mid, mid + Vector2(0, 400), 6)
	var low := 0.0
	while sc.is_processing():
		low = minf(low, sc._pos)
		await wait(1)
	ok(low < -5 and sc.scroll_vertical == 0 and is_zero_approx(sc.get_child(0).position.y), "bounces past the top (%.0f) and settles at 0" % low)

	var sw = find(sc, func(n): return n.get_script() == load("res://ui/switch.gd") and sc.get_global_rect().grow(-60).has_point(n.get_global_rect().get_center()))[0]
	var was: bool = sw.value
	var p: Vector2 = sw.get_global_rect().get_center()
	await drag(p, p - Vector2(0, 160), 8, 12)
	ok(sw.value == was, "scrolling from a switch doesn't flip it")
	while sc.is_processing(): await wait(1)
	p = sw.get_global_rect().get_center()
	touch(p, true); await wait(2); touch(p, false); await wait(2)
	ok(is_instance_valid(sw) and sw.value != was, "tapping a switch flips it once")
	touch(p, true); await wait(2); touch(p, false); await wait(2)

	Router.reset_to("stats")
	await wait(40)
	var h = scrollers().filter(func(n): return n.vertical_scroll_mode == 0)[0]
	var vs = scrollers().filter(func(n): return n.vertical_scroll_mode != 0)[0]
	p = h.get_global_rect().get_center()
	await drag(p, p - Vector2(120, 6), 8, 12)
	ok(h.scroll_horizontal > 0 and vs.scroll_vertical == 0, "chips scroll sideways only (%d)" % h.scroll_horizontal)
	var tab: BaseButton = find(Router.current, func(n): return n is Button and n.text == "Settings")[0]
	p = tab.get_global_rect().get_center()
	touch(p, true); await wait(2); touch(p, false); await wait(30)
	ok(Router.current_name == "settings", "buttons still tap")
	print("failures: ", bad)
	get_tree().quit(bad)
