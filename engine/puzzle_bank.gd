class_name PuzzleBank
## Puzzle source. A pre-generated, pre-validated bank (data/puzzles.json,
## built by tools/generate_bank.gd) gives instant loads; every pick is then
## randomly transformed (relabel digits, swap rows/bands, transpose) so the
## same seed puzzle never looks the same twice. If the bank is missing a
## difficulty, puzzles are generated live.

const BANK_PATH := "res://data/puzzles.json"
const DAILY_BY_WEEKDAY := ["easy", "easy", "medium", "medium", "hard", "hard", "expert"]  # Mon..Sun

static var _bank := {}


static func load_bank() -> Dictionary:
	if _bank.is_empty() and FileAccess.file_exists(BANK_PATH):
		var f := FileAccess.open(BANK_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			_bank = parsed.get("puzzles", {})
	return _bank


static func decode(entry: String) -> Array:
	var parts := entry.split("|")
	return [Sudoku.from_string(parts[0]), Sudoku.from_string(parts[1])]


static func count(diff: String) -> int:
	return load_bank().get(diff, []).size()


static func pick(diff: String, rng: RandomNumberGenerator) -> Dictionary:
	var list: Array = load_bank().get(diff, [])
	var pair: Array
	if list.is_empty():
		var g := SudokuGenerator.generate(diff, rng)
		if g.is_empty():
			g = SudokuGenerator.generate("easy", rng)
		pair = [g.puzzle, g.solution]
	else:
		pair = decode(list[rng.randi() % list.size()])
	var t := Sudoku.transform(pair[0], pair[1], rng)
	return {"puzzle": t[0], "solution": t[1], "difficulty": diff}


static func random_puzzle(diff: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return pick(diff, rng)


static func daily_difficulty(date: String) -> String:
	return DAILY_BY_WEEKDAY[DateUtil.weekday(date)]


static func daily(date: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = DateUtil.seed_for("daily:" + date)
	return pick(daily_difficulty(date), rng)


static func weekly(week_key: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = DateUtil.seed_for("weekly:" + week_key)
	return pick("expert", rng)


static func quick() -> Dictionary:
	## A Medium puzzle with extra clues filled in so ~20 cells remain:
	## adding correct clues can never break uniqueness.
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var p := pick("medium", rng)
	var empties: Array = []
	for i in 81:
		if p.puzzle[i] == 0:
			empties.append(i)
	Sudoku._shuffle(empties, rng)
	while empties.size() > 20:
		var i: int = empties.pop_back()
		p.puzzle[i] = p.solution[i]
	p.difficulty = "medium"
	return p
