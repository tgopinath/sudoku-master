extends RefCounted
## Language chooser sheet (Settings → Language). Each name is in its own script.


static func open() -> void:
	var grid := UI.grid(2, 14)
	var sheet_ref := [null]
	for l in Lang.LANGS:
		var code: String = l[0]
		var b := UI.button(l[1], "primary" if code == Lang.code else "secondary", 28)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 84
		b.pressed.connect(func():
			Sfx.play("tap")
			sheet_ref[0].close()
			Lang.pick(code))
		grid.add_child(b)
	sheet_ref[0] = Router.sheet("Language", grid)
