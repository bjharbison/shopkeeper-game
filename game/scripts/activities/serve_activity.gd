class_name ServeActivity
extends Activity

## Serving customers: a thin adapter over ShopModel, which keeps the serving rules
## (and their tests). Sources are the shelf slots; the one destination is the
## customer, in the layout's default strip.
##
## Since M3-2 a turn may be more than "one named thing" (docs/specs/M3-2.md): the
## plan's "skills" give one skill per turn. A "find" turn is the ShopModel exactly
## as before; any other turn is a Turn from TurnMaker, made the first time anything
## asks about it. The customer is always the model's (its CustomerQueue).

var _model: ShopModel
var _content: Content
var _clear_after := 3   ## wrong tries before the other things step back (help_clear_after)
var _theme_id := "corner_shop"
var _skills := PackedStringArray()
var _level_of: Callable
var _fixed_level := 0
var _turn_rng := RandomNumberGenerator.new()
var _turn: Turn = null
var _turn_at := -1          ## turn() the kept Turn belongs to
var _others_done := 0       ## finished turns that were not "find"
var _step := ""
var _last_item := ""        ## the last counting turn's thing and number, not asked twice running
var _last_n := 0


func id() -> String:
	return "serve"


func start(ctx: Dictionary) -> void:
	_content = ctx.get("content") if ctx.get("content") != null else Content.builtin()
	var cfg: GameConfig = ctx.get("config")
	_clear_after = cfg.help_clear_after if cfg != null else 3
	_fixed_level = cfg.fixed_level if cfg != null else 0
	_theme_id = String(ctx.get("theme_id", "corner_shop"))
	var seed_val := int(ctx.get("seed", 0))
	_model = ShopModel.new(cfg, seed_val, _content, _theme_id)
	_theme_id = _model.theme_id()
	var turns := int(ctx.get("turns", _model.rounds_total))
	var given = ctx.get("skills", null)
	_skills = PackedStringArray(given) if (given is Array or given is PackedStringArray) else PackedStringArray()
	_skills.resize(maxi(0, turns))
	for i in _skills.size():
		if _skills[i] == "" or (_skills[i] != "find" and not TurnMaker.can_make(_skills[i], _content, _theme_id)):
			_skills[i] = "find"
	var lv = ctx.get("level_of", null)
	_level_of = lv if lv is Callable and (lv as Callable).is_valid() else Callable()
	if seed_val > 0:
		_turn_rng.seed = seed_val + 404
	else:
		_turn_rng.randomize()
	_model.rounds_total = _finds()
	_model.start()


## The rules it wraps; tests and fixtures keep using it.
func model() -> ShopModel:
	return _model


## The skill of the turn now being asked.
func turn_skill() -> String:
	var i := turn()
	return _skills[i] if i >= 0 and i < _skills.size() else "find"


## The Turn of the turn now being asked; null on a "find" turn.
func current_turn() -> Turn:
	if _model == null or is_done() or turn_skill() == "find":
		return null
	if _turn == null or _turn_at != turn():
		var level := int(_level_of.call(turn_skill())) if _level_of.is_valid() else maxi(1, _fixed_level)
		_turn = TurnMaker.make(turn_skill(), level, _content, _theme_id, _turn_rng, {"avoid_item": _last_item, "avoid_n": _last_n})
		_turn_at = turn()
	return _turn


## Fixtures and tests: this Turn is the turn now being asked.
func force_turn(t: Turn) -> void:
	if _model == null or t == null:
		return
	var i := turn()
	if i >= _skills.size():
		return
	_skills[i] = t.skill
	_turn = t
	_turn_at = i
	_model.rounds_total = _finds()


func sources() -> Array:
	var out: Array = []
	if _model == null:
		return out
	var t := current_turn()
	if t != null:
		return t.sources()
	for i in _model.shelf.size():
		out.append({"slot": i, "sprite": "item_" + _model.shelf_item(i), "item": _model.shelf_item(i)})
	return out


func dests() -> Array:
	if _model == null:
		return []
	var cid := _model.customer_id()
	return [{"slot": 0, "sprite": String(_content.customer(cid).get("slug", "customer_%d" % cid))}]


func prompt() -> Prompt:
	if _model == null:
		return Prompt.new()
	var t := current_turn()
	if t != null:
		return t.prompt(_model.customer_id())
	return _model.current_prompt(_model.customer_id())


func place(source: int, dest: int) -> String:
	if _model == null or dest != 0 or is_done():
		return "again"
	var t := current_turn()
	if t == null:
		_step = ""
		if _model.deliver(source) != "correct":
			return "again"
		# The model brings the next customer itself, except after its own last turn.
		if _model.is_closing() and not is_done():
			_model.advance_customer()
		return "correct"
	var r := t.place(source)
	if r == "again":
		return "again"
	_step = t.step_line()
	if r == "correct":
		_others_done += 1
		# Only a counting turn is remembered (M3-3): a colour turn's count of 1 would
		# keep the next counting turn from ever asking for one.
		if not t.wants.is_empty() and t.skill == "count":
			_last_item = String(t.wants[0]["key"])
			_last_n = int(t.wants[0]["count"])
		if not is_done():
			_model.advance_customer()
	return r


func step_line() -> String:
	return _step


func slot_count() -> int:
	var t := current_turn()
	return t.shelf.size() if t != null else 0


func again_lines(source: int) -> PackedStringArray:
	var t := current_turn()
	if t != null:
		return t.again_lines(source)
	if _model == null or _model.shelf_item(source).is_empty():
		return PackedStringArray()
	return PackedStringArray(["oops_" + _model.shelf_item(source)])


func thanks_line() -> String:
	return "thanks"


func hint() -> Dictionary:
	if _model == null:
		return super.hint()
	var t := current_turn()
	if t != null:
		var slots := t.hint_slots()
		var also := PackedInt32Array()
		for k in range(1, slots.size()):
			also.append(slots[k])
		return {"source": slots[0] if not slots.is_empty() else -1, "also": also, "dest": 0,
			"strength": TurnHelp.strength(t.base_hint, t.wrong_tries(), _clear_after)}
	# Help grows with each wrong try (docs/specs/M2-6.md).
	var strength := TurnHelp.strength(_model.should_hint(), _model.wrong_attempts(), _clear_after)
	return {"source": _model.order_slot(), "dest": 0, "strength": strength}


## Worked out, never stored: the model's finished turns and the others.
func turn() -> int:
	return _model.round_index + _others_done if _model != null else 0


func is_done() -> bool:
	return _model == null or turn() >= _total()


func progress() -> Vector2i:
	return Vector2i(turn(), _total()) if _model != null else Vector2i.ZERO


## Every turn planned: the model's own and the others.
func _total() -> int:
	return _model.rounds_total + (_skills.size() - _finds())


func _finds() -> int:
	var n := 0
	for s in _skills:
		if s == "find":
			n += 1
	return n
