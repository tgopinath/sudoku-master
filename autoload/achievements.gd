extends Node
## Achievements. `evaluate(result)` runs after every finished game.

signal unlocked(id: String)

const LIST := [
	{"id": "first_win",    "title": "First Steps",      "desc": "Solve your first puzzle.",                 "reward": 1},
	{"id": "win_easy",     "title": "Warming Up",       "desc": "Solve an Easy puzzle.",                    "reward": 1},
	{"id": "win_medium",   "title": "Getting Serious",  "desc": "Solve a Medium puzzle.",                   "reward": 1},
	{"id": "win_hard",     "title": "Hard Boiled",      "desc": "Solve a Hard puzzle.",                     "reward": 2},
	{"id": "win_expert",   "title": "Expert Eye",       "desc": "Solve an Expert puzzle.",                  "reward": 3},
	{"id": "win_master",   "title": "Grandmaster",      "desc": "Solve a Master puzzle.",                   "reward": 5},
	{"id": "flawless",     "title": "Flawless",         "desc": "Solve a puzzle with no mistakes.",         "reward": 1},
	{"id": "no_help",      "title": "On My Own",        "desc": "Solve Medium or harder without hints.",    "reward": 2},
	{"id": "speed_easy",   "title": "Quick Thinker",    "desc": "Solve Easy in under 5 minutes.",           "reward": 1},
	{"id": "speed_medium", "title": "Lightning",        "desc": "Solve Medium in under 8 minutes.",         "reward": 2},
	{"id": "notes_pro",    "title": "Note Taker",       "desc": "Solve a puzzle using pencil notes.",       "reward": 1},
	{"id": "daily_1",      "title": "Daily Habit",      "desc": "Complete a Daily Sudoku.",                 "reward": 1},
	{"id": "daily_7",      "title": "Week Streak",      "desc": "Reach a 7-day daily streak.",              "reward": 3},
	{"id": "weekly_1",     "title": "Weekend Warrior",  "desc": "Complete a Weekly Challenge.",             "reward": 2},
	{"id": "time_attack",  "title": "Beat the Clock",   "desc": "Win a Time Attack game.",                  "reward": 2},
	{"id": "mistake_free", "title": "Steady Hand",      "desc": "Win a Mistake-free Challenge.",            "reward": 2},
	{"id": "quick_2min",   "title": "Sprinter",         "desc": "Finish a Quick Challenge in under 2 min.", "reward": 1},
	{"id": "wins_10",      "title": "Puzzler",          "desc": "Solve 10 puzzles.",                        "reward": 2},
	{"id": "wins_50",      "title": "Devotee",          "desc": "Solve 50 puzzles.",                        "reward": 5},
	{"id": "wins_100",     "title": "Centurion",        "desc": "Solve 100 puzzles.",                       "reward": 10},
]


func is_unlocked(id: String) -> bool:
	return Store.section("achievements").has(id)


func unlocked_count() -> int:
	return Store.section("achievements").size()


func def(id: String) -> Dictionary:
	for a in LIST:
		if a.id == id:
			return a
	return {}


func unlock(id: String) -> bool:
	if is_unlocked(id) or def(id).is_empty():
		return false
	Store.section("achievements")[id] = DateUtil.today()
	Store.mark_dirty()
	Monetization.add_hints(int(def(id).reward))
	unlocked.emit(id)
	return true


func evaluate(r: Dictionary) -> Array:
	## r: {won, difficulty, mode, seconds, mistakes, hints, used_notes}
	var got: Array = []
	if not r.get("won", false):
		return got
	var diff: String = r.difficulty
	var sec: int = r.seconds
	var checks := {
		"first_win": true,
		"win_easy": diff == "easy",
		"win_medium": diff == "medium",
		"win_hard": diff == "hard",
		"win_expert": diff == "expert",
		"win_master": diff == "master",
		"flawless": r.mistakes == 0,
		"no_help": r.hints == 0 and diff in ["medium", "hard", "expert", "master"],
		"speed_easy": diff == "easy" and sec < 300,
		"speed_medium": diff == "medium" and sec < 480,
		"notes_pro": r.get("used_notes", false),
		"daily_1": r.mode == "daily",
		"daily_7": Stats.current_daily_streak() >= 7,
		"weekly_1": r.mode == "weekly",
		"time_attack": r.mode == "time_attack",
		"mistake_free": r.mode == "mistake_free",
		"quick_2min": r.mode == "quick" and sec < 120,
		"wins_10": Stats.total().won >= 10,
		"wins_50": Stats.total().won >= 50,
		"wins_100": Stats.total().won >= 100,
	}
	for id in checks.keys():
		if checks[id] and unlock(id):
			got.append(id)
	return got
