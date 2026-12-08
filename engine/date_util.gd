class_name DateUtil
## Calendar helpers working on "YYYY-MM-DD" strings in local time.


static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]


static func to_unix(date: String) -> int:
	return Time.get_unix_time_from_datetime_string(date + "T12:00:00")


static func from_unix(t: int) -> String:
	return Time.get_date_string_from_unix_time(t)


static func add_days(date: String, n: int) -> String:
	return from_unix(to_unix(date) + n * 86400)


static func parts(date: String) -> Dictionary:
	var p := date.split("-")
	return {"year": int(p[0]), "month": int(p[1]), "day": int(p[2])}


static func days_in_month(year: int, month: int) -> int:
	var dim := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if month == 2 and ((year % 4 == 0 and year % 100 != 0) or year % 400 == 0):
		return 29
	return dim[month - 1]


static func weekday(date: String) -> int:
	## 0 = Monday … 6 = Sunday
	var wd: int = Time.get_datetime_dict_from_unix_time(to_unix(date)).weekday  # 0 = Sunday
	return (wd + 6) % 7


static func iso_week_key(date: String) -> String:
	## "YYYY-Www" for the ISO week containing `date`.
	var thursday := add_days(date, 3 - weekday(date))
	var p := parts(thursday)
	var jan1 := "%04d-01-01" % p.year
	var doy := int((to_unix(thursday) - to_unix(jan1)) / 86400)
	return "%04d-W%02d" % [p.year, doy / 7 + 1]


static func seed_for(key: String) -> int:
	return abs(hash("sudoku-master:" + key))


static func month_name(m: int) -> String:
	return ["January", "February", "March", "April", "May", "June", "July",
		"August", "September", "October", "November", "December"][m - 1]
