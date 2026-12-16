extends Control
## DEMO ad provider UI: full-screen "sponsored" card with a countdown.
## Rewarded: reward is granted only if the countdown completes.
## Replace with a real ad SDK in Monetization (see docs/MONETIZATION.md).

var _rewarded := false
var _cb: Callable
var _left := 5.0
var _count: Label
var _close: Button
var _done := false


func setup(rewarded: bool, cb: Callable, reward_text := "earn 1 hint") -> void:
	_rewarded = rewarded
	_cb = cb
	_left = 5.0 if rewarded else 3.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0d1220")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := UI.vbox(24)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.custom_minimum_size.x = 560
	var tag := Label.new()
	tag.text = "SPONSORED · DEMO AD"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_color_override("font_color", Color("8d97ab"))
	tag.add_theme_font_size_override("font_size", 22)
	col.add_child(tag)
	var art := UI.tex("grid", 200, "accent")
	art.modulate = Color("5b8cff")
	col.add_child(art)
	var h := Label.new()
	h.text = "Train your brain daily"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_override("font", Th.font_bold)
	h.add_theme_font_size_override("font_size", 40)
	h.add_theme_color_override("font_color", Color.WHITE)
	col.add_child(h)
	var s := Label.new()
	s.text = "This is a placeholder ad card shown by the offline demo provider." if not rewarded \
		else "Watch to the end to %s." % reward_text
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.add_theme_color_override("font_color", Color("b8c1d3"))
	s.add_theme_font_size_override("font_size", 26)
	col.add_child(s)
	_count = Label.new()
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_color_override("font_color", Color.WHITE)
	_count.add_theme_font_size_override("font_size", 28)
	col.add_child(_count)
	center.add_child(col)

	_close = Button.new()
	_close.text = "  ✕  "
	_close.flat = true
	_close.focus_mode = Control.FOCUS_NONE
	_close.add_theme_font_size_override("font_size", 34)
	_close.add_theme_color_override("font_color", Color.WHITE)
	_close.position = Vector2(24, 24 + Router.safe_insets().top)
	_close.custom_minimum_size = Vector2(88, 88)
	_close.pressed.connect(_on_close)
	add_child(_close)
	_update()


func _process(delta: float) -> void:
	if _left > 0:
		_left -= delta
		_update()


func _update() -> void:
	if _left > 0:
		_count.text = ("Reward in %d s" if _rewarded else "You can close in %d s") % ceili(_left)
		_close.modulate.a = 0.35 if _rewarded else 0.0
		_close.disabled = not _rewarded   # rewarded can be skipped (no reward)
	else:
		_count.text = "Reward earned! Tap ✕ to continue." if _rewarded else "Tap ✕ to continue."
		_close.modulate.a = 1.0
		_close.disabled = false


func _on_close() -> void:
	_finish(_left <= 0)


func on_back() -> bool:
	if _left <= 0 or _rewarded:
		_finish(_left <= 0)
	return true


func _finish(complete: bool) -> void:
	if _done:
		return
	_done = true
	queue_free()
	if _cb.is_valid():
		_cb.call(complete and _rewarded)
