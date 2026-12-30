class_name BinsMaker
extends RefCounted

## Builds the job of a "one thing at a time into the right place" activity
## (docs/specs/M3-4.md). Rules only, static: no nodes, no pictures, only slugs.
##
## make() answers {} when the theme cannot supply the job, when max_bins < 2 or
## when the activity name is unknown. Otherwise:
## { "by": String,
##   "bins":   [{ "key": String, "sprite": String, "label": Array }],     # label: picture entries
##   "things": [{ "key": String, "sprite": String, "scale": float, "group": String, "oops": String }] }
## A thing belongs in the bin whose key equals its group.

const BIN_SPRITE := "bin_shelf"
## A kind needs two items for its tag and at least one to sort.
const KIND_NEEDS := 3


static func make(activity: String, level: int, things: int, max_bins: int, content: Content,
		theme_id: String, rng: RandomNumberGenerator, forced: Dictionary = {}) -> Dictionary:
	if activity != "restock" or max_bins < 2 or content == null or rng == null:
		return {}
	var recipe := content.recipe("sort", level)
	if recipe.is_empty():
		return {}
	var b := mini(int(recipe.get("bins", 2)), max_bins)
	if b < 2:
		return {}
	var usable := usable_kinds(content, theme_id)
	var color_items := content.theme_list(theme_id, "color_items")
	var size_items := content.theme_list(theme_id, "size_items")
	var colors: Array = recipe.get("colors", []) if recipe.get("colors") is Array else []
	var scales: Array = recipe.get("scales", []) if recipe.get("scales") is Array else []
	var can := {
		"kind": usable.size() >= b,
		"color": not color_items.is_empty() and _colour_room(colors) >= b,
		"size": b == 2 and not size_items.is_empty() and scales.size() == 2,
	}
	var by := ""
	var want := str(forced.get("by", ""))
	if want != "" and bool(can.get(want, false)):
		by = want
	else:
		var open: Array = []
		var listed = recipe.get("by", [])
		if listed is Array:
			for x in listed:
				if bool(can.get(str(x), false)) and not open.has(str(x)):
					open.append(str(x))
		if not open.is_empty():
			by = open[rng.randi_range(0, open.size() - 1)]
		elif usable.size() >= 2:
			by = "kind"
			b = 2
		else:
			return {}
	var n := maxi(0, things)
	var job := {}
	match by:
		"kind":
			job = _kind_job(usable.slice(0, b), BIN_SPRITE, n, content, rng)
		"color":
			job = _color_job(_pick_colors(colors, b, rng), color_items, n, content, rng)
		"size":
			job = _size_job(size_items, scales, n, rng)
	if job.is_empty():
		return {}
	_shuffle(job["things"], rng)
	_both_first(job["things"])
	return job


## "restock": true when the level 1 job can be made with two bins.
static func can_make(activity: String, content: Content, theme_id: String) -> bool:
	if activity != "restock" or content == null:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var things := int(content.recipe("sort", 1).get("things", 4))
	return not make(activity, 1, things, 2, content, theme_id, rng).is_empty()


## The theme's sort_kinds that have enough items, in list order.
static func usable_kinds(content: Content, theme_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for k in content.theme_list(theme_id, "sort_kinds"):
		if not out.has(k) and content.items_of_kind(k).size() >= KIND_NEEDS:
			out.append(k)
	return out


## One bin per kind, in a random left-to-right order; each kind's tag is two of
## its items, which never come out of the crate. (M3-6's "group" job calls this
## with its own kinds and sprite.)
static func _kind_job(kinds: PackedStringArray, sprite: String, things: int, content: Content, rng: RandomNumberGenerator) -> Dictionary:
	var order: Array = Array(kinds)
	_shuffle(order, rng)
	var bins: Array = []
	var left: Array = []       # per bin: the items that may still come out
	for kind in order:
		var items: Array = Array(content.items_of_kind(str(kind)))
		_shuffle(items, rng)
		if items.size() < 2:
			return {}
		bins.append({"key": str(kind), "sprite": sprite, "label": [
			{"sprite": "item_" + str(items[0]), "count": 1}, {"sprite": "item_" + str(items[1]), "count": 1}]})
		left.append(items.slice(2))
	# Shared out as evenly as the candidates allow: round and round the bins in
	# an rng order, so the remainder falls to the first of that order and a kind
	# that runs short leaves its share to the others.
	var turn_order: Array = range(bins.size())
	_shuffle(turn_order, rng)
	var out: Array = []
	var took := true
	while out.size() < things and took:
		took = false
		for bi in turn_order:
			if out.size() >= things:
				break
			var pool: Array = left[bi]
			if pool.is_empty():
				continue
			var id := str(pool.pop_front())
			out.append({"key": id, "sprite": "item_" + id, "scale": 1.0, "group": str(bins[bi]["key"]), "oops": "oops_" + id})
			took = true
	return {"by": "kind", "bins": bins, "things": out}


## One bin per colour. Each thing comes in every colour before the next thing
## begins, so the colour decides the shelf and the thing never does.
static func _color_job(colours: Array, items: PackedStringArray, things: int, content: Content, rng: RandomNumberGenerator) -> Dictionary:
	var b := colours.size()
	var n := items.size()
	if b < 2 or n < 1:
		return {}
	var bins: Array = []
	for c in colours:
		bins.append({"key": str(c), "sprite": BIN_SPRITE, "label": [{"sprite": "swatch_" + str(c), "count": 1}]})
	var s := rng.randi_range(0, n - 1)
	var out: Array = []
	for j in things:
		var id := items[(s + j / b) % n]
		var col := str(colours[j % b])
		out.append({"key": "%s/%s" % [id, col], "sprite": content.variant_sprite(id, col), "scale": 1.0, "group": col,
			"oops": "oops_%s_%s" % [id, col]})
	return {"by": "color", "bins": bins, "things": out}


## Two bins, small and big, and one thing in both sizes.
static func _size_job(items: PackedStringArray, scales: Array, things: int, rng: RandomNumberGenerator) -> Dictionary:
	if items.is_empty() or scales.size() != 2:
		return {}
	var s0 := minf(float(scales[0]), float(scales[1]))
	var s1 := maxf(float(scales[0]), float(scales[1]))
	var id := items[rng.randi_range(0, items.size() - 1)]
	var sprite := "item_" + id
	var small := {"key": "small", "sprite": BIN_SPRITE, "label": [
		{"sprite": sprite, "count": 1, "scale": s0}, {"sprite": sprite, "count": 1, "scale": s1, "faded": true}]}
	var big := {"key": "big", "sprite": BIN_SPRITE, "label": [
		{"sprite": sprite, "count": 1, "scale": s0, "faded": true}, {"sprite": sprite, "count": 1, "scale": s1}]}
	var bins: Array = [small, big] if rng.randi_range(0, 1) == 0 else [big, small]
	var first_small := rng.randi_range(0, 1) == 0
	var out: Array = []
	for j in things:
		var is_small := (j % 2 == 0) == first_small
		var size := "small" if is_small else "big"
		out.append({"key": "%s/%s" % [id, size], "sprite": sprite, "scale": s0 if is_small else s1, "group": size,
			"oops": "oops_%s_%s" % [id, size]})
	return {"by": "size", "bins": bins, "things": out}


## If the first two things belong in the same bin, the second is swapped with the
## first later thing that belongs elsewhere: she meets both shelves straight away.
static func _both_first(things: Array) -> void:
	if things.size() < 3 or things[0]["group"] != things[1]["group"]:
		return
	for k in range(2, things.size()):
		if things[k]["group"] != things[0]["group"]:
			var tmp = things[1]
			things[1] = things[k]
			things[k] = tmp
			return


## n names from a shuffled copy of `list`, taken from the front; never red and
## green together (as TurnMaker picks colours, docs/specs/M3-3.md).
static func _pick_colors(list: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var pool := list.duplicate()
	_shuffle(pool, rng)
	var out := []
	for c in pool:
		if out.size() >= n:
			break
		if (c == "green" and out.has("red")) or (c == "red" and out.has("green")) or out.has(c):
			continue
		out.append(str(c))
	return out


## How many of these colours one row of bins could show (red and green never together).
static func _colour_room(list: Array) -> int:
	var seen := {}
	for c in list:
		seen[str(c)] = true
	return seen.size() - (1 if seen.has("red") and seen.has("green") else 0)


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
