class_name Session
extends RefCounted

## A session is a plan: a list of activities with a number of turns each
## (docs/specs/M2-3.md). It hands out the current Activity and moves on when one
## is done. The controller (shop.gd) only ever talks to the current activity
## through the one verb, "carry this to there". Plain rules: no nodes.

const KINDS := {"serve": preload("res://scripts/activities/serve_activity.gd")}
const SEED_STEP := 7919

var wrong_total: int = 0             ## every "again" this session; nothing in play reads it

var _plan: Array = []
var _content: Content
var _config: GameConfig
var _seed := 0
var _theme_id := "corner_shop"
var _index := 0
var _current: Activity = Activity.new()
var _turns_before := 0               ## turns finished in the activities before the current one
var _steps := 0                      ## every "more" or "correct" this session (docs/specs/M3-2.md)


## One serving block; its skills come from SkillMix and config.order_skills,
## starting at `offset` (shop.gd passes SessionState.sessions_started).
static func default_plan(config: GameConfig, offset: int = 0) -> Array:
	var turns := config.rounds_per_session if config != null else 10
	var skills := config.order_skills if config != null else PackedStringArray(["find"])
	return [{"activity": "serve", "turns": turns, "skills": SkillMix.block(turns, skills, offset)}]


## Plan entries with an unknown activity or turns < 1 are dropped; an empty plan
## becomes default_plan(config).
func _init(plan: Array, content: Content, config: GameConfig, seed_val: int = 0, theme_id: String = "corner_shop") -> void:
	_content = content if content != null else Content.builtin()
	_config = config if config != null else GameConfig.new()
	_seed = seed_val
	_theme_id = theme_id
	for e in plan:
		if e is Dictionary and KINDS.has(String(e.get("activity", ""))) and int(e.get("turns", 0)) >= 1:
			var kept := {"activity": String(e["activity"]), "turns": int(e["turns"])}
			if e.get("skills") is Array or e.get("skills") is PackedStringArray:
				kept["skills"] = PackedStringArray(e["skills"])
			_plan.append(kept)
	if _plan.is_empty():
		_plan = default_plan(_config)


func start() -> void:
	wrong_total = 0
	_turns_before = 0
	_steps = 0
	_begin(0)


func _begin(i: int) -> void:
	_index = i
	var entry: Dictionary = _plan[i]
	_current = KINDS[entry["activity"]].new()
	var ctx := {
		"content": _content, "config": _config,
		"seed": _seed + i * SEED_STEP if _seed > 0 else 0,
		"theme_id": _theme_id, "turns": int(entry["turns"]), "level": 1,
		"level_of": _level_of,
	}
	if entry.has("skills"):
		ctx["skills"] = entry["skills"]
	_current.start(ctx)


## Until M3-8: every skill at max(1, config.fixed_level).
func _level_of(_skill: String) -> int:
	return maxi(1, _config.fixed_level)


## Never null; after closing it stays the last activity.
func current() -> Activity:
	return _current


func activity_index() -> int:
	return _index


func place(source: int, dest: int) -> String:
	var r := _current.place(source, dest)
	if r == "more":
		_steps += 1
		return "more"
	if r != "correct":
		wrong_total += 1
		return "again"
	_steps += 1
	if _current.is_done() and _index + 1 < _plan.size():
		_turns_before += _current.turn()
		_begin(_index + 1)
	return r


func is_closing() -> bool:
	return _index == _plan.size() - 1 and _current.is_done()


## Turns finished over the whole session = coins shown.
func till() -> int:
	return _turns_before + _current.turn()


func steps() -> int:
	return _steps


func turns_total() -> int:
	var n := 0
	for e in _plan:
		n += int(e["turns"])
	return n


func theme_id() -> String:
	return _theme_id
