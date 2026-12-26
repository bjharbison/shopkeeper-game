class_name TurnMaker
extends RefCounted

## Builds a Turn for a skill and a level from the recipes in skills.json
## (docs/specs/M3-2.md). Static, and seeded only by the rng it is given, so the
## same seed always gives the same turn. Plain rules.


static func can_make(skill: String, content: Content, theme_id: String) -> bool:
	match skill:
		"count":
			return content != null and not content.theme_list(theme_id, "count_items").is_empty() and content.level_count("count") > 0
	return false


## null when it cannot. forced (all optional): item, n, avoid_item, avoid_n, and
## got (fixtures: that many handed over first; an int for the first want, an
## array for one number per want).
static func make(skill: String, level: int, content: Content, theme_id: String, rng: RandomNumberGenerator, forced: Dictionary = {}) -> Turn:
	if not can_make(skill, content, theme_id):
		return null
	var t: Turn
	match skill:
		"count":
			t = _make_count(level, content, theme_id, rng, forced)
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


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
