class_name ViewClock
extends RefCounted

## The one clock views animate from (idle bob, pulses, the attract wave).
##
## Normally it is the wall clock. The screenshot harness freezes it so the same
## named state always draws the same picture. Input timing (TouchProvider,
## ReplayProvider) and rules never read this: it is for looks only.

static var _frozen := false
static var _at := 0.0


## Seconds. The wall clock unless frozen.
static func now() -> float:
	return _at if _frozen else Time.get_ticks_msec() / 1000.0


static func freeze(at_seconds: float = 0.0) -> void:
	_frozen = true
	_at = at_seconds


static func unfreeze() -> void:
	_frozen = false


static func is_frozen() -> bool:
	return _frozen
