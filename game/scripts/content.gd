class_name Content
extends RefCounted

## What the shop sells, who comes in and which shop it is, as data
## (docs/specs/M2-2.md). Three JSON files under res://data/ — items.json,
## customers.json, themes.json — read once into plain tables. Rules only: no
## nodes, no textures. ShopModel takes its stock and its customers from here.
##
## A missing or broken file never crashes the game: from_dir() then falls back
## to builtin(), the corner shop alone written out in code, and a test keeps it
## equal to its part of the files so the fallback cannot drift.

const DIR := "res://data/"
const COLORS := ["red", "blue", "yellow", "green", "orange", "purple", "pink", "brown", "black", "white"]
const SHAPES := ["circle", "square", "triangle", "star", "heart", "rectangle"]
const ARTICLES := ["a", "an", "some"]
## How numbers are said (docs/specs/M3-2.md); never shown as numerals.
const NUMBER_WORDS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
## Level recipes (skills.json), as built in: the fallback and the default of from_tables.
const BUILTIN_SKILLS := {
	"count": {"stretch_from": 4, "levels": [
		{"min": 1, "max": 3, "slots": 6, "others": 0},
		{"min": 1, "max": 5, "slots": 6, "others": 0},
		{"min": 1, "max": 5, "slots": 8, "others": 3},
		{"min": 6, "max": 10, "slots": 8, "others": 0}]},
}

const ITEM_KEYS := ["id", "name", "plural", "article", "color", "shape", "subject"]
const CUSTOMER_KEYS := ["id", "slug", "name", "tts_pitch", "move", "subject"]
## The happy moves a customer may make (M2-5); the curves are CustomerMoves.KINDS.
const MOVES := CustomerMoves.KINDS
const THEME_KEYS := ["id", "name", "listed", "color", "background", "closing_background", "background_subject", "items", "customers"]

static var _shared: Content = null

var _source := "tables"
var _items: Array = []        ## Array[Dictionary], file order
var _customers: Array = []
var _themes: Array = []
var _item_by_id: Dictionary = {}
var _customer_by_id: Dictionary = {}
var _theme_by_id: Dictionary = {}
var _skills: Dictionary = {}  ## skill id → { "stretch_from": int, "levels": [ { recipe } ] }, file order


# --- making one -----------------------------------------------------------------

## Loaded once from DIR and cached.
static func shared() -> Content:
	if _shared == null:
		_shared = from_dir(DIR)
	return _shared


static func reset_shared() -> void:
	_shared = null


## The corner shop, written out in code: the fallback when the files fail.
static func builtin() -> Content:
	var items := [
		_item("apple", "apple", "apples", "an", "red", "", "a single shiny red apple"),
		_item("bread", "bread", "", "some", "", "", "a crusty loaf of bread"),
		_item("teddy", "teddy", "teddies", "a", "brown", "", "a cuddly brown teddy bear toy"),
		_item("balloon", "balloon", "balloons", "a", "blue", "", "a single round blue party balloon on a short string"),
		_item("flower", "flower", "flowers", "a", "pink", "", "a single cheerful pink flower in a pot"),
		_item("fish", "fish", "fish", "a", "orange", "", "a plump friendly orange fish"),
		_item("cake", "cake", "cakes", "a", "", "", "a small frosted birthday cake"),
		_item("hat", "hat", "hats", "a", "", "", "a colourful party hat"),
	]
	var customers := [
		_customer(1, "child", 1.25, "hop", "a friendly cartoon child shop customer"),
		_customer(2, "grandma", 0.95, "sway", "a friendly cartoon grandma shop customer"),
		_customer(3, "dog", 1.10, "wiggle", "a friendly cartoon dog shop customer standing on two legs"),
		_customer(4, "robot", 0.80, "spin", "a friendly cartoon robot shop customer"),
		_customer(5, "rabbit", 1.35, "bounce", "a friendly cartoon rabbit shop customer"),
		_customer(6, "grandpa", 0.85, "sway", "a friendly cartoon grandpa shop customer"),
		_customer(7, "cat", 1.20, "stretch", "a friendly cartoon cat shop customer standing on two legs"),
		_customer(8, "penguin", 1.05, "wiggle", "a friendly cartoon penguin shop customer"),
		_customer(9, "astronaut", 1.00, "spin", "a friendly cartoon astronaut shop customer with an open helmet"),
		_customer(10, "farmer", 0.90, "hop", "a friendly cartoon farmer shop customer"),
	]
	var themes := [{
		"id": "corner_shop", "name": "corner shop", "listed": false, "color": "#C98B4A",
		"background": "shop", "closing_background": "shop_sunset",
		"background_subject": "the warm cosy interior of a little shop with shelves and a counter",
		"items": ["apple", "bread", "teddy", "balloon", "flower", "fish", "cake", "hat"],
		"icon_items": ["flower", "apple", "hat"],
		"count_items": ["apple", "balloon", "flower", "fish"],
		"customers": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
	}]
	var c := from_tables(items, customers, themes)
	c._source = "builtin"
	return c


## Reads the three files and skills.json. Any missing file, bad JSON or problem
## → builtin(), with a warning per reason. Never crashes, never returns null.
static func from_dir(dir: String) -> Content:
	var tables := []
	var reasons := PackedStringArray()
	for name in ["items.json", "customers.json", "themes.json"]:
		var path := dir.path_join(name)
		if not FileAccess.file_exists(path):
			reasons.append("%s is missing" % path)
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Array:
			reasons.append("%s is not a JSON array" % path)
			continue
		tables.append(parsed)
	var skills := {}
	var skills_path := dir.path_join("skills.json")
	if not FileAccess.file_exists(skills_path):
		reasons.append("%s is missing" % skills_path)
	else:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(skills_path))
		if not parsed is Dictionary or not parsed.get("skills") is Dictionary:
			reasons.append("%s is not a JSON object with a skills object" % skills_path)
		else:
			skills = parsed["skills"]
			if skills.is_empty():
				reasons.append("%s has no skill" % skills_path)
	if reasons.is_empty():
		var c := from_tables(tables[0], tables[1], tables[2], skills)
		if c.problems().is_empty():
			c._source = "files"
			return c
		reasons.append_array(c.problems())
	for r in reasons:
		push_warning("Content: %s; using the built-in tables" % r)
	return builtin()


## Straight from tables (tests). No fallback: check problems() yourself.
## `skills` is the value of skills.json's "skills" key; {} = the built-in one.
static func from_tables(items: Array, customers: Array, themes: Array, skills: Dictionary = {}) -> Content:
	var c := Content.new()
	var sk: Dictionary = skills if not skills.is_empty() else BUILTIN_SKILLS
	for id in sk:
		c._skills[str(id)] = _norm_skill(sk[id])
	for row in items:
		if row is Dictionary:
			c._items.append(_norm_item(row))
	for row in customers:
		if row is Dictionary:
			c._customers.append(_norm_customer(row))
	for row in themes:
		if row is Dictionary:
			c._themes.append(_norm_theme(row))
	for it in c._items:
		if not c._item_by_id.has(it.get("id")):
			c._item_by_id[it.get("id")] = it
	for cu in c._customers:
		if not c._customer_by_id.has(cu.get("id")):
			c._customer_by_id[cu.get("id")] = cu
	for th in c._themes:
		if not c._theme_by_id.has(th.get("id")):
			c._theme_by_id[th.get("id")] = th
	return c


# --- reading it -----------------------------------------------------------------

func source() -> String:
	return _source


## One sentence per fault; empty when the data is sound.
func problems() -> PackedStringArray:
	var out := PackedStringArray()
	var color_re := RegEx.create_from_string("^#[0-9A-Fa-f]{6}$")
	var id_re := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	var seen := {}
	for it in _items:
		var missing := _missing_keys(it, ITEM_KEYS)
		var id := str(it.get("id", "?"))
		if not missing.is_empty():
			out.append("item %s has no %s" % [id, ", ".join(missing)])
			continue
		if seen.has(id):
			out.append("item id %s is listed twice" % id)
			continue
		seen[id] = true
		if id_re.search(id) == null:
			out.append("item id \"%s\" is not lower_case letters, digits and _" % id)
		var article := str(it["article"])
		if not article in ARTICLES:
			out.append("item %s has article \"%s\", not one of %s" % [id, article, ARTICLES])
		if str(it["name"]).strip_edges() == "":
			out.append("item %s has an empty name" % id)
		if article != "some" and str(it["plural"]).strip_edges() == "":
			out.append("item %s has an empty plural" % id)
		var color := str(it["color"])
		if color != "" and not color in COLORS:
			out.append("item %s has color \"%s\", not one of %s" % [id, color, COLORS])
		var shape := str(it["shape"])
		if shape != "" and not shape in SHAPES:
			out.append("item %s has shape \"%s\", not one of %s" % [id, shape, SHAPES])
	var seen_c := {}
	for cu in _customers:
		var missing := _missing_keys(cu, CUSTOMER_KEYS)
		var cid = cu.get("id", "?")
		if not missing.is_empty():
			out.append("customer %s has no %s" % [str(cid), ", ".join(missing)])
			continue
		if seen_c.has(cid):
			out.append("customer id %s is listed twice" % str(cid))
			continue
		seen_c[cid] = true
		if not cid is int or cid < 1:
			out.append("customer id %s is below 1" % str(cid))
			continue
		if str(cu["slug"]) != "customer_%d" % cid:
			out.append("customer %d has slug \"%s\", not customer_%d" % [cid, str(cu["slug"]), cid])
		var pitch := float(cu["tts_pitch"])
		if pitch < 0.5 or pitch > 2.0:
			out.append("customer %d has pitch %s, outside 0.5..2.0" % [cid, str(pitch)])
		if not str(cu["move"]) in MOVES:
			out.append("customer %d has move \"%s\", not one of %s" % [cid, str(cu["move"]), MOVES])
	if _themes.is_empty():
		out.append("there is no theme at all")
	var seen_t := {}
	for th in _themes:
		var missing := _missing_keys(th, THEME_KEYS)
		var tid := str(th.get("id", "?"))
		if not missing.is_empty():
			out.append("theme %s has no %s" % [tid, ", ".join(missing)])
			continue
		if seen_t.has(tid):
			out.append("theme id %s is listed twice" % tid)
			continue
		seen_t[tid] = true
		if id_re.search(tid) == null:
			out.append("theme id \"%s\" is not lower_case letters, digits and _" % tid)
		if color_re.search(str(th["color"])) == null:
			out.append("theme %s has color \"%s\", not #RRGGBB" % [tid, str(th["color"])])
		var listed := {}
		for item_id in th["items"]:
			var s := str(item_id)
			if listed.has(s):
				out.append("theme %s lists item %s twice" % [tid, s])
			elif not _item_by_id.has(s):
				out.append("theme %s names unknown item %s" % [tid, s])
			listed[s] = true
		if th["items"].size() < 2:
			out.append("theme %s has fewer than 2 items" % tid)
		# The start-screen icons (M2-4b); not checked on a shop already faulted
		# for too few things, so each fault is named once.
		var icons = th.get("icon_items", [])
		if th["items"].size() < 2:
			pass
		elif not icons is Array or icons.size() != 3:
			out.append("theme %s needs exactly three icon_items" % tid)
		else:
			for icon in icons:
				if not th["items"].has(str(icon)):
					out.append("theme %s has icon %s, which it does not sell" % [tid, str(icon)])
		# Things a customer may ask for several of (M3-2). Not checked on a shop
		# already faulted for too few things; "no plural" only for an item whose
		# own row is sound (one with "some": any other article is faulted above).
		var counts = th.get("count_items", [])
		if th["items"].size() >= 2:
			if not counts is Array:
				out.append("theme %s has count_items that is not a list" % tid)
			else:
				for cid in counts:
					var s := str(cid)
					if not th["items"].has(s):
						out.append("theme %s counts %s, which it does not sell" % [tid, s])
					elif _item_by_id.has(s):
						var it: Dictionary = _item_by_id[s]
						if str(it.get("plural", "")).strip_edges() == "" and str(it.get("article", "")) == "some":
							out.append("theme %s counts %s, which has no plural" % [tid, s])
		if th["customers"].is_empty():
			out.append("theme %s has no customer" % tid)
		for cid in th["customers"]:
			if not _customer_by_id.has(cid):
				out.append("theme %s names unknown customer %s" % [tid, str(cid)])
	for sid in _skills:
		var sk: Dictionary = _skills[sid]
		if not sk.get("levels") is Array:
			out.append("skill %s has no levels list" % sid)
			continue
		var levels: Array = sk["levels"]
		var from := int(sk.get("stretch_from", 0))
		if from < 0 or from > levels.size():
			out.append("skill %s has stretch_from %d, outside 0..%d" % [sid, from, levels.size()])
		if sid != "count":
			continue
		for i in levels.size():
			var r = levels[i]
			if not r is Dictionary:
				out.append("skill count level %d is not a recipe" % (i + 1))
				continue
			var lo := int(r.get("min", 0))
			var hi := int(r.get("max", 0))
			var slots := int(r.get("slots", 0))
			var others := int(r.get("others", 0))
			if lo < 1:
				out.append("skill count level %d has min %d, below 1" % [i + 1, lo])
			if hi > 10:
				out.append("skill count level %d has max %d, above 10" % [i + 1, hi])
			if lo >= 1 and hi <= 10 and lo > hi:
				out.append("skill count level %d has min %d above max %d" % [i + 1, lo, hi])
			if slots < 2 or slots > 8:
				out.append("skill count level %d has %d slots, outside 2..8" % [i + 1, slots])
			elif others >= slots or others < 0:
				out.append("skill count level %d has %d others for %d slots" % [i + 1, others, slots])
	return out


func item_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for it in _items:
		out.append(str(it.get("id", "")))
	return out


func item(id: String) -> Dictionary:
	return _item_by_id.get(id, {}).duplicate(true)


func has_item(id: String) -> bool:
	return _item_by_id.has(id)


func customer_ids() -> PackedInt32Array:
	var out := PackedInt32Array()
	for cu in _customers:
		out.append(int(cu.get("id", 0)))
	return out


func customer(id: int) -> Dictionary:
	return _customer_by_id.get(id, {}).duplicate(true)


## { customer id: tts_pitch }
func pitches() -> Dictionary:
	var out := {}
	for cu in _customers:
		out[int(cu.get("id", 0))] = float(cu.get("tts_pitch", 1.0))
	return out


func theme_ids(listed_only: bool = false) -> PackedStringArray:
	var out := PackedStringArray()
	for th in _themes:
		if listed_only and not bool(th.get("listed", false)):
			continue
		out.append(str(th.get("id", "")))
	return out


func theme(id: String) -> Dictionary:
	return _theme_by_id.get(id, {}).duplicate(true)


func theme_items(id: String) -> PackedStringArray:
	return PackedStringArray(_theme_by_id.get(id, {}).get("items", []))


func theme_customers(id: String) -> PackedInt32Array:
	return PackedInt32Array(_theme_by_id.get(id, {}).get("customers", []))


## Derived from the themes; items do not list their themes.
func themes_of(item_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for th in _themes:
		if item_id in th.get("items", []):
			out.append(str(th.get("id", "")))
	return out


## "an apple", "some bread"; "" when unknown.
func phrase(item_id: String) -> String:
	if not _item_by_id.has(item_id):
		return ""
	var it: Dictionary = _item_by_id[item_id]
	return "%s %s" % [it.get("article", ""), it.get("name", "")]


## What the start screen says when she touches a shop: "The bakery!"
func theme_text(id: String) -> String:
	return "The %s!" % str(_theme_by_id.get(id, {}).get("name", "shop"))


## The three things drawn on a shop's start-screen button.
func theme_icons(id: String) -> PackedStringArray:
	return PackedStringArray(_theme_by_id.get(id, {}).get("icon_items", []))


## A theme's list under `key` (count_items, and later lists); [] when missing.
func theme_list(theme_id: String, key: String) -> PackedStringArray:
	var v = _theme_by_id.get(theme_id, {}).get(key, [])
	return PackedStringArray(v) if v is Array else PackedStringArray()


# --- skills and their levels (docs/specs/M3-2.md) ---------------------------------

func skill_ids() -> PackedStringArray:
	return PackedStringArray(_skills.keys())


## 0 when unknown.
func level_count(skill: String) -> int:
	var lv = _skills.get(skill, {}).get("levels", [])
	return lv.size() if lv is Array else 0


## The first level only the ceiling "high" allows; 0 = none.
func stretch_from(skill: String) -> int:
	return int(_skills.get(skill, {}).get("stretch_from", 0))


## A copy of the recipe; level clamped to 1..level_count; {} when unknown.
func recipe(skill: String, level: int) -> Dictionary:
	var n := level_count(skill)
	if n == 0:
		return {}
	var r = _skills[skill]["levels"][clampi(level, 1, n) - 1]
	return (r as Dictionary).duplicate(true) if r is Dictionary else {}


# --- counting words -------------------------------------------------------------

## "one apple", "three apples"; "" when the thing has no plural or n is outside 1..10.
func count_phrase(item_id: String, n: int) -> String:
	if n < 1 or n > 10 or not _item_by_id.has(item_id):
		return ""
	var it: Dictionary = _item_by_id[item_id]
	var plural := str(it.get("plural", "")).strip_edges()
	if plural == "":
		return ""
	return "%s %s" % [NUMBER_WORDS[n], str(it.get("name", "")) if n == 1 else plural]


## "Can I have three apples, please?"
func count_order_text(item_id: String, n: int) -> String:
	return "Can I have %s, please?" % count_phrase(item_id, n)


## "Three! Three apples!" / "One! One apple!"
func counted_text(item_id: String, n: int) -> String:
	var phrase := count_phrase(item_id, n)
	return "%s! %s!" % [str(NUMBER_WORDS[clampi(n, 0, 10)]).capitalize(), phrase.substr(0, 1).to_upper() + phrase.substr(1)]


## slug → text for every line the data implies, in a stable order: order_ and
## oops_ for every item, theme_ for every theme, count_1..count_10, then for every
## count item of any theme, n = 1..10: order_<id>_x<n> and counted_<id>_x<n>.
func all_lines() -> Dictionary:
	var out := {}
	for id in item_ids():
		out["order_" + id] = order_text(id)
		out["oops_" + id] = oops_text(id)
	for tid in theme_ids():
		out["theme_" + tid] = theme_text(tid)
	for n in range(1, 11):
		out["count_%d" % n] = "%s..." % str(NUMBER_WORDS[n]).capitalize()
	var counted := {}
	for tid in theme_ids():
		for id in theme_list(tid, "count_items"):
			if counted.has(id) or count_phrase(id, 2) == "":
				continue
			counted[id] = true
			for n in range(1, 11):
				out["order_%s_x%d" % [id, n]] = count_order_text(id, n)
				out["counted_%s_x%d" % [id, n]] = counted_text(id, n)
	return out


func order_text(item_id: String) -> String:
	return "Can I have %s, please?" % phrase(item_id)


func oops_text(item_id: String) -> String:
	return "Hee hee, that's %s!" % phrase(item_id)


# --- internals ------------------------------------------------------------------

static func _item(id: String, name: String, plural: String, article: String, color: String, shape: String, subject: String) -> Dictionary:
	return {"id": id, "name": name, "plural": plural, "article": article, "color": color, "shape": shape, "subject": subject}


static func _customer(id: int, name: String, pitch: float, move: String, subject: String) -> Dictionary:
	return {"id": id, "slug": "customer_%d" % id, "name": name, "tts_pitch": pitch, "move": move, "subject": subject}


## JSON numbers arrive as floats; whole ones become ints so ids compare.
static func _whole(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)):
		return int(v)
	return v


static func _norm_item(row: Dictionary) -> Dictionary:
	var out := {}
	for k in row:
		out[str(k)] = str(row[k])   # every item field is text
	return out


static func _norm_customer(row: Dictionary) -> Dictionary:
	var out := row.duplicate(true)
	if out.has("id"):
		out["id"] = _whole(out["id"])
	if out.has("tts_pitch"):
		out["tts_pitch"] = float(out["tts_pitch"])
	return out


static func _norm_theme(row: Dictionary) -> Dictionary:
	var out := row.duplicate(true)
	if out.has("items"):
		out["items"] = Array(out["items"]).map(func(v): return str(v)) if out["items"] is Array else []
	if out.has("icon_items"):
		out["icon_items"] = Array(out["icon_items"]).map(func(v): return str(v)) if out["icon_items"] is Array else []
	if out.has("count_items") and out["count_items"] is Array:
		out["count_items"] = Array(out["count_items"]).map(func(v): return str(v))
	if out.has("customers"):
		out["customers"] = Array(out["customers"]).map(func(v): return _whole(v)) if out["customers"] is Array else []
	if out.has("listed"):
		out["listed"] = bool(out["listed"])
	return out


## JSON numbers arrive as floats: a recipe's numbers are kept as ints.
static func _norm_skill(v: Variant) -> Dictionary:
	if not v is Dictionary:
		return {}
	var out := {}
	for k in v:
		out[str(k)] = v[k]
	if out.has("stretch_from"):
		out["stretch_from"] = int(out["stretch_from"])
	if out.get("levels") is Array:
		var levels := []
		for r in out["levels"]:
			if r is Dictionary:
				var rr := {}
				for k in r:
					rr[str(k)] = int(r[k]) if (r[k] is float or r[k] is int) else r[k]
				levels.append(rr)
			else:
				levels.append(r)
		out["levels"] = levels
	return out


static func _missing_keys(row: Dictionary, keys: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for k in keys:
		if not row.has(k):
			out.append(k)
	return out
