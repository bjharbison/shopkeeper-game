class_name TouchProvider
extends InputProvider

## Turns touch (and mouse, via emulate_touch_from_mouse) into normalized Pointer
## samples.
##
## FIRST FINGER WINS: once a finger is down it owns the pointer. A second touch
## is ignored until the owning finger lifts. A 4-year-old rests a palm or a
## second hand on the screen constantly; this rule keeps that from yanking the
## cursor around.
##
## Events are pushed in via feed_event() (InputHub forwards _input events). poll()
## hands the waiting samples out oldest first, then null until the next event — so
## the provider has no dependency on being inside the SceneTree and is
## unit-testable headless by feeding synthetic events.
##
## EVERY PRESS AND LIFT IS KEPT. A small child's tap can begin and end between two
## frames (and a slow tablet has long frames); if only the newest sample survived,
## that tap would reach the game as a lone "up" and do nothing. Moves between two
## polls fold into the newest one, so the queue holds at most a few samples per
## press however many drag events the screen sends.

var _start_ms: int = 0
var _stage: Rect2 = Rect2(0, 0, 1920, 1080)   ## where the stage is, in event coordinates
var _active_index: int = -1               ## finger index that owns the pointer, -1 = none
var _queue: Array[InputProvider.Pointer] = []   ## waiting for poll(), oldest first
var _last_is_move: bool = false           ## the newest queued sample is a drag move
var _last_pos: Vector2 = Vector2.ZERO     ## the owner's last position, in event coordinates


func _init(viewport_size: Vector2 = Vector2(1920, 1080)) -> void:
	set_viewport_size(viewport_size)


## The stage rectangle, in the same coordinates the events arrive in. A touch
## is normalized across it and clamped to its edges (docs/specs/M0-9.md).
## Rectangles with zero or negative size are ignored.
func set_stage(rect: Rect2) -> void:
	if rect.size.x > 0.0 and rect.size.y > 0.0:
		_stage = rect


## The whole area is the stage (the Phase 1 behavior).
func set_viewport_size(size: Vector2) -> void:
	set_stage(Rect2(Vector2.ZERO, size))


func start() -> void:
	_start_ms = Time.get_ticks_msec()
	_active_index = -1
	_queue.clear()
	_last_is_move = false


## Feed a raw input event. Accepts InputEventScreenTouch / InputEventScreenDrag
## (mouse events become these when emulate_touch_from_mouse is on).
func feed_event(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		_handle_touch(te.index, te.position, te.pressed)
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		_handle_drag(de.index, de.position)


func _handle_touch(index: int, position: Vector2, pressed: bool) -> void:
	if pressed:
		if _active_index == -1:
			_active_index = index          # first finger wins
			_last_pos = position
			_emit(position, true, false)
		# a second finger while one is already down: ignored
	else:
		if index == _active_index:
			_emit(position, false, false)  # owner lifted
			_active_index = -1


func _handle_drag(index: int, position: Vector2) -> void:
	if index == _active_index:
		_last_pos = position
		_emit(position, true, true)


## The app is leaving the screen (docs/specs/M5-2a.md): if a finger owns the
## pointer, queue a lift at its last position and forget the owner. A finger
## still on the glass is ignored until it has lifted and pressed again (its
## drags and its lift match no owner; a press always starts fresh).
func release_all() -> void:
	if _active_index == -1:
		return
	_emit(_last_pos, false, false)
	_active_index = -1


## Queue one sample. A move replaces a move still waiting; a press or a lift is
## always added, and a press keeps its own position (the grab is tried there).
func _emit(position: Vector2, down: bool, is_move: bool) -> void:
	var nx := clampf((position.x - _stage.position.x) / _stage.size.x, 0.0, 1.0)
	var ny := clampf((position.y - _stage.position.y) / _stage.size.y, 0.0, 1.0)
	var t := float(Time.get_ticks_msec() - _start_ms) / 1000.0
	var sample := InputProvider.Pointer.new(t, nx, ny, down, true)
	if is_move and _last_is_move and not _queue.is_empty():
		_queue[_queue.size() - 1] = sample
	else:
		_queue.append(sample)
	_last_is_move = is_move


func poll() -> InputProvider.Pointer:
	if _queue.is_empty():
		return null
	var sample: InputProvider.Pointer = _queue.pop_front()
	if _queue.is_empty():
		_last_is_move = false
	return sample


func stop() -> void:
	_active_index = -1
	_queue.clear()
	_last_is_move = false
