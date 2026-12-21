class_name Seasons
## Offline, date-based seasonal events and medals.
##
## Each event runs in a window of the calendar (worked out from the device
## date, no server needed). An event has 12 themed puzzles taken from the
## numbered library (and Killer puzzles), chosen by the event's key so every
## player gets the same set. Solving puzzles moves along the progress track:
## 4 = bronze, 8 = silver, 12 = gold. Medals go into the trophy case.
##
## Monthly medals reward Daily Sudoku streaks inside one calendar month:
## a run of 7 days in a row = bronze, 14 = silver, 21 = gold. Only dailies
## solved on their own day count towards a run (catching up from the
## calendar doesn't).

const MEDALS := ["bronze", "silver", "gold"]
const MEDAL_NAMES := {"bronze": "Bronze", "silver": "Silver", "gold": "Gold"}
const MEDAL_COLORS := {"bronze": Color("c98243"), "silver": Color("a9b4c2"), "gold": Color("e8b923")}
const EVENT_THRESHOLDS := {"bronze": 4, "silver": 8, "gold": 12}
const MONTH_THRESHOLDS := {"bronze": 7, "silver": 14, "gold": 21}
const PUZZLES_PER_EVENT := 12

## Deepavali moves with the lunar calendar; the main day for coming years.
## Outside this table a fixed late-October window is used.
const DEEPAVALI := {2025: "10-20", 2026: "11-08", 2027: "10-29", 2028: "10-17",
	2029: "11-05", 2030: "10-26", 2031: "11-14", 2032: "11-02"}

## Event definitions. start/end are "MM-DD"; an end before the start means the
## window crosses New Year. Each puzzle: [title, kind, difficulty].
const EVENTS := [
	{
		"id": "pongal", "name": "Pongal Harvest", "start": "01-10", "end": "01-20",
		"motif": "pot", "color": Color("d9822b"), "color2": Color("3f8f3a"),
		"blurb": "Celebrate the harvest with 12 sweet puzzles.",
		"puzzles": [
			["Sugarcane", "classic", "easy"], ["Kolam", "classic", "easy"], ["Turmeric", "classic", "medium"],
			["Rice pot", "killer", "easy"], ["Jaggery", "classic", "medium"], ["Bhogi fire", "classic", "medium"],
			["Kite", "classic", "hard"], ["Cattle bells", "killer", "medium"], ["Sun rise", "classic", "hard"],
			["Banana leaf", "classic", "hard"], ["Mattu Pongal", "killer", "hard"], ["Kaanum", "classic", "expert"],
		],
	},
	{
		"id": "summer", "name": "Summer Sprint", "start": "04-15", "end": "05-31",
		"motif": "sun", "color": Color("f08a24"), "color2": Color("1e9bd7"),
		"blurb": "Long days, cool drinks and 12 summer puzzles.",
		"puzzles": [
			["Mango", "classic", "easy"], ["Ice cream", "classic", "easy"], ["Beach", "classic", "medium"],
			["Lemonade", "killer", "easy"], ["Watermelon", "classic", "medium"], ["Kite", "classic", "medium"],
			["Sunhat", "classic", "hard"], ["Coconut", "killer", "medium"], ["Holiday", "classic", "hard"],
			["Heatwave", "classic", "hard"], ["Monsoon cloud", "killer", "hard"], ["Midsummer", "classic", "expert"],
		],
	},
	{
		"id": "deepavali", "name": "Deepavali Lights", "start": "", "end": "",
		"motif": "diya", "color": Color("c2410c"), "color2": Color("f5b800"),
		"blurb": "Light a lamp for every puzzle you solve.",
		"puzzles": [
			["Diya", "classic", "easy"], ["Rangoli", "classic", "easy"], ["Sparkler", "classic", "medium"],
			["Sweets box", "killer", "easy"], ["Lantern", "classic", "medium"], ["Marigold", "classic", "medium"],
			["Laddoo", "classic", "hard"], ["Flower pot", "killer", "medium"], ["Lakshmi", "classic", "hard"],
			["Firecracker", "classic", "hard"], ["Thousand lamps", "killer", "hard"], ["New moon", "classic", "expert"],
		],
	},
	{
		"id": "winter", "name": "Christmas & New Year", "start": "12-18", "end": "01-06",
		"motif": "star", "color": Color("1f7a4d"), "color2": Color("c62828"),
		"blurb": "Twelve puzzles of Christmas, all the way into the New Year.",
		"puzzles": [
			["Snowflake", "classic", "easy"], ["Candy cane", "classic", "easy"], ["Stocking", "classic", "medium"],
			["Gift box", "killer", "easy"], ["Reindeer", "classic", "medium"], ["Plum cake", "classic", "medium"],
			["Carol", "classic", "hard"], ["Snowman", "killer", "medium"], ["Christmas star", "classic", "hard"],
			["Fireworks", "classic", "hard"], ["Midnight", "killer", "hard"], ["New Year", "classic", "expert"],
		],
	},
]


static func def(id: String) -> Dictionary:
	for e in EVENTS:
		if e.id == id:
			return e
	return {}


static func window(id: String, year: int) -> Dictionary:
	## The event's dates for the window that *starts* in `year`:
	## {start: "YYYY-MM-DD", end: "YYYY-MM-DD", key: "<id>-<year>"}.
	var e := def(id)
	if e.is_empty():
		return {}
	var s: String = e.start
	var en: String = e.end
	if id == "deepavali":
		var main := "%04d-%s" % [year, DEEPAVALI.get(year, "10-28")]
		return {"start": DateUtil.add_days(main, -7), "end": DateUtil.add_days(main, 7), "key": "%s-%d" % [id, year]}
	var start := "%04d-%s" % [year, s]
	var end_year := year + (1 if en < s else 0)
	return {"start": start, "end": "%04d-%s" % [end_year, en], "key": "%s-%d" % [id, year]}


static func instance(id: String, year: int) -> Dictionary:
	## Full event record for one year's window.
	var w := window(id, year)
	if w.is_empty():
		return {}
	var out: Dictionary = def(id).duplicate()
	out.merge(w, true)
	return out


static func active(date: String) -> Dictionary:
	## The event running on `date`, or {}.
	var y: int = DateUtil.parts(date).year
	for e in EVENTS:
		for yr in [y - 1, y]:
			var w := window(e.id, yr)
			if date >= w.start and date <= w.end:
				return instance(e.id, yr)
	return {}


static func upcoming(date: String) -> Dictionary:
	## The next event that hasn't started yet.
	var y: int = DateUtil.parts(date).year
	var best := {}
	for e in EVENTS:
		for yr in [y, y + 1]:
			var w := window(e.id, yr)
			if w.start > date and (best.is_empty() or w.start < best.start):
				best = instance(e.id, yr)
	return best


static func days_between(a: String, b: String) -> int:
	return int(round((DateUtil.to_unix(b) - DateUtil.to_unix(a)) / 86400.0))


static func from_key(key: String) -> Dictionary:
	## "winter-2026" -> that event instance.
	var cut := key.rfind("-")
	if cut <= 0:
		return {}
	return instance(key.substr(0, cut), int(key.substr(cut + 1)))


static func puzzle_specs(key: String) -> Array:
	## The event's 12 puzzles: [{index, title, kind, difficulty, number, seed}].
	## Classic puzzles point at a library number, Killer puzzles at a Killer
	## bank number (with a generator seed as a fallback). All fixed by the key.
	var ev := from_key(key)
	if ev.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = DateUtil.seed_for("event:" + key)
	var out: Array = []
	for k in ev.puzzles.size():
		var p: Array = ev.puzzles[k]
		var spec := {"index": k, "title": p[0], "kind": p[1], "difficulty": p[2], "number": 0, "seed": 0}
		if p[1] == "killer":
			spec.seed = rng.randi()
			var kn := Killer.bank_count(p[2])
			spec.number = rng.randi_range(1, kn) if kn > 0 else 0
		else:
			var n := PuzzleLibrary.count(p[2])
			spec.number = rng.randi_range(1, n) if n > 0 else 0
		out.append(spec)
	return out


static func make_puzzle(spec: Dictionary) -> Dictionary:
	## Builds the playable puzzle for one event spec.
	if spec.kind == "killer":
		var k := Killer.from_bank(spec.difficulty, int(spec.number))
		if not k.is_empty():
			return k
		var rng := RandomNumberGenerator.new()
		rng.seed = int(spec.seed)
		return Killer.generate(spec.difficulty, rng)
	var p := PuzzleLibrary.get_puzzle(spec.difficulty, int(spec.number))
	if p.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = int(spec.number) + 1
		p = PuzzleBank.pick(spec.difficulty, rng)
	return p


# ---------------------------------------------------------------- medals

static func medal_for(count: int, thresholds: Dictionary) -> String:
	var got := ""
	for m in MEDALS:
		if count >= int(thresholds[m]):
			got = m
	return got


static func medal_rank(m: String) -> int:
	return MEDALS.find(m) + 1   # "" -> 0


static func award(medals: Dictionary, key: String, medal: String) -> bool:
	## Stores `medal` under `key` if it beats what is there. True if it changed.
	if medal == "" or medal_rank(medal) <= medal_rank(String(medals.get(key, ""))):
		return false
	medals[key] = medal
	return true


static func event_progress(events: Dictionary, key: String) -> int:
	var e = events.get(key, {})
	return e.size() if typeof(e) == TYPE_DICTIONARY else 0


static func next_threshold(count: int, thresholds: Dictionary) -> int:
	for m in MEDALS:
		if count < int(thresholds[m]):
			return int(thresholds[m])
	return 0


static func month_key(date: String) -> String:
	return date.substr(0, 7)


static func month_streak(daily: Dictionary, year: int, month: int) -> int:
	## Longest run of consecutive days in the month whose Daily Sudoku was
	## solved on that day. Older saves without "solved_on" count as on time.
	var best := 0
	var run := 0
	for d in range(1, DateUtil.days_in_month(year, month) + 1):
		var date := "%04d-%02d-%02d" % [year, month, d]
		var e = daily.get(date)
		var on_time := typeof(e) == TYPE_DICTIONARY and String(e.get("solved_on", date)) == date
		run = run + 1 if on_time else 0
		best = maxi(best, run)
	return best


static func monthly_medal(daily: Dictionary, year: int, month: int) -> String:
	return medal_for(month_streak(daily, year, month), MONTH_THRESHOLDS)


static func refresh_medals(medals: Dictionary, events: Dictionary, daily: Dictionary) -> Array:
	## Recomputes every medal from progress (events + daily history) and stores
	## any improvement. Returns [[key, medal], ...] for medals newly won.
	var won: Array = []
	for key in events.keys():
		var m := medal_for(event_progress(events, key), EVENT_THRESHOLDS)
		if award(medals, "event:" + String(key), m):
			won.append(["event:" + String(key), m])
	var months := {}
	for date in daily.keys():
		if String(date).length() == 10:
			months[String(date).substr(0, 7)] = true
	for mk in months.keys():
		var p := String(mk).split("-")
		var m := monthly_medal(daily, int(p[0]), int(p[1]))
		if award(medals, "month:" + String(mk), m):
			won.append(["month:" + String(mk), m])
	return won


static func medal_title(key: String) -> String:
	## "event:winter-2026" -> "Christmas & New Year 2026"; "month:2026-12" -> "December 2026".
	if key.begins_with("event:"):
		var k := key.substr(6)
		var ev := from_key(k)
		return "%s %s" % [ev.get("name", k), k.substr(k.rfind("-") + 1)]
	if key.begins_with("month:"):
		var p := key.substr(6).split("-")
		if p.size() == 2:
			return "%s %s" % [DateUtil.month_name(int(p[1])), p[0]]
	return key
