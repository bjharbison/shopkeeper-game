class_name TurnMaker
extends RefCounted

## Builds a Turn for a skill and a level from the recipes in skills.json
## (docs/specs/M3-2.md). Static, and seeded only by the rng it is given, so the
## same seed always gives the same turn. Plain rules.


static func can_make(skill: String, content: Content, theme_id: String) -> bool:
	match skill:
		"count":
			return content != null and not content.theme_list(theme_id, "count_items").is_empty() and content.level_count("count") > 0
		"color":
			return content != null and not content.theme_list(theme_id, "color_items").is_empty() and content.level_count("color") > 0
		"size":
			return content != null and not content.theme_list(theme_id, "size_items").is_empty() and content.level_count("size") > 0
		"shape":
			return content != null and content.level_count("shape") > 0
	return false


## null when it cannot. forced (all optional): item, n, avoid_item, avoid_n,
## color, size, shape (M3-3: what is asked for; a pin the recipe cannot use is
## ignored), and
## got (fixtures: that many handed over first; an int for the first want, an
## array for one number per want).
static func make(skill: String, level: int, content: Content, theme_id: String, rng: RandomNumberGenerator, forced: Dictionary = {}) -> Turn:
	if not can_make(skill, content, theme_id):
		return null
	var t: Turn
	match skill:
		"count":
			t = _make_count(level, content, theme_id, rng, forced)
		"color":
			t = _make_color(level, content, theme_id, rng, forced)
		"size":
			t = _make_size(level, content, theme_id, rng, forced)
		"shape":
			t = _make_shape(level, content, rng, forced)
	if t == null:
		return null
	var got = forced.get("got", null)
	if got != null:
		var per: Array = got if got is Array else [got]
		for wi in mini(per.size(), t.wants.size()):
			for k in maxi(0, int(per[wi])):
				var key := String(t.wants[wi]["key"])
				for i in t.shelf.size():
					if not (t.shelf[i] as Dictionary).is_empty() and String(t.shelf[i]["key"]) == key:
						t.place(i)
						break
	return t


static func _make_count(level: int, content: Content, theme_id: String, rng: RandomNumberGenerator, forced: Dictionary) -> Turn:
	var lv := clampi(level, 1, content.level_count("count"))
	var r := content.recipe("count", lv)
	var items := content.theme_list(theme_id, "count_items")
	var item := String(forced.get("item", ""))
	if item == "":
		var pool := Array(items)
		var avoid := String(forced.get("avoid_item", ""))
		if pool.size() > 1 and pool.has(avoid):
			pool.erase(avoid)
		item = pool[rng.randi_range(0, pool.size() - 1)]
	var lo := int(r["min"])
	var hi := int(r["max"])
	var n := int(forced.get("n", 0))
	if n < 1:
		var nums := []
		for k in range(lo, hi + 1):
			nums.append(k)
		var avoid_n := int(forced.get("avoid_n", 0))
		if nums.size() > 1 and nums.has(avoid_n):
			nums.erase(avoid_n)
		n = nums[rng.randi_range(0, nums.size() - 1)]
	n = clampi(n, 1, 10)
	var slots := int(r["slots"])
	var others_pool := []
	for id in content.theme_items(theme_id):
		if id != item:
			others_pool.append(id)
	_shuffle(others_pool, rng)
	var others := mini(int(r["others"]), others_pool.size())
	var shelf: Array = []
	for k in slots - others:
		shelf.append({"key": item, "sprite": "item_" + item, "scale": 1.0, "oops": ""})
	for k in others:
		var id: String = others_pool[k]
		shelf.append({"key": id, "sprite": "item_" + id, "scale": 1.0, "oops": "oops_" + id})
	_shuffle(shelf, rng)
	var t := Turn.new()
	t.skill = "count"
	t.level = lv
	t.order_line = "order_%s_x%d" % [item, n]
	t.shelf = shelf
	t.wants = [{"key": item, "count": n, "got": 0, "counting": true, "done_line": "counted_%s_x%d" % [item, n]}]
	t.pictures = [{"sprite": "item_" + item, "count": n, "scale": 1.0, "faded": false, "fill": true, "want": 0}]
	t.base_hint = lv == 1
	return t


# --- colour, size and shape (docs/specs/M3-3.md) -----------------------------------

## n names from a shuffled copy of `list`, `first` (when not "") taken before any
## other; never red and green together.
static func _pick_colors(list: Array, n: int, first: String, rng: RandomNumberGenerator) -> Array:
	var pool := list.duplicate()
	_shuffle(pool, rng)
	if first != "":
		pool.erase(first)
		pool.push_front(first)
	var out := []
	for c in pool:
		if out.size() >= n:
			break
		if (c == "green" and out.has("red")) or (c == "red" and out.has("green")) or out.has(c):
			continue
		out.append(c)
	return out


## The pinned thing when the list has it, else one picked with the rng.
static func _pick_from(list: PackedStringArray, pinned: String, rng: RandomNumberGenerator) -> String:
	if pinned != "" and list.has(pinned):
		return pinned
	return list[rng.randi_range(0, list.size() - 1)]


static func _make_color(level: int, content: Content, theme_id: String, rng: RandomNumberGenerator, forced: Dictionary) -> Turn:
	var lv := clampi(level, 1, content.level_count("color"))
	var r := content.recipe("color", lv)
	var thing := _pick_from(content.theme_list(theme_id, "color_items"), String(forced.get("item", "")), rng)
	var comes_in: Array = content.item(thing).get("colors", [])
	var pin := String(forced.get("color", ""))
	if not comes_in.has(pin):
		pin = ""
	var list: Array = []
	for c in r.get("colors", []):
		if comes_in.has(c):
			list.append(String(c))
	var slots := int(r["slots"])
	var shelf: Array = []
	var want_color := ""
	if String(r.get("form", "same")) == "mixed":
		var two := _pick_colors(list, 2, pin, rng)
		want_color = two[0]
		for c in two:
			shelf.append(_color_entry(content, thing, c))
		var others := []
		for id in content.theme_items(theme_id):
			if id != thing and not Content.COLORS.has(id):
				others.append(id)
		_shuffle(others, rng)
		var front := []
		var rest := []
		for id in others:
			if String(content.item(id).get("color", "")) == want_color:
				front.append(id)
			else:
				rest.append(id)
		others = front + rest
		for k in mini(slots - 2, others.size()):
			var id: String = others[k]
			shelf.append({"key": id, "sprite": "item_" + id, "scale": 1.0, "oops": "oops_" + id})
	else:
		var cols := _pick_colors(list, slots, pin, rng)
		for c in cols:
			shelf.append(_color_entry(content, thing, c))
		want_color = pin if pin != "" else String(cols[rng.randi_range(0, cols.size() - 1)])
	_shuffle(shelf, rng)
	var sprite := content.variant_sprite(thing, want_color)
	var t := Turn.new()
	t.skill = "color"
	t.level = lv
	t.order_line = "order_%s_%s" % [thing, want_color]
	t.shelf = shelf
	t.wants = [{"key": "%s/%s" % [thing, want_color], "count": 1, "got": 0, "counting": false, "done_line": ""}]
	t.pictures = [{"sprite": sprite, "count": 1, "scale": 1.0, "faded": false, "fill": false, "want": 0}]
	t.base_hint = lv == 1
	return t


static func _color_entry(content: Content, thing: String, c: String) -> Dictionary:
	return {"key": "%s/%s" % [thing, c], "sprite": content.variant_sprite(thing, c), "scale": 1.0, "oops": "oops_%s_%s" % [thing, c]}


static func _make_size(level: int, content: Content, theme_id: String, rng: RandomNumberGenerator, forced: Dictionary) -> Turn:
	var lv := clampi(level, 1, content.level_count("size"))
	var r := content.recipe("size", lv)
	var pool := PackedStringArray()
	for id in content.theme_list(theme_id, "size_items"):
		if content.size_order_text(id, "big") != "":
			pool.append(id)
	if pool.is_empty():
		return null
	var thing := _pick_from(pool, String(forced.get("item", "")), rng)
	var scales: Array = []
	for v in r.get("scales", []):
		scales.append(float(v))
	scales.sort()
	var shelf: Array = []
	for k in scales.size():
		var name := "small" if k == 0 else ("big" if k == scales.size() - 1 else "middle")
		shelf.append({"key": "%s/%s" % [thing, name], "sprite": "item_" + thing, "scale": scales[k],
			"oops": "" if name == "middle" else "oops_%s_%s" % [thing, name]})
	if bool(r.get("other", false)):
		var others := []
		for id in content.theme_items(theme_id):
			if id != thing:
				others.append(id)
		if not others.is_empty():
			var id: String = others[rng.randi_range(0, others.size() - 1)]
			shelf.append({"key": id, "sprite": "item_" + id, "scale": 0.8, "oops": "oops_" + id})
	_shuffle(shelf, rng)
	var size := String(forced.get("size", ""))
	if not size in Content.SIZES:
		size = Content.SIZES[rng.randi_range(0, 1)]
	var wanted_scale: float = scales[-1] if size == "big" else scales[0]
	var t := Turn.new()
	t.skill = "size"
	t.level = lv
	t.order_line = "order_%s_%s" % [thing, size]
	t.shelf = shelf
	t.wants = [{"key": "%s/%s" % [thing, size], "count": 1, "got": 0, "counting": false, "done_line": ""}]
	for sc in scales:
		var is_it: bool = is_equal_approx(sc, wanted_scale)
		t.pictures.append({"sprite": "item_" + thing, "count": 1, "scale": sc, "faded": not is_it, "fill": false, "want": 0 if is_it else -1})
	t.base_hint = lv == 1
	return t


static func _make_shape(level: int, content: Content, rng: RandomNumberGenerator, forced: Dictionary) -> Turn:
	var lv := clampi(level, 1, content.level_count("shape"))
	var r := content.recipe("shape", lv)
	var pin := String(forced.get("shape", ""))
	if not pin in Content.SHAPES:
		pin = ""
	var pool: Array = []
	for sh in r.get("shapes", []):
		pool.append(String(sh))
	_shuffle(pool, rng)
	if pin != "":
		pool.erase(pin)
		pool.push_front(pin)
	var slots := mini(int(r["slots"]), pool.size())
	var picked := pool.slice(0, slots)
	var shelf: Array = []
	for sh in picked:
		shelf.append({"key": "shape/" + sh, "sprite": "shape_" + sh, "scale": 1.0, "oops": "oops_shape_" + sh})
	_shuffle(shelf, rng)
	_square_beside_rectangle(shelf)
	var shape := pin if pin != "" else String(picked[rng.randi_range(0, picked.size() - 1)])
	var t := Turn.new()
	t.skill = "shape"
	t.level = lv
	t.order_line = "order_shape_" + shape
	t.shelf = shelf
	t.wants = [{"key": "shape/" + shape, "count": 1, "got": 0, "counting": false, "done_line": ""}]
	t.pictures = [{"sprite": "shape_" + shape, "count": 1, "scale": 1.0, "faded": false, "fill": false, "want": 0}]
	t.base_hint = lv == 1
	return t


## The square and the rectangle stand side by side in one row of the shelf
## (docs/LEARNING.md §2). Zones lays out rows of four with a short last row.
static func _square_beside_rectangle(shelf: Array) -> void:
	var sq := _index_of_key(shelf, "shape/square")
	var re := _index_of_key(shelf, "shape/rectangle")
	if sq < 0 or re < 0:
		return
	var n := shelf.size()
	if n % 4 == 1 and sq == n - 1:
		# Alone in the bottom row: the square first changes places with slot 0.
		_swap(shelf, sq, 0)
		sq = 0
		re = _index_of_key(shelf, "shape/rectangle")
	var to := sq ^ 1
	if to >= n:
		to = sq - 1
	if re != to:
		_swap(shelf, re, to)


static func _index_of_key(shelf: Array, key: String) -> int:
	for i in shelf.size():
		if String((shelf[i] as Dictionary).get("key", "")) == key:
			return i
	return -1


static func _swap(arr: Array, a: int, b: int) -> void:
	var tmp = arr[a]
	arr[a] = arr[b]
	arr[b] = tmp


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
