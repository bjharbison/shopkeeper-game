class_name TurnHelp
extends RefCounted

## Help that grows inside one turn (docs/specs/M2-6.md, docs/LEARNING.md §3).
## Plain rules: no nodes, no looks. The shop keeps one, resets it on every new
## turn and on every touch, ticks it each frame while she could act, and asks
## shown() what the help should look like.
##
## Two ladders:
##   wrong tries → strength 0..3 (strength())
##   quiet time  → quiet steps 1, 2, 3, … reached at E, 2E, 4E, 6E, … seconds
##                 (E = idle_repeat_seconds); step 1 and every step from 3 on is a
##                 "repeat" (the order is asked again), step 2 is the "wiggle".

## A float sum may land a hair under a step; anything this close counts as there.
const _EPS := 0.0001

var _every := 8.0
var _quiet := 0.0
var _step := 0


func _init(idle_repeat_seconds: float = 8.0) -> void:
	_every = maxf(0.5, idle_repeat_seconds)


## A new turn, or any touch: the quiet clock goes back to zero.
func reset() -> void:
	_quiet = 0.0
	_step = 0


## Fixtures and tests: jump to the start of that step. Fires nothing.
func set_quiet_step(n: int) -> void:
	_step = maxi(0, n)
	_quiet = _starts_at(_step)


func quiet_step() -> int:
	return _step


## Advance the quiet clock (only when `counting`). Returns what fired in this
## tick, in order, each kind at most once: "repeat", "wiggle". Usually empty.
func tick(delta: float, counting: bool) -> PackedStringArray:
	var out := PackedStringArray()
	if not counting:
		return out
	_quiet += maxf(0.0, delta)
	while _quiet + _EPS >= _starts_at(_step + 1):
		_step += 1
		var ev := "wiggle" if _step == 2 else "repeat"
		if not out.has(ev):
			out.append(ev)
	return out


## Quiet seconds at which step n begins: 0, E, 2E, 4E, 6E, …
func _starts_at(n: int) -> float:
	if n <= 0:
		return 0.0
	if n == 1:
		return _every
	return 2.0 * _every * float(n - 1)


## Help strength from wrong tries this turn.
## wrong >= clear_after → 3 · wrong >= 2 → 2 · wrong == 1 → 1 · base_hint → 1 · else 0
static func strength(base_hint: bool, wrong_tries: int, clear_after: int = 3) -> int:
	if wrong_tries >= clear_after:
		return 3
	if wrong_tries >= 2:
		return 2
	if wrong_tries == 1 or base_hint:
		return 1
	return 0


## What the help looks like for a strength and a quiet step:
## { "glow": 0 none | 1 soft | 2 strong, "wiggle": bool, "dim_others": bool, "block_others": bool }
static func shown(p_strength: int, p_quiet_step: int) -> Dictionary:
	var look := {"glow": 0, "wiggle": false, "dim_others": false, "block_others": false}
	if p_strength == 1:
		look["glow"] = 1
	elif p_strength == 2:
		look["glow"] = 2
		look["wiggle"] = true
		look["dim_others"] = true
	elif p_strength >= 3:
		look["glow"] = 2
		look["wiggle"] = true
		look["block_others"] = true
	if p_quiet_step >= 2:
		look["glow"] = maxi(int(look["glow"]), 1)
		look["wiggle"] = true
	return look
