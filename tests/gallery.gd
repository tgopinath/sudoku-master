extends Node
## Saves every screen side by side in one picture, for design review.
##   GALLERY="out.png;home,kids,home@900,..." GALLERY_SET="appearance=dark" godot --path . res://tests/gallery.tscn
## name@N scrolls down N units; name!method calls a screen method first (e.g. a sheet).

func wait(n: int) -> void:
	for i in n: await get_tree().process_frame

func _ready() -> void:
	var spec := OS.get_environment("GALLERY").split(";")
	for kv in OS.get_environment("GALLERY_SET").split(",", false):
		var p := kv.split("=")
		Settings.set_value(p[0], float(p[1]) if p[1].is_valid_float() else p[1])
	Store.section("meta")["onboarded"] = true
	if OS.get_environment("GALLERY_FULL") != "": _fill()
	add_child(load("res://screens/main.tscn").instantiate())
	while Router.current_name != "home": await wait(5)
	var shots: Array[Image] = []
	for item in spec[1].split(","):
		var call := item.split("!")
		var at := call[0].split("@")
		var par := at[0].split(":")
		var params := {}
		for kv in par.slice(1):
			var p := kv.split("=")
			params[p[0]] = p[1]
		Router.reset_to(par[0], params)
		await wait(35)
		if at.size() > 1:
			for sc in Router.current.find_children("*", "ScrollContainer", true, false):
				if sc.vertical_scroll_mode != 0: sc.scroll_vertical = int(at[1])
		if call.size() > 1:
			var m := call[1].split("~")
			Router.current.callv(m[0], Array(m.slice(1)).map(func(x): return x == "true" if x in ["true", "false"] else x))
			await wait(30)
		for o in load("res://ui/dev_overflow.gd").scan(self, get_viewport().get_visible_rect().size.x):
			print("OVERFLOW ", item, ": ", o)
		await wait(20)
		RenderingServer.force_draw(false)   # a covered window stops drawing by itself
		shots.append(get_viewport().get_texture().get_image())
		while Router.close_top_overlay(): await wait(25)
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var out := Image.create(w * shots.size() + 12 * (shots.size() - 1), h, false, shots[0].get_format())
	out.fill(Color.MAGENTA)
	for k in shots.size():
		out.blit_rect(shots[k], Rect2i(0, 0, w, h), Vector2i(k * (w + 12), 0))
	out.save_png(spec[0])
	get_tree().quit()


func _fill() -> void:
	## Sample progress, so screens can be judged in use as well as empty.
	var today := DateUtil.today()
	for k in 6:
		Store.section("daily")[DateUtil.add_days(today, -k - 1)] = {"time": 312 + k * 20, "mistakes": k % 3, "stars": 3 - k % 3, "solved_on": DateUtil.add_days(today, -k - 1)}
	Stats.daily_meta().merge({"daily_streak": 6, "best_daily_streak": 6, "last_daily": DateUtil.add_days(today, -1)}, true)
	for k in 34:
		var d: String = Stats.DIFFICULTIES[[0, 1, 1, 2, 2, 2, 3, 3, 4, 5][k % 10]]
		Stats.record_start(d, "classic")
		if k % 5 == 4: Stats.record_loss(d, "classic", 5)
		else: Stats.record_win(d, "classic", 240 + k * 17, k % 3, k % 2, true)
	for id in ["first_win", "win_easy", "win_medium", "flawless", "daily_1", "speed_easy", "wins_10"]: Achievements.unlock(id)
	var ev := Seasons.active(today)
	if not ev.is_empty(): Store.section("events")[ev.key] = {"0": {"time": 305, "mistakes": 0}, "1": {"time": 288, "mistakes": 1}, "2": {"time": 410, "mistakes": 0}, "3": {"time": 505, "mistakes": 0}}
	KidsLevels._save().stars_v2 = {"0": 3, "1": 3, "2": 2, "3": 3, "4": 2, "5": 3}
	var pz := PuzzleBank.random_puzzle("hard")
	var g := GameSession.create(pz.puzzle, pz.solution, "hard", "classic")
	for i in 40:
		if g.values[i] == 0: g.input(i, g.solution[i], false)
	g.elapsed = 754
	Store.set_section("current_game", g.to_dict())
