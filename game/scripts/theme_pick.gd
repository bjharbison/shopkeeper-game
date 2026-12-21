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
