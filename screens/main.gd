extends Control
## App shell: screen layer + overlay layer + toast layer.

func _ready() -> void:
	var screens := Control.new()
	screens.name = "Screens"
	screens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screens)

	var overlay_canvas := CanvasLayer.new()
	overlay_canvas.layer = 10
	add_child(overlay_canvas)
	var overlays := Control.new()
	overlays.name = "Overlays"
	overlays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_canvas.add_child(overlays)

	var toast_canvas := CanvasLayer.new()
	toast_canvas.layer = 20
	add_child(toast_canvas)
	var toasts := Control.new()
	toasts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_canvas.add_child(toasts)

	Router.attach(self, screens, overlays, toasts)
	Th.theme_changed.connect(Router.rebuild_current)
	get_window().focus_entered.connect(_on_focus)
	Router.reset_to("splash")
	if OS.get_environment("SM_SHOT") != "":
		_dev_screenshot(OS.get_environment("SM_SHOT"))


func _dev_screenshot(spec: String) -> void:
	## Dev-only: SM_SHOT="screen[:param=value];out.png" renders a screen and
	## saves a PNG, then quits. Used for automated visual checks.
	var parts := spec.split(";")
	Store.section("meta")["onboarded"] = OS.get_environment("SM_ONBOARD") == ""
	for kv in OS.get_environment("SM_SETTINGS").split(",", false):
		var p := kv.split("=")
		var v = p[1]
		if v == "true" or v == "false":
			v = v == "true"
		elif v.is_valid_float():
			v = float(v)
		Settings.set_value(p[0], v)
	while Router.current_name != "home":
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.5).timeout
	var target := parts[0].split(":")
	var params := {}
	for kv in target.slice(1):
		var p := kv.split("=")
		params[p[0]] = p[1]
	if target[0] != "splash":
		Router.reset_to(target[0], params)
	if OS.get_environment("SM_SCRIPT") != "":
		await get_tree().create_timer(0.6).timeout
		var expr := Expression.new()
		for line in OS.get_environment("SM_SCRIPT").split("|"):
			if expr.parse(line, ["M", "S", "R"]) == OK:
				expr.execute([Monetization, Settings, Router], Router.current)
			await get_tree().create_timer(0.35).timeout
	await get_tree().create_timer(float(OS.get_environment("SM_WAIT")) if OS.get_environment("SM_WAIT") != "" else 1.0).timeout
	for o in load("res://ui/dev_overflow.gd").scan(self, get_viewport_rect().size.x):
		print("OVERFLOW ", parts[0], ": ", o)
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(parts[1])
	get_tree().quit()


func _on_focus() -> void:
	# Follow the OS dark-mode switch when appearance = system.
	if Settings.get_value("appearance") == "system":
		var was := Th.dark
		Th.refresh()
		if was != Th.dark:
			Th.theme_changed.emit()
