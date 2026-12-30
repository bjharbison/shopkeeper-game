class_name BinsActivity
extends Activity

## Rules for every "one thing at a time into the right place" activity
## (docs/specs/M3-4.md): a job from BinsMaker, one thing out at a time, a place
## per bin. A thing offered to another place comes back; nothing is ever lost.
## Plain rules: no nodes, no pictures, only slugs. Subclasses name the job.

var _content: Content
var _level := 1
var _clear_after := 3
var _job: Dictionary = {}
var _things: Array = []
var _bins: Array = []
var _holds: Array = []        ## per bin: [{ "sprite", "scale" }], oldest first
var _at := 0                  ## things put away
var _wrong := 0               ## wrong tries on the thing now out
var _last: Dictionary = {}


func skill() -> String: return ""             # subclass: the ladder skill this activity trains
func job_name() -> String: return ""          # subclass: the BinsMaker activity name
func line() -> String: return ""              # subclass: the invitation's slug
func done_line() -> String: return ""         # subclass: said after the last thing
func picture() -> String: return ""           # subclass: the bubble picture for the invitation
func speaker() -> int: return 0               # 0 = the helper voice (pitch 1.0, as title.gd's HELPER)


## What BinsMaker made (tests, fixtures).
func job() -> Dictionary:
	return _job.duplicate(true)


## On the thing now out.
func wrong_tries() -> int:
	return _wrong


func level() -> int:
	return _level


func start(ctx: Dictionary) -> void:
	_content = ctx.get("content") if ctx.get("content") != null else Content.builtin()
	var cfg: GameConfig = ctx.get("config")
	_clear_after = cfg.help_clear_after if cfg != null else 3
	var lv = ctx.get("level_of", null)
	if lv is Callable and (lv as Callable).is_valid():
		_level = int((lv as Callable).call(skill()))
	else:
		_level = maxi(1, cfg.fixed_level) if cfg != null else 1
	_level = clampi(_level, 1, maxi(1, _content.level_count(skill())))
	var rng := RandomNumberGenerator.new()
	var seed_val := int(ctx.get("seed", 0))
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	var turns := int(ctx.get("turns", int(_content.recipe(skill(), _level).get("things", 4))))
	var forced = ctx.get("forced", {})
	_job = BinsMaker.make(job_name(), _level, turns, ActivityLayout.max_bins(cfg.hit_box_size if cfg != null else 0.22),
		_content, String(ctx.get("theme_id", "corner_shop")), rng, forced if forced is Dictionary else {})
	_things = _job.get("things", [])
	_bins = _job.get("bins", [])
	_holds = []
	for b in _bins:
		_holds.append([])
	_at = 0
	_wrong = 0
	_last = {}


func sources() -> Array:
	if is_done():
		return []
	var t: Dictionary = _things[_at]
	return [{"slot": 0, "sprite": t["sprite"], "item": t["key"], "scale": float(t["scale"])}]


func slot_count() -> int:
	return 1


func slot_centers() -> PackedVector2Array:
	return PackedVector2Array([ActivityLayout.THING])


func dests() -> Array:
	var out: Array = []
	if _bins.is_empty():
		return out
	var rects := ActivityLayout.bin_rects(_bins.size())
	for i in _bins.size():
		var b: Dictionary = _bins[i]
		out.append({"slot": i, "sprite": b["sprite"], "rect": rects[i], "label": (b["label"] as Array).duplicate(true),
			"holds": (_holds[i] as Array).duplicate(true)})
	return out


func prompt() -> Prompt:
	return Prompt.single(line(), picture(), speaker())


func place(source: int, dest: int) -> String:
	if source != 0 or dest < 0 or dest >= _bins.size() or is_done():
		return "again"
	var t: Dictionary = _things[_at]
	if str(t["group"]) != str(_bins[dest]["key"]):
		_wrong += 1
		return "again"
	(_holds[dest] as Array).append({"sprite": t["sprite"], "scale": float(t["scale"])})
	_last = {"skill": skill(), "wrong": _wrong}
	_at += 1
	_wrong = 0
	return "correct"


func again_lines(_source: int) -> PackedStringArray:
	if is_done() or str(_things[_at].get("oops", "")) == "":
		return PackedStringArray()
	return PackedStringArray([str(_things[_at]["oops"])])


func thanks_line() -> String:
	return done_line() if is_done() else ""


func hint() -> Dictionary:
	if is_done():
		return {"source": -1, "dest": -1, "strength": 0}
	return {"source": 0, "dest": _right_bin(), "on": "dest", "strength": TurnHelp.strength(_level == 1, _wrong, _clear_after)}


func turn() -> int:
	return _at


func is_done() -> bool:
	return _at >= _things.size()


func progress() -> Vector2i:
	return Vector2i(_at, _things.size())


## { skill, wrong } of the thing just put away (M3-8 reads it); {} before any.
func last_turn() -> Dictionary:
	return _last.duplicate()


func manners() -> Dictionary:
	return {"say_each_turn": false, "say_after_again": false, "celebrate": "light", "source_is_coin": false}


func coins() -> int:
	return 0


func playable(content: Content, theme_id: String, config: GameConfig = null) -> bool:
	return BinsMaker.can_make(job_name(), content, theme_id) \
		and ActivityLayout.max_bins(config.hit_box_size if config != null else 0.22) >= 2


func _right_bin() -> int:
	var group := str(_things[_at]["group"])
	for i in _bins.size():
		if str(_bins[i]["key"]) == group:
			return i
	return -1
