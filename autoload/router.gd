extends Node
## Screen navigation, overlays (dialogs/sheets/ads), toasts, and the
## Android back button. Screens are scenes in res://screens/<name>.tscn.
##
## A screen may implement:
##   setup(params: Dictionary)   — called before it enters the tree
##   on_back() -> bool           — return true if it handled Back itself

signal screen_changed(name: String)

var _root: Control
var _screen_layer: Control
var _overlay_layer: Control
var _toast_layer: Control
var _stack: Array = []          # [{name, params}]
var current: Control
var current_name := ""
var _overlays: Array[Control] = []


func attach(root: Control, screens: Control, overlays: Control, toasts: Control) -> void:
	_root = root
	_screen_layer = screens
	_overlay_layer = overlays
	_toast_layer = toasts


func go(name: String, params := {}, push := true) -> void:
	if push and current_name != "":
		_stack.append({"name": current_name, "params": current.get_meta("params", {}) if current else {}})
	_show(name, params, 1)


func replace(name: String, params := {}) -> void:
	_show(name, params, 1)


func reset_to(name: String, params := {}) -> void:
	_stack.clear()
	_show(name, params, 0)


func back() -> void:
	if _stack.is_empty():
		if current_name != "home":
			_show("home", {}, -1)
		else:
			get_tree().quit()
		return
	var prev: Dictionary = _stack.pop_back()
	_show(prev.name, prev.params, -1)


func _show(name: String, params: Dictionary, dir: int) -> void:
	var scene: PackedScene = load("res://screens/%s.tscn" % name)
	var node: Control = scene.instantiate()
	node.set_meta("params", params)
	if node.has_method("setup"):
		node.setup(params)
	var old := current
	current = node
	current_name = name
	_screen_layer.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if old:
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		node.modulate.a = 0.0
		node.position.x = 40.0 * dir
		t.tween_property(node, "modulate:a", 1.0, 0.18)
		t.tween_property(node, "position:x", 0.0, 0.22)
		t.tween_property(old, "modulate:a", 0.0, 0.12)
		t.chain().tween_callback(old.queue_free)
	screen_changed.emit(name)


func rebuild_current() -> void:
	## Re-create the current screen (used after theme / font-scale changes).
	if current_name == "":
		return
	var params: Dictionary = current.get_meta("params", {})
	current.queue_free()
	current = null
	var name := current_name
	current_name = ""
	var keep := _stack.duplicate()
	_show(name, params, 0)
	_stack = keep


# ---------- Overlays ----------

func show_overlay(node: Control) -> void:
	_overlay_layer.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlays.append(node)
	node.tree_exited.connect(func(): _overlays.erase(node))


func has_overlay() -> bool:
	return not _overlays.is_empty()


func close_top_overlay() -> bool:
	if _overlays.is_empty():
		return false
	var top: Control = _overlays.back()
	if top.has_method("on_back"):
		return top.on_back()
	top.queue_free()
	return true


func confirm(title: String, body: String, yes: String, no: String, cb: Callable) -> void:
	var d := preload("res://ui/dialog.gd").new()
	d.setup(title, body, yes, no, cb)
	show_overlay(d)


func sheet(title: String, content: Control) -> Control:
	var s := preload("res://ui/sheet.gd").new()
	s.setup(title, content)
	show_overlay(s)
	return s


func toast(text: String, seconds := 2.2) -> void:
	if _toast_layer == null:
		return
	var t := preload("res://ui/toast.gd").new()
	t.setup(text, seconds)
	_toast_layer.add_child(t)


# ---------- Safe area ----------

func safe_insets() -> Dictionary:
	## Top/bottom insets in viewport units (status bar, notch, home indicator).
	var out := {"top": 0.0, "bottom": 0.0}
	if _root == null:
		return out
	if OS.has_feature("web"):
		return _web_insets()
	if not OS.has_feature("mobile"):
		return out
	var screen := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	var vp := _root.get_viewport_rect().size
	if screen.y <= 0:
		return out
	var k := vp.y / float(screen.y)
	out.top = maxf(0.0, safe.position.y * k)
	out.bottom = maxf(0.0, (screen.y - safe.end.y) * k)
	return out


const _SAFE_JS := """(function(){
var d=document.getElementById('sm-safe');
if(!d){d=document.createElement('div');d.id='sm-safe';
d.style.cssText='position:fixed;left:0;top:0;width:0;height:0;visibility:hidden;pointer-events:none;padding-top:env(safe-area-inset-top);padding-bottom:env(safe-area-inset-bottom)';
document.body.appendChild(d);}
var s=getComputedStyle(d),t=parseFloat(s.paddingTop)||0,b=parseFloat(s.paddingBottom)||0;
var shell=window.KolamShell&&window.KolamShell.platform==='ios';
if(shell&&t<1){var tall=Math.max(screen.width,screen.height)>=812;t=tall?50:20;if(b<1&&tall)b=34;}
return t+','+b+','+(window.innerHeight||0);})()"""


func _web_insets() -> Dictionary:
	## Web build: read CSS env(safe-area-inset-*) (the page uses viewport-fit=cover,
	## so in the iPhone app it draws under the status bar) and convert CSS px to
	## viewport units. Inside the iOS shell, falls back to typical iPhone insets
	## if WebKit reports none.
	var out := {"top": 0.0, "bottom": 0.0}
	var r = JavaScriptBridge.eval(_SAFE_JS, true)
	if typeof(r) != TYPE_STRING:
		return out
	var parts := (r as String).split(",")
	if parts.size() < 3 or float(parts[2]) <= 0.0:
		return out
	var k := _root.get_viewport_rect().size.y / float(parts[2])
	out.top = maxf(0.0, float(parts[0]) * k)
	out.bottom = maxf(0.0, float(parts[1]) * k)
	return out


# ---------- Android back / lifecycle ----------

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Store.flush()
		get_tree().quit()


var _last_back_ms := -1000


func handle_back() -> void:
	# Android can deliver one Back press to the tree more than once (window +
	# tree propagation). Handle it once, or Back from a game would quit the app.
	var now := Time.get_ticks_msec()
	if now - _last_back_ms < 300:
		return
	_last_back_ms = now
	if close_top_overlay():
		return
	if current and current.has_method("on_back") and current.on_back():
		return
	back()
