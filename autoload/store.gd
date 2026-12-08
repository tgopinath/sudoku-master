extends Node
## Local persistence. One JSON file in user://, written atomically
## (temp file + rename) so a crash mid-write never corrupts the save.

signal saved

const SAVE_PATH := "user://sudoku_save.json"
const TMP_PATH := "user://sudoku_save.tmp"
const VERSION := 1

var data: Dictionary = {}
var _dirty := false


func _ready() -> void:
	load_all()


func _defaults() -> Dictionary:
	return {
		"version": VERSION,
		"settings": {},
		"stats": {},
		"achievements": {},
		"daily": {},          # "YYYY-MM-DD" -> {time, mistakes, stars}
		"weekly": {},         # "YYYY-Www"   -> {time, mistakes}
		"current_game": {},   # serialized GameSession
		"wallet": {},         # hints, ad flags, purchases
		"meta": {},           # onboarding, launch counts
	}


func load_all() -> void:
	data = _defaults()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Save file unreadable; starting fresh.")
		return
	for k in parsed.keys():
		data[k] = parsed[k]


func section(name: String) -> Dictionary:
	if not data.has(name) or typeof(data[name]) != TYPE_DICTIONARY:
		data[name] = {}
	return data[name]


func set_section(name: String, value: Dictionary) -> void:
	data[name] = value
	mark_dirty()


func mark_dirty() -> void:
	if not _dirty:
		_dirty = true
		# Coalesce several writes in the same frame into one disk write.
		call_deferred("flush")


func flush() -> void:
	if not _dirty:
		return
	_dirty = false
	var f := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write save: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data))
	f.close()
	var dir := DirAccess.open("user://")
	if dir:
		dir.rename(TMP_PATH.get_file(), SAVE_PATH.get_file())
	saved.emit()


func reset_all() -> void:
	data = _defaults()
	_dirty = true
	flush()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		flush()
