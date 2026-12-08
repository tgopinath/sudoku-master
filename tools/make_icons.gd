extends SceneTree
## Renders the SVG app icon to the PNG sizes Android needs.
##   godot --headless --path . --script tools/make_icons.gd

func _init() -> void:
	var jobs := [
		["res://assets/icon.svg", 192, "res://assets/android/icon_192.png"],
		["res://assets/icon.svg", 512, "res://assets/android/icon_512.png"],
		["res://assets/icon_foreground.svg", 432, "res://assets/android/icon_foreground_432.png"],
		["res://assets/icon_background.svg", 432, "res://assets/android/icon_background_432.png"],
	]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/android"))
	for j in jobs:
		var svg := FileAccess.get_file_as_string(j[0])
		var img := Image.new()
		var native := 512.0 if j[0].ends_with("icon.svg") else 432.0
		img.load_svg_from_string(svg, j[1] / native)
		img.save_png(j[2])
		print("wrote ", j[2], " ", img.get_size())
	quit()
