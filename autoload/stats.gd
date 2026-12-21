extends Node
## Lifetime statistics, per difficulty and per mode, plus the daily streak.

const DIFFICULTIES := ["beginner", "easy", "medium", "hard", "expert", "master"]
const DIFF_NAMES := {
	"beginner": "Beginner", "easy": "Easy", "medium": "Medium",
	"hard": "Hard", "expert": "Expert", "master": "Master",
}
const MODES := ["classic", "daily", "quick", "time_attack", "mistake_free", "weekly", "killer", "event"]
const MODE_NAMES := {
	"classic": "Classic", "daily": "Daily Sudoku", "quick": "Quick Challenge",
	"time_attack": "Time Attack", "mistake_free": "Mistake-free", "weekly": "Weekly Challenge",
	"killer": "Killer Sudoku", "event": "Seasonal Event", "shared": "Friend's puzzle",
}
const DAILY_STREAK_REWARDS := {3: 1, 7: 3, 14: 5, 30: 10}   # streak -> bonus hints


func _blank() -> Dictionary:
	return {"played": 0, "won": 0, "lost": 0, "best_time": 0, "total_time": 0,
		"cur_streak": 0, "best_streak": 0, "perfect": 0, "mistakes": 0, "hints": 0, "no_hint": 0}


func of(diff: String) -> Dictionary:
	var s := Store.section("stats")
	if not s.has(diff):
		s[diff] = _blank()
	var d: Dictionary = s[diff]
	for k in _blank().keys():
		if not d.has(k):
			d[k] = 0
	return d


func mode(m: String) -> Dictionary:
	var s := Store.section("stats")
	if not s.has("_modes"):
		s["_modes"] = {}
	if not s["_modes"].has(m):
		s["_modes"][m] = {"played": 0, "won": 0, "best_time": 0}
	return s["_modes"][m]


func total() -> Dictionary:
	var t := _blank()
	for d in DIFFICULTIES:
		var s := of(d)
		for k in ["played", "won", "lost", "total_time", "perfect", "mistakes", "hints", "no_hint"]:
			t[k] += int(s[k])
		t.best_streak = maxi(t.best_streak, int(s.best_streak))
		t.cur_streak = maxi(t.cur_streak, int(s.cur_streak))
	return t


func record_start(diff: String, m: String) -> void:
	of(diff).played += 1
	mode(m).played += 1
	Store.mark_dirty()


func record_win(diff: String, m: String, seconds: int, mistakes: int, hints: int, count_best := true) -> void:
	## count_best = false for Killer puzzles, so their times don't mix with
	## classic best times for the same difficulty (their mode keeps its own).
	var s := of(diff)
	s.won += 1
	s.total_time += seconds
	if count_best and (s.best_time == 0 or seconds < s.best_time):
		s.best_time = seconds
	s.cur_streak += 1
	s.best_streak = maxi(s.best_streak, s.cur_streak)
	s.mistakes += mistakes
	s.hints += hints
	if mistakes == 0:
		s.perfect += 1
	if hints == 0:
		s.no_hint += 1
	var md := mode(m)
	md.won += 1
	if md.best_time == 0 or seconds < md.best_time:
		md.best_time = seconds
	Store.mark_dirty()


func record_loss(diff: String, m: String, mistakes: int) -> void:
	var s := of(diff)
	s.lost += 1
	s.cur_streak = 0
	s.mistakes += mistakes
	Store.mark_dirty()


func avg_time(diff: String) -> int:
	var s := of(diff)
	return int(s.total_time / s.won) if s.won > 0 else 0


func win_rate(s: Dictionary) -> float:
	return float(s.won) / float(s.played) if s.played > 0 else 0.0


# ---------- Daily streak ----------

func daily_meta() -> Dictionary:
	var m := Store.section("meta")
	if not m.has("daily_streak"):
		m["daily_streak"] = 0
		m["best_daily_streak"] = 0
		m["last_daily"] = ""
	return m


func current_daily_streak() -> int:
	## Streak stays alive if the last completed daily was today or yesterday.
	var m := daily_meta()
	var last := String(m.last_daily)
	if last == "":
		return 0
	var today := DateUtil.today()
	if last == today or last == DateUtil.add_days(today, -1):
		return int(m.daily_streak)
	return 0


func record_daily_completion(date: String) -> int:
	## Returns bonus hints earned for reaching a streak milestone (0 if none).
	var m := daily_meta()
	if date != DateUtil.today():
		return 0   # past days from the calendar don't extend the streak
	if String(m.last_daily) == date:
		return 0
	var streak := current_daily_streak() + 1
	m.daily_streak = streak
	m.best_daily_streak = maxi(int(m.best_daily_streak), streak)
	m.last_daily = date
	Store.mark_dirty()
	return int(DAILY_STREAK_REWARDS.get(streak, 0))


static func fmt_clock(sec: int) -> String:
	## Like fmt_time but shows 00:00 instead of a dash (running timers).
	return fmt_time(sec) if sec > 0 else "00:00"


static func fmt_time(sec: int) -> String:
	if sec <= 0:
		return "--:--"
	var h := sec / 3600
	var m := (sec % 3600) / 60
	var s := sec % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, s]
	return "%02d:%02d" % [m, s]
