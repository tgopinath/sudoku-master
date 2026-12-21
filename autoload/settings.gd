extends Node
## Player preferences, persisted in Store["settings"].

signal changed(key: String)

const DEFAULTS := {
	"appearance": "system",     # light | dark | system
	"accent": "blue",           # see ThemeManager.ACCENTS
	"sound": true,
	"haptics": true,
	"auto_check": true,         # flag wrong digits immediately (counts mistakes)
	"highlight_same": true,
	"highlight_area": true,     # row / column / box
	"auto_remove_notes": true,
	"show_timer": true,
	"left_handed": false,
	"keypad": "row",            # row | grid
	"font_scale": 1.0,          # 0.9 | 1.0 | 1.15 | 1.3
	"letters": false,
	"warmup": true,             # quick warm-up task before each new puzzle
	"avatar": "fox",            # see engine/profile.gd
	"avatar_at": 0,             # unix time the avatar was chosen (cloud-save merge)
}

const FONT_SCALES := [0.9, 1.0, 1.15, 1.3]
const FONT_SCALE_NAMES := ["Small", "Normal", "Large", "Extra large"]


func get_value(key: String):
	var s := Store.section("settings")
	return s.get(key, DEFAULTS.get(key))


func set_value(key: String, value) -> void:
	var s := Store.section("settings")
	if s.get(key) == value:
		return
	s[key] = value
	if key == "letters":
		Sudoku.letters = bool(value)
	Store.mark_dirty()
	changed.emit(key)


func toggle(key: String) -> void:
	set_value(key, not bool(get_value(key)))


func fs(px: float) -> int:
	## Scale a base font size by the accessibility font scale.
	return int(round(px * float(get_value("font_scale"))))
