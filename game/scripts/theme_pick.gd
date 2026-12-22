class_name ThemePick
extends RefCounted

## Which shop opens this session (docs/specs/M2-4a.md). Pure: the caller hands
## in the ids, the knob, the last shop and the dice.

const FALLBACK := "corner_shop"


## `known` is every theme id, listed or not. A knob naming one of them opens it
## (so the unlisted corner shop can be asked for). Anything else, "any"
## included: a random listed shop, never `last` when there is another.
static func next(listed: PackedStringArray, known: PackedStringArray, knob: String, last: String, rng: RandomNumberGenerator) -> String:
	if known.has(knob):
		return knob
	if listed.is_empty():
		return FALLBACK
	var pool := PackedStringArray()
	for id in listed:
		if id != last:
			pool.append(id)
	if pool.is_empty():
		pool = listed
	return pool[rng.randi_range(0, pool.size() - 1)]


# ------------------------------------------------------- the start screen (M2-4b)
## Where the shop buttons sit on the start screen (docs/specs/M2-4b.md), in 0..1
## stage units, row by row. n is clamped to 1..6.
static func button_rects(n: int) -> Array:
	n = clampi(n, 1, 6)
	var centres: Array = []
	var size := Vector2.ZERO
	match n:
		1:
			centres = [Vector2(0.50, 0.60)]
			size = Vector2(0.40, 0.44)
		2:
			centres = [Vector2(0.29, 0.58), Vector2(0.71, 0.58)]
			size = Vector2(0.36, 0.44)
		3:
			centres = [Vector2(0.20, 0.58), Vector2(0.50, 0.58), Vector2(0.80, 0.58)]
			size = Vector2(0.26, 0.40)
		4:
			centres = [Vector2(0.29, 0.40), Vector2(0.71, 0.40), Vector2(0.29, 0.77), Vector2(0.71, 0.77)]
			size = Vector2(0.36, 0.32)
		_:
			for i in n:
				centres.append(Vector2([0.20, 0.50, 0.80][i % 3], [0.40, 0.77][i / 3]))
			size = Vector2(0.26, 0.32)
	var out: Array = []
	for c in centres:
		out.append(Rect2(c - size * 0.5, size))
	return out


## Which button is under `pos` (0..1); -1 for none.
static func button_at(rects: Array, pos: Vector2) -> int:
	for i in rects.size():
		if (rects[i] as Rect2).has_point(pos):
			return i
	return -1


## Which shops get a button. "any" → none (the single start target and a
## different shop each time); a known theme id → that one alone; anything else
## ("choose" included) → the first six listed.
static func shown_themes(listed: PackedStringArray, knob: String, known: PackedStringArray) -> PackedStringArray:
	if knob == "any":
		return PackedStringArray()
	if known.has(knob):
		return PackedStringArray([knob])
	return listed.slice(0, 6)
