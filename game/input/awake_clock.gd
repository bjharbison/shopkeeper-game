class_name AwakeClock
extends RefCounted

## When the tablet may sleep (docs/specs/M5-2a.md §3). Plain: no nodes, no
## engine calls. The hub ticks it and tells the screen when keep_on() changes.

var _awake_seconds := 180.0
var _quiet := 0.0


## 30..3600; 0 (or less) = never let it sleep.
static func clamp_seconds(s: float) -> float:
	return 0.0 if s <= 0.0 else clampf(s, 30.0, 3600.0)


func _init(awake_seconds: float = 180.0) -> void:
	_awake_seconds = clamp_seconds(awake_seconds)


## Any sample with the finger down, or any press.
func touched() -> void:
	_quiet = 0.0


func tick(delta: float) -> void:
	_quiet += maxf(0.0, delta)


## True until awake_seconds have passed since the last touch.
func keep_on() -> bool:
	return _awake_seconds <= 0.0 or _quiet < _awake_seconds
