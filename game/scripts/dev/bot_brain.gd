class_name BotBrain
extends RefCounted

## What the bot player does next, decided only from what a child could see on
## screen (docs/specs/M0-6.md): the pictures in the order bubble and the
## pictures on the shelf. Pure and seeded: the same seed and the same
## observations give the same actions. It never asks the rules which slot is
## right.
##
## Actions: { "kind": "tap", "at": Vector2 } · { "kind": "drag", "from", "to" }
##          { "kind": "wait" } · { "kind": "done" }

var mistake_rate := 0.2
var _rng := RandomNumberGenerator.new()
## The order (its prompt) on which the last pick was a mistake; never two in a row.
var _wrong_on := ""
## The places rule (docs/specs/M3-4.md): turns_done at the last wrong place, the
## place chosen for the thing in hand (tap_tap), and whether this carry has drawn.
var _wrong_at := -1
var _place_at := Vector2(-1, -1)


func _init(seed_val: int = 1, p_mistake_rate: float = 0.2) -> void:
	_rng.seed = seed_val
	mistake_rate = clampf(p_mistake_rate, 0.0, 0.5)


func next_action(obs: Dictionary) -> Dictionary:
	match str(obs.get("screen", "")):
		"title":
			return {"kind": "tap", "at": obs.get("start_at", Vector2(0.5, 0.5))}
		"closing":
			return {"kind": "done"}
		"shop":
			return _shop(obs)
	return {"kind": "wait"}


func _shop(obs: Dictionary) -> Dictionary:
	if obs.get("busy", false):
		return {"kind": "wait"}
	var dest: Vector2 = obs.get("dest_at", Vector2(0.15, 0.55))
	if obs.get("attracting", false):
		return {"kind": "tap", "at": dest}
	var tap_tap: bool = obs.get("mode", "drag") == "tap_tap"
	var places: Array = obs.get("dests", [])
	var things: Array = obs.get("sources", [])
	var match_at := int(obs.get("match", -1))
	if match_at >= 0 and match_at < places.size() and places.size() > 1 and not things.is_empty():
		return _to_place(obs, things[0], places, match_at, tap_tap)
	if tap_tap and int(obs.get("held", -1)) >= 0:
		return {"kind": "tap", "at": dest}

	var prompt: Array = obs.get("prompt", [])
	var sources: Array = obs.get("sources", [])
	var right: Array = []
	var others: Array = []
	# Since M3-3 the shop also says which pictures are still wanted, with their
	# size: the same teddy big and small is two different answers.
	var wanted = obs.get("wanted", null)
	for s in sources:
		if _is_right(s as Dictionary, prompt, wanted):
			right.append(s)
		elif not bool((s as Dictionary).get("blocked", false)):
			others.append(s)   # a stepped-back thing cannot be picked (docs/specs/M2-6.md)
	if right.is_empty():
		return {"kind": "wait"}
	var key := str(prompt)
	if key != _wrong_on:
		_wrong_on = ""
	var pick: Dictionary = right[0]
	# Draw for a mistake every time (keeps the sequence seeded the same way),
	# act on it only when allowed.
	var roll := _rng.randf()
	if roll < mistake_rate and sources.size() >= 2 and not others.is_empty() and _wrong_on.is_empty():
		pick = others[_rng.randi_range(0, others.size() - 1)]
		_wrong_on = key
	else:
		_wrong_on = ""
	var at: Vector2 = pick.get("at", Vector2(0.5, 0.5))
	if tap_tap:
		return {"kind": "tap", "at": at}
	return {"kind": "drag", "from": at, "to": dest}


## One thing, several places (docs/specs/M3-4.md): the shop says which place the
## growing help would show (`match`). One draw for a mistake per carry; never two
## wrong places at the same turns_done, never a blocked place.
func _to_place(obs: Dictionary, thing: Dictionary, places: Array, match_at: int, tap_tap: bool) -> Dictionary:
	var from: Vector2 = thing.get("at", Vector2(0.5, 0.5))
	if tap_tap and int(obs.get("held", -1)) >= 0:
		# The thing is in hand: tap the place chosen when it was picked up.
		var at := _place_at if _place_at.x >= 0.0 else (places[match_at] as Dictionary).get("at", from) as Vector2
		_place_at = Vector2(-1, -1)
		return {"kind": "tap", "at": at}
	var done := int(obs.get("turns_done", 0))
	var others: Array = []
	for j in places.size():
		if j != match_at and not bool((places[j] as Dictionary).get("blocked", false)):
			others.append(places[j])
	var pick: Dictionary = places[match_at]
	var roll := _rng.randf()
	if roll < mistake_rate and not others.is_empty() and _wrong_at != done:
		pick = others[_rng.randi_range(0, others.size() - 1)]
		_wrong_at = done
	var to: Vector2 = pick.get("at", Vector2(0.5, 0.3))
	if tap_tap:
		_place_at = to
		return {"kind": "tap", "at": from}
	return {"kind": "drag", "from": from, "to": to}
static func _is_right(s: Dictionary, prompt: Array, wanted) -> bool:
	if not wanted is Array:
		return prompt.has(s.get("sprite", ""))
	for w in wanted:
		if str(w.get("sprite", "")) == str(s.get("sprite", "")) and absf(float(w.get("scale", 1.0)) - float(s.get("scale", 1.0))) <= 0.01:
			return true
	return false
