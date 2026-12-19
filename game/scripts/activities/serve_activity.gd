class_name ServeActivity
extends Activity

## Serving customers: a thin adapter over ShopModel, which keeps the serving rules
## (and their tests). Sources are the shelf slots; the one destination is the
## customer, in the layout's default strip.

var _model: ShopModel
var _content: Content


func id() -> String:
	return "serve"


func start(ctx: Dictionary) -> void:
	_content = ctx.get("content") if ctx.get("content") != null else Content.builtin()
	_model = ShopModel.new(ctx.get("config"), int(ctx.get("seed", 0)), _content, String(ctx.get("theme_id", "corner_shop")))
	_model.rounds_total = int(ctx.get("turns", _model.rounds_total))
	_model.start()


## The rules it wraps; tests and fixtures keep using it.
func model() -> ShopModel:
	return _model


func sources() -> Array:
	var out: Array = []
	if _model == null:
		return out
	for i in _model.shelf.size():
		out.append({"slot": i, "sprite": "item_" + _model.shelf_item(i), "item": _model.shelf_item(i)})
	return out


func dests() -> Array:
	if _model == null:
		return []
	var cid := _model.customer_id()
	return [{"slot": 0, "sprite": String(_content.customer(cid).get("slug", "customer_%d" % cid))}]


func prompt() -> Prompt:
	return _model.current_prompt(_model.customer_id()) if _model != null else Prompt.new()


func place(source: int, dest: int) -> String:
	if _model == null or dest != 0:
		return "again"
	return "correct" if _model.deliver(source) == "correct" else "again"


func again_lines(source: int) -> PackedStringArray:
	if _model == null or _model.shelf_item(source).is_empty():
		return PackedStringArray()
	return PackedStringArray(["oops_" + _model.shelf_item(source)])


func thanks_line() -> String:
	return "thanks"


func hint() -> Dictionary:
	if _model == null:
		return super.hint()
	var strength := 0
	if _model.wrong_attempts() > 0:
		strength = 2
	elif _model.should_hint():
		strength = 1
	return {"source": _model.order_slot(), "dest": 0, "strength": strength}


func turn() -> int:
	return _model.round_index if _model != null else 0


func is_done() -> bool:
	return _model == null or _model.is_closing()


func progress() -> Vector2i:
	return Vector2i(_model.round_index, _model.rounds_total) if _model != null else Vector2i.ZERO
