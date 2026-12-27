class_name Select
extends RefCounted

## The drag-and-drop (and tap-then-tap) state machine. It turns the raw Pointer
## stream into shop-level intent — "she grabbed slot 2", "she let go over the
## customer", "she dropped it on nothing" — and knows nothing about whether an
## item is the RIGHT one. shop.gd owns correctness; select.gd owns gesture.
##
## It consumes Pointer samples via feed(), so it is driven identically by a live
## finger (TouchProvider) and by a recording (ReplayProvider) — which is how the
## headless tests play a whole round without a screen. The "first finger wins"
## rule is not re-implemented here: it already lives in TouchProvider, so the
## stream select sees is already single-pointer.
##
## Two interaction modes, chosen by config (interaction_mode):
##   "drag"    — press an item, drag, release. Release over a destination
##               (by default the customer strip) places it there; release
##               anywhere else sends it back to its slot.
##   "tap_tap" — tap an item to pick it up, then tap a destination to place it
##               (tap another item to switch; tap empty space to put it back).
##
## Signals carry slot and destination indices (Zones.dest_at); shop.gd asks the
## session what they mean and reacts.

signal item_grabbed(slot_index: int)              ## lifted off the shelf
signal item_moved(pos: Vector2)                   ## held item should follow (0..1)
signal item_released(source: int, dest: int)     ## let go; dest = zones.dest_at(release position), -1 = nowhere
## A tap on the customer with empty hands ("say it again"). Emitted on a release
## edge when nothing is held, nothing was grabbed during this press, and both the
## press and the release are inside the customer zone. Same rule in both modes;
## in tap_tap a tap on the customer WITH an item held still delivers.
signal customer_tapped()

const _DRAG := "drag"
const _TAP := "tap_tap"

var _zones: Zones
var _mode: String = _DRAG

var _held: int = -1
var _was_down: bool = false
var _tap_down_pos: Vector2 = Vector2.ZERO
var _press_pos: Vector2 = Vector2.ZERO      ## where this press began
var _press_touched_item: bool = false       ## an item was held or grabbed during this press
var _blocked := PackedInt32Array()          ## sources that cannot be picked up (docs/specs/M2-6.md)


func _init(zones: Zones, mode: String = "drag") -> void:
	_zones = zones
	_mode = _TAP if mode == _TAP else _DRAG


func mode() -> String:
	return _mode


## -1 when nothing is held.
func held_slot() -> int:
	return _held


## Clear any held item without signalling (shop calls this between rounds).
func reset() -> void:
	_held = -1
	_was_down = false


## Let go of a held thing without delivering it and without a signal: the
## caller sends it home (docs/specs/M5-2a.md). Returns the slot, -1 when empty.
## The press in progress is forgotten, so its lift does nothing.
func cancel() -> int:
	var slot := _held
	_held = -1
	_was_down = false
	_press_touched_item = true
	return slot


## These sources cannot be grabbed; [] clears. A held item is never dropped by
## this call. A point inside only blocked hit boxes is empty space.
func set_blocked(slots: PackedInt32Array) -> void:
	_blocked = slots.duplicate()


func is_blocked(slot: int) -> bool:
	return _blocked.has(slot)


## Feed one Pointer sample. Safe to call every frame with the latest sample.
func feed(p: InputProvider.Pointer) -> void:
	if p == null:
		return
	var pos := Vector2(p.x, p.y)
	if _mode == _DRAG:
		_feed_drag(pos, p.down)
	else:
		_feed_tap(pos, p.down)
	_was_down = p.down


func _feed_drag(pos: Vector2, down: bool) -> void:
	if down and not _was_down:
		_press_pos = pos
		_try_grab(pos)                         # press edge → grab
		_press_touched_item = _held >= 0
	elif down and _was_down:
		if _held >= 0:
			item_moved.emit(pos)               # drag → follow
	elif (not down) and _was_down:
		if _held >= 0:
			_release_at(pos)                   # release edge → deliver or return
		elif not _press_touched_item:
			_maybe_customer_tap(_press_pos, pos)


func _feed_tap(pos: Vector2, down: bool) -> void:
	if down and not _was_down:
		_tap_down_pos = pos                    # remember where the tap started
	elif (not down) and _was_down:
		var had_item := _held >= 0
		_handle_tap(_tap_down_pos)             # a completed tap
		if not had_item and _held < 0:
			_maybe_customer_tap(_tap_down_pos, pos)
	elif down and _held >= 0:
		item_moved.emit(pos)                   # held item trails the finger between taps


func _handle_tap(pos: Vector2) -> void:
	if _held < 0:
		_try_grab(pos)
		return
	if _zones.dest_at(pos) >= 0:
		_release_at(pos)                       # second tap on a destination → place it
		return
	var j := _zones.item_at(pos, _blocked)
	if j >= 0 and j != _held:
		# Tapped a different item: put the current one back, pick up the new one.
		var old := _held
		_held = -1
		item_released.emit(old, -1)
		_grab(j, pos)
	else:
		# Tapped the same item again, or empty space: put it back.
		var s := _held
		_held = -1
		item_released.emit(s, -1)


func _maybe_customer_tap(press: Vector2, release: Vector2) -> void:
	if _zones.in_customer_zone(press) and _zones.in_customer_zone(release):
		customer_tapped.emit()


func _try_grab(pos: Vector2) -> void:
	if _held >= 0:
		return
	var i := _zones.item_at(pos, _blocked)
	if i >= 0:
		_grab(i, pos)


func _grab(i: int, pos: Vector2) -> void:
	_held = i
	item_grabbed.emit(i)
	item_moved.emit(pos)


func _release_at(pos: Vector2) -> void:
	var dest := _zones.dest_at(pos)
	var slot := _held
	_held = -1
	item_released.emit(slot, dest)
