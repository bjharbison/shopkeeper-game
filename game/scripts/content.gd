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
		"customers": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
	}]
	var c := from_tables(items, customers, themes)
	c._source = "builtin"
	return c


## Reads the three files. Any missing file, bad JSON or problem → builtin(), with
## a warning per reason. Never crashes, never returns null.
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
	if reasons.is_empty():
		var c := from_tables(tables[0], tables[1], tables[2])
		if c.problems().is_empty():
			c._source = "files"
			return c
		reasons.append_array(c.problems())
	for r in reasons:
		push_warning("Content: %s; using the built-in tables" % r)
	return builtin()


## Straight from tables (tests). No fallback: check problems() yourself.
static func from_tables(items: Array, customers: Array, themes: Array) -> Content:
	var c := Content.new()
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
		if th["customers"].is_empty():
			out.append("theme %s has no customer" % tid)
		for cid in th["customers"]:
			if not _customer_by_id.has(cid):
				out.append("theme %s names unknown customer %s" % [tid, str(cid)])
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
	if out.has("customers"):
		out["customers"] = Array(out["customers"]).map(func(v): return _whole(v)) if out["customers"] is Array else []
	if out.has("listed"):
		out["listed"] = bool(out["listed"])
	return out


static func _missing_keys(row: Dictionary, keys: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for k in keys:
		if not row.has(k):
			out.append(k)
	return out
