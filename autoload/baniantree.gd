extends Node
## Baniantree account SDK bridge (web build only).
##
## On the web export the page loads https://games.baniantreee.com/sdk/baniantree.js
## (async, via the Web preset's head_include). This node talks to it through
## JavaScriptBridge: trophies, one best score (puzzles solved) and a small
## progress snapshot kept in the player's account. On desktop/Android, or when
## the script is missing/blocked/offline, everything here is a no-op.

const SAVE_DEBOUNCE := 1.5
const POLL_INTERVAL := 1.0
const POLL_TRIES := 20

const TROPHIES := [
	["first-solve", "First solve", "🧩"],
	["solve-beginner", "Beginner solved", "🌱"],
	["solve-easy", "Easy solved", "🙂"],
	["solve-medium", "Medium solved", "🧠"],
	["solve-hard", "Hard solved", "💪"],
	["solve-expert", "Expert solved", "🎯"],
	["solve-master", "Master solved", "👑"],
	["no-mistakes", "Flawless solve", "✨"],
	["no-hints", "Hint-free solve", "💡"],
	["daily-streak-3", "3-day daily streak", "🔥"],
	["daily-streak-7", "7-day daily streak", "📅"],
	["daily-streak-14", "14-day daily streak", "🗓️"],
	["daily-streak-30", "30-day daily streak", "🏆"],
	["killer-solve", "Killer Sudoku solved", "🧮"],
	["event-medal", "Seasonal event medal", "🏅"],
	["event-gold", "Seasonal event gold", "🥇"],
	["month-medal", "Monthly Daily medal", "📆"],
]

var _bt: JavaScriptObject = null
var _json: JavaScriptObject = null
var _callbacks: Array = []        # keep JS callbacks alive
var _embedded := false
var _loaded := false
var _sent_trophies := {}
var _last_score := -1
var _last_save := ""
var _tries := 0
var _poll_timer: Timer
var _save_timer: Timer


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DEBOUNCE
	_save_timer.timeout.connect(_push_save)
	add_child(_save_timer)
	_poll_timer = Timer.new()
	_poll_timer.wait_time = POLL_INTERVAL
	_poll_timer.timeout.connect(_try_connect)
	add_child(_poll_timer)
	_try_connect()
	if _bt == null:
		_poll_timer.start()


func _try_connect() -> void:
	_tries += 1
	_bt = JavaScriptBridge.get_interface("Baniantree")
	if _bt == null:
		if _tries >= POLL_TRIES and _poll_timer:
			_poll_timer.stop()
		return
	if _poll_timer:
		_poll_timer.stop()
	_json = JavaScriptBridge.get_interface("JSON")
	Store.saved.connect(_on_store_saved)
	_check_progress()
	var p = _bt.ready()
	if p != null:
		p.then(_cb(_on_ready))


func _cb(f: Callable) -> JavaScriptObject:
	var c := JavaScriptBridge.create_callback(f)
	_callbacks.append(c)
	return c


func _on_ready(args: Array) -> void:
	var r = args[0] if args.size() > 0 else null
	if r == null:
		return
	_embedded = bool(r.embedded)
	if not _embedded:
		return
	var p = _bt.load()
	if p != null:
		p.then(_cb(_on_load))


func _on_load(args: Array) -> void:
	var raw = args[0] if args.size() > 0 else null
	var snap = null
	if raw != null and _json != null:
		var text = _json.stringify(raw)
		if typeof(text) == TYPE_STRING:
			snap = JSON.parse_string(text)
	if typeof(snap) == TYPE_DICTIONARY:
		_merge(snap)
	_loaded = true
	_check_progress()
	_push_save()


func _on_store_saved() -> void:
	_check_progress()
	if _embedded and _loaded and _save_timer:
		_save_timer.start()


# ---------- trophies + score ----------

func _check_progress() -> void:
	if _bt == null:
		return
	var t := Stats.total()
	var earned := {
		"first-solve": int(t.won) > 0,
		"no-mistakes": int(t.perfect) > 0,
		"no-hints": int(t.no_hint) > 0,
	}
	for d in Stats.DIFFICULTIES:
		earned["solve-" + d] = int(Stats.of(d).won) > 0
	var best_daily := int(Stats.daily_meta().best_daily_streak)
	for n in [3, 7, 14, 30]:
		earned["daily-streak-%d" % n] = best_daily >= n
	earned["killer-solve"] = int(Stats.mode("killer").won) > 0
	var medals := Store.section("medals")
	for k in medals.keys():
		if String(k).begins_with("event:"):
			earned["event-medal"] = true
			if medals[k] == "gold":
				earned["event-gold"] = true
		elif String(k).begins_with("month:"):
			earned["month-medal"] = true
	for tr in TROPHIES:
		var id: String = tr[0]
		if earned.get(id, false) and not _sent_trophies.has(id):
			_sent_trophies[id] = true
			_bt.trophy(id, tr[1], tr[2])
	var solved := int(t.won)
	if solved > 0 and solved != _last_score:
		_last_score = solved
		_bt.score(solved)


# ---------- cloud save ----------

func _snapshot() -> Dictionary:
	var diffs := {}
	for d in Stats.DIFFICULTIES:
		var s := Stats.of(d)
		diffs[d] = {"played": int(s.played), "won": int(s.won), "perfect": int(s.perfect),
			"no_hint": int(s.no_hint), "best_streak": int(s.best_streak)}
	var stars := 0
	var daily := Store.section("daily")
	for k in daily.keys():
		if typeof(daily[k]) == TYPE_DICTIONARY:
			stars += int(daily[k].get("stars", 0))
	return {
		"v": 1,
		"diff": diffs,
		"daily_done": daily.size(),
		"stars": stars,
		"best_daily_streak": int(Stats.daily_meta().best_daily_streak),
		"avatar": String(Settings.get_value("avatar")),
		"avatar_at": int(Settings.get_value("avatar_at")),
		"medals": Store.section("medals").duplicate(),
	}


func _push_save() -> void:
	if _bt == null or not _embedded or not _loaded:
		return
	var text := JSON.stringify(_snapshot())
	if text == _last_save or text.length() > 8000 or _json == null:
		return
	_last_save = text
	_bt.save(_json.parse(text))


func _merge(snap: Dictionary) -> void:
	## Raise local counters to the cloud values; never lowers local progress.
	var changed := false
	var diffs = snap.get("diff", {})
	if typeof(diffs) == TYPE_DICTIONARY:
		for d in Stats.DIFFICULTIES:
			var remote = diffs.get(d, null)
			if typeof(remote) != TYPE_DICTIONARY:
				continue
			var s := Stats.of(d)
			for k in ["played", "won", "perfect", "no_hint", "best_streak"]:
				var v := int(remote.get(k, 0))
				if v > int(s[k]):
					s[k] = v
					changed = true
	var m := Stats.daily_meta()
	var bds := int(snap.get("best_daily_streak", 0))
	if bds > int(m.best_daily_streak):
		m.best_daily_streak = bds
		changed = true
	# Avatar: the newer choice wins (local or cloud).
	var av := Profile.merge(String(Settings.get_value("avatar")), int(Settings.get_value("avatar_at")),
		snap.get("avatar"), snap.get("avatar_at"))
	if av.changed:
		Settings.set_value("avatar", av.id)
		Settings.set_value("avatar_at", av.at)
		changed = true
	# Medals: keep the best of each.
	var remote_medals = snap.get("medals", {})
	if typeof(remote_medals) == TYPE_DICTIONARY:
		var local := Store.section("medals")
		for k in remote_medals.keys():
			if Seasons.award(local, String(k), String(remote_medals[k])):
				changed = true
	if changed:
		Store.mark_dirty()
		_refresh_ui()


func _refresh_ui() -> void:
	if Router.current_name in ["home", "stats", "achievements", "settings"] and Router.current:
		Router.replace(Router.current_name, Router.current.get_meta("params", {}))
