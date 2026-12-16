class_name BotProvider
extends InputProvider

## A synthetic finger for the bot player (docs/specs/M0-6.md). The bot queues
## taps and drags; the hub polls them out like a real finger: at most one
## sample per frame slot (a sample, then null, then the next sample), so each
## frame of the game sees one step of the gesture. Coordinates are 0..1 stage
## coordinates, the same door every other provider uses.

const SAMPLE_DT := 1.0 / 60.0

var _queue: Array = []        ## Array[InputProvider.Pointer], oldest first
var _t := 0.0
var _gave := false


func start() -> void:
	_gave = false


## Queue a tap: down at the point, then up at the point.
func tap(at: Vector2) -> void:
	_push(at, true)
	_push(at, false)


## Queue a drag: down at from, `steps` moves ending at to, up at to.
func drag(from: Vector2, to: Vector2, steps: int = 6) -> void:
	var n := maxi(1, steps)
	_push(from, true)
	for k in range(1, n + 1):
		_push(from.lerp(to, float(k) / float(n)), true)
	_push(to, false)


func is_idle() -> bool:
	return _queue.is_empty()


func poll() -> InputProvider.Pointer:
	if _gave or _queue.is_empty():
		_gave = false
		return null
	_gave = true
	return _queue.pop_front()


func _push(at: Vector2, down: bool) -> void:
	_t += SAMPLE_DT
	_queue.append(InputProvider.Pointer.new(_t, clampf(at.x, 0.0, 1.0), clampf(at.y, 0.0, 1.0), down, true))
