class_name Lines
extends RefCounted

## The words of every spoken line, by slug. One table for the whole game:
## `res://data/lines.json`, generated from `tools/voice_lines.csv` (the source)
## by `tools/gen_lines.sh`. ShopAudio speaks these words with the device's voice
## when a line has no recorded clip, so a clip and the device always say the
## same thing. Pure data: no nodes, no audio.

const PATH := "res://data/lines.json"

static var _table: Dictionary = {}
static var _loaded := false


## The words for a line, or "" when the slug is unknown.
static func text(slug: String) -> String:
	_ensure()
	return str(_table.get(slug, ""))


static func has(slug: String) -> bool:
	_ensure()
	return _table.has(slug)


## Every known slug, sorted.
static func slugs() -> Array:
	_ensure()
	var keys := _table.keys()
	keys.sort()
	return keys


## (Re)load the table. Returns the number of lines; 0 when the file is missing
## or broken (the game then simply has nothing to say, and never crashes).
static func load_table(path: String = PATH) -> int:
	_table = {}
	_loaded = true
	if not FileAccess.file_exists(path):
		push_warning("Lines: %s not found; run tools/gen_lines.sh" % path)
		return 0
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for key in parsed:
			_table[str(key)] = str(parsed[key])
	else:
		push_warning("Lines: %s is not a JSON object" % path)
	return _table.size()


## Split one CSV row into fields. RFC-4180 quoting: a field in double quotes may
## contain commas, and "" inside it is one quote.
static func parse_csv_line(line: String) -> PackedStringArray:
	var fields := PackedStringArray()
	var field := ""
	var quoted := false
	var i := 0
	var n := line.length()
	while i < n:
		var c := line[i]
		if quoted:
			if c == '"':
				if i + 1 < n and line[i + 1] == '"':
					field += '"'
					i += 1
				else:
					quoted = false
			else:
				field += c
		elif c == '"':
			quoted = true
		elif c == ",":
			fields.append(field)
			field = ""
		else:
			field += c
		i += 1
	fields.append(field)
	return fields


## slug -> text from the text of a voice manifest. Skips blank lines and lines
## starting with '#'; the first remaining row is the header and must name the
## columns `slug` and `text`. Returns {} when it does not.
static func table_from_csv_text(csv: String) -> Dictionary:
	var table := {}
	var slug_col := -1
	var text_col := -1
	var have_header := false
	for raw in csv.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var fields := parse_csv_line(line)
		if not have_header:
			have_header = true
			for i in fields.size():
				var name := fields[i].strip_edges().to_lower()
				if name == "slug":
					slug_col = i
				elif name == "text":
					text_col = i
			if slug_col < 0 or text_col < 0:
				return {}
			continue
		if fields.size() <= maxi(slug_col, text_col):
			continue
		var slug := fields[slug_col].strip_edges()
		if slug != "":
			table[slug] = fields[text_col].strip_edges()
	return table


## Every data row of a CSV as { header name: field }. Skips blank lines and
## lines starting with '#'; the first remaining row is the header.
static func csv_rows(csv: String) -> Array:
	var rows: Array = []
	var header := PackedStringArray()
	for raw in csv.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var fields := parse_csv_line(line)
		if header.is_empty():
			for f in fields:
				header.append(f.strip_edges())
			continue
		var row := {}
		for i in header.size():
			row[header[i]] = fields[i].strip_edges() if i < fields.size() else ""
		rows.append(row)
	return rows


static func _ensure() -> void:
	if not _loaded:
		load_table()
