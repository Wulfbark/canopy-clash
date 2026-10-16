class_name DataLoader
extends RefCounted

static func load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "missing data file " + path)
	var d = JSON.parse_string(f.get_as_text())
	assert(d is Dictionary, "bad json " + path)
	return d
