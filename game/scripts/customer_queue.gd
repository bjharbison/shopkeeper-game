class_name CustomerQueue
extends RefCounted

## Who comes to the counter next (docs/specs/M2-5.md). Rules only: no nodes.
## A shuffled bag: every customer comes once before anyone comes again, the bag
## is reshuffled when it runs out, and the first of a new bag is never the one
## just served (when there are at least two). Its own RNG, so it never disturbs
## the shelf and order sequence of a seeded ShopModel.

var _ids: PackedInt32Array
var _bag: Array = []
var _current := 1
var _rng := RandomNumberGenerator.new()


## seed_val 0 = random. An empty list behaves as [1].
func _init(ids: PackedInt32Array = PackedInt32Array(), seed_val: int = 0) -> void:
	_ids = ids if not ids.is_empty() else PackedInt32Array([1])
	if seed_val > 0:
		_rng.seed = seed_val
	else:
		_rng.randomize()
	_refill(-1)
	_current = _bag.pop_front()


## The customer at the counter.
func current() -> int:
	return _current


## The next one comes in.
func advance() -> int:
	if _bag.is_empty():
		_refill(_current)
	_current = _bag.pop_front()
	return _current


## Fixtures and tests only: that customer is at the counter now. An id outside
## the list changes nothing; the bag is left as it is.
func set_current(id: int) -> void:
	if id in _ids:
		_current = id


func _refill(just_served: int) -> void:
	_bag = Array(_ids)
	for i in range(_bag.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = _bag[i]
		_bag[i] = _bag[j]
		_bag[j] = tmp
	if _bag.size() >= 2 and _bag[0] == just_served:
		var tmp = _bag[0]
		_bag[0] = _bag[1]
		_bag[1] = tmp
