extends Node
## Colour palette + typography. Every screen reads colours from `c` so a
## theme change only needs a screen rebuild (emitted via `theme_changed`).

signal theme_changed

const ACCENTS := {
	"blue":   {"name": "Ocean",    "color": Color("2f6fe4"), "premium": false},
	"mint":   {"name": "Mint",     "color": Color("14a37f"), "premium": false},
	"coral":  {"name": "Coral",    "color": Color("e5674b"), "premium": true},
	"violet": {"name": "Violet",   "color": Color("7b5cd6"), "premium": true},
	"amber":  {"name": "Amber",    "color": Color("d98a0b"), "premium": true},
}
const ACCENT_ORDER := ["blue", "mint", "coral", "violet", "amber"]

var c: Dictionary = {}          # resolved palette
var dark := false
var font: Font                   # regular UI font
var font_bold: Font
var font_digits: Font            # board / keypad digits


func _ready() -> void:
	_build_fonts()
	refresh()
	Settings.changed.connect(_on_setting)
	Lang.changed.connect(func(_c): theme_changed.emit())


func _on_setting(key: String) -> void:
	if key in ["appearance", "accent", "font_scale"]:
		refresh()
		theme_changed.emit()


func _build_fonts() -> void:
	# System fonts keep the APK small and look native (Roboto on Android).
	var names := PackedStringArray(["Roboto", "Inter", "SF Pro Text", "Helvetica Neue", "Arial", "sans-serif"])
	var reg := SystemFont.new()
	reg.font_names = names
	reg.font_weight = 400
	reg.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	reg.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font = reg
	var bold := SystemFont.new()
	bold.font_names = names
	bold.font_weight = 700
	font_bold = bold
	var dig := SystemFont.new()
	dig.font_names = names
	dig.font_weight = 500
	font_digits = dig
	Lang.hook(font)
	Lang.hook(font_bold, 0.5)
	Lang.hook(font_digits)


func accent_color() -> Color:
	var key := String(Settings.get_value("accent"))
	if not ACCENTS.has(key) or (ACCENTS[key].premium and not Monetization.is_premium()):
		key = "blue"
	return ACCENTS[key].color


func refresh() -> void:
	var mode := String(Settings.get_value("appearance"))
	dark = mode == "dark"
	if mode == "system" and DisplayServer.is_dark_mode_supported():
		dark = DisplayServer.is_dark_mode()
	var a := accent_color()
	if dark:
		var bg := Color("11141b")
		c = {
			"bg": bg, "surface": Color("1a1f2b"), "surface2": Color("232a39"),
			"text": Color("e8ecf4"), "muted": Color("8d97ab"), "faint": Color("586277"),
			"line": Color("343c4f"), "line_bold": Color("9aa5bb"),
			"given": Color("e8ecf4"), "user": a.lightened(0.35),
			"notes": Color("9aa5bb"),
			"select": bg.lerp(a, 0.55), "area": bg.lerp(a, 0.14), "same": bg.lerp(a, 0.32),
			"error": Color("ff6b6b"), "error_bg": Color("3a1f24"),
			"accent": a, "accent_text": Color.WHITE, "success": Color("3ccf91"),
			"gold": Color("f2b631"), "shadow": Color(0, 0, 0, 0.35),
			"board": Color("161b25"), "board_shadow": Color(0, 0, 0, 0.45),
		}
	else:
		var bg := Color("ffffff")
		c = {
			"bg": bg, "surface": Color("f4f6fa"), "surface2": Color("e9edf4"),
			"text": Color("1d2433"), "muted": Color("6a7385"), "faint": Color("a7afbe"),
			"line": Color("cfd6e2"), "line_bold": Color("2b3345"),
			"given": Color("1d2433"), "user": a.darkened(0.12),
			"notes": Color("5d6679"),
			"select": bg.lerp(a, 0.32), "area": bg.lerp(a, 0.08), "same": bg.lerp(a, 0.2),
			"error": Color("e5484d"), "error_bg": Color("fde9e9"),
			"accent": a, "accent_text": Color.WHITE, "success": Color("1f9d6a"),
			"gold": Color("e0a21b"), "shadow": Color(0.1, 0.15, 0.3, 0.10),
			"board": Color("ffffff"), "board_shadow": Color(0.1, 0.15, 0.35, 0.13),
		}
	RenderingServer.set_default_clear_color(c.bg)


# ---------- StyleBox helpers ----------

func box(color: Color, radius := 16, border := 0, border_color := Color.TRANSPARENT, shadow := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = border_color
	if shadow:
		s.shadow_color = c.shadow
		s.shadow_size = 10
		s.shadow_offset = Vector2(0, 3)
	return s


func pad(s: StyleBox, h: float, v: float) -> StyleBox:
	s.content_margin_left = h
	s.content_margin_right = h
	s.content_margin_top = v
	s.content_margin_bottom = v
	return s
