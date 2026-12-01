class_name ArtSettings
extends RefCounted
## Look settings in user://settings.json (kit design 16.5): theme and numbers option, apart from the progress file.

const PATH := "user://settings.json"


## Defaults when the file is missing or damaged.
static func defaults() -> Dictionary:
	return {"theme": Art.ids()[0], "numbers": false}


static func read(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return defaults()
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return defaults()
	return sanitize(j.data)


static func write(data: Dictionary, path: String = PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(sanitize(data)))
	f.close()
	return true


## Known keys checked, wrong types and unknown themes replaced by defaults, unknown keys kept.
static func sanitize(data: Variant) -> Dictionary:
	var out := defaults()
	if not data is Dictionary:
		return out
	for k in data:
		if not out.has(k):
			out[k] = data[k]
	var th: Variant = data.get("theme")
	if th is String and Art.THEMES.has(th):
		out.theme = th
	var num: Variant = data.get("numbers")
	if num is bool:
		out.numbers = num
	return out
