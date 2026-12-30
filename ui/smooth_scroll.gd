extends ScrollContainer
## Touch scrolling that feels native: follows the finger 1:1, coasts with iOS-style
## deceleration and rubber-bands at the ends. It listens in _input, so a drag that starts
## on a card or button scrolls too (Godot's own handling never sees those drags).

const SLOP := 14.0              # viewport units before a touch counts as a scroll
const DECAY := 2.0              # velocity falls as e^(-DECAY * seconds); 0.998 per ms on iOS
const SPRING := 13.0            # bounce-back stiffness (critically damped)
const RUBBER := 0.55
const STOP_SPEED := 14.0
const MAX_SPEED := 9000.0
const MAX_BOUNCE_SPEED := 3500.0

enum { IDLE, PENDING, DRAG, COAST }

var _state := IDLE
var _finger := -1
var _down := Vector2.ZERO
var _grab := 0.0                # finger position + unbanded scroll position at drag start
var _pos := 0.0                 # sub-pixel scroll position; may run past the ends
var _vel := 0.0
var _samples: Array[Vector2] = []   # (seconds, finger position along the axis)


func _ready() -> void:
	set_process(false)


func _axis() -> int:
	return 0 if vertical_scroll_mode == SCROLL_MODE_DISABLED else 1


func _limit() -> float:
	var bar: ScrollBar = get_v_scroll_bar() if _axis() == 1 else get_h_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)


func _gui_input(e: InputEvent) -> void:
	# Keep ScrollContainer's built-in drag out of the way; the mouse wheel still uses it.
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		accept_event()


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _finger == -1:
			_touch_down(e)
		elif not e.pressed and e.index == _finger:
			_touch_up(e.canceled)
	elif e is InputEventScreenDrag and e.index == _finger:
		_touch_move(e.position)


func _touch_down(e: InputEventScreenTouch) -> void:
	if not is_visible_in_tree() or Router.has_overlay() or _limit() <= 0.0:
		return
	if not get_global_rect().has_point(e.position):
		return
	_finger = e.index
	_down = e.position
	_samples.clear()
	if _state == COAST:
		_begin_drag(e.position)   # catching a moving list stops it and is never a tap
	else:
		_state = PENDING


func _touch_move(p: Vector2) -> void:
	if _state == PENDING:
		var d := p - _down
		if d.length() < SLOP:
			return
		if absf(d[_axis()]) < absf(d[1 - _axis()]):
			_finger = -1          # the other direction: not ours
			_state = IDLE
			return
		_pos = float(scroll_vertical if _axis() == 1 else scroll_horizontal)
		_begin_drag(p)
	if _state != DRAG:
		return
	var at := p[_axis()]
	_samples.append(Vector2(Time.get_ticks_usec() / 1e6, at))
	if _samples.size() > 12:
		_samples.pop_front()
	_pos = _band(_grab - at)


func _begin_drag(p: Vector2) -> void:
	_state = DRAG
	_vel = 0.0
	_grab = _unband(_pos) + p[_axis()]
	_samples.append(Vector2(Time.get_ticks_usec() / 1e6, p[_axis()]))
	set_process(true)
	# Buttons drop their pending press. Deferred, because with a real mouse the press
	# reaches the button after this event.
	propagate_notification.call_deferred(NOTIFICATION_SCROLL_BEGIN)


func _touch_up(canceled: bool) -> void:
	_finger = -1
	if _state != DRAG:
		_state = IDLE
		return
	_vel = 0.0 if canceled else _release_speed()
	_state = COAST


func _release_speed() -> float:
	var now := Time.get_ticks_usec() / 1e6
	while _samples.size() > 1 and now - _samples[0].x > 0.1:
		_samples.pop_front()
	if _samples.size() < 2:
		return 0.0                # the finger rested before lifting
	var a := _samples[0]
	var b: Vector2 = _samples.back()
	return clampf(-(b.y - a.y) / maxf(b.x - a.x, 0.008), -MAX_SPEED, MAX_SPEED)


func _process(delta: float) -> void:
	if _state == COAST:
		_coast(minf(delta, 0.05))
	_apply()
	if _state == IDLE:
		set_process(false)


func _coast(dt: float) -> void:
	var edge := clampf(_pos, 0.0, _limit())
	if _pos != edge:
		_vel = clampf(_vel, -MAX_BOUNCE_SPEED, MAX_BOUNCE_SPEED)
		var x := _pos - edge
		var c := _vel + SPRING * x
		var k := exp(-SPRING * dt)
		var nx := (x + c * dt) * k
		_vel = (_vel - SPRING * c * dt) * k
		_pos = edge + nx
		if absf(nx) < 0.5 and absf(_vel) < STOP_SPEED or nx * x < 0.0:
			_pos = edge
			_vel = 0.0
			_state = IDLE
		return
	var k := exp(-DECAY * dt)
	_pos += _vel * (1.0 - k) / DECAY
	_vel *= k
	if absf(_vel) < STOP_SPEED and _pos == clampf(_pos, 0.0, _limit()):
		_pos = roundf(_pos)
		_state = IDLE


func _apply() -> void:
	var v := int(roundf(clampf(_pos, 0.0, _limit())))
	if _axis() == 1:
		scroll_vertical = v
	else:
		scroll_horizontal = v
	_place()


func _place() -> void:
	## Move the content to the exact sub-pixel position (scroll values are whole numbers).
	for c in get_children():
		if c is Control:
			c.position[_axis()] = -_pos


func _notification(what: int) -> void:
	# The container re-sorts after every scroll change and would round the position again.
	if what == NOTIFICATION_SORT_CHILDREN and is_processing():
		_place()


func _band(raw: float) -> float:
	var edge := clampf(raw, 0.0, _limit())
	var over := absf(raw - edge)
	var d := maxf(size[_axis()], 1.0)
	return edge + signf(raw - edge) * (1.0 - 1.0 / (over * RUBBER / d + 1.0)) * d


func _unband(pos: float) -> float:
	var edge := clampf(pos, 0.0, _limit())
	var d := maxf(size[_axis()], 1.0)
	var over := minf(absf(pos - edge), d * 0.95)
	return edge + signf(pos - edge) * (1.0 / (1.0 - over / d) - 1.0) * d / RUBBER
