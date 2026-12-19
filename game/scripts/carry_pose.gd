class_name CarryPose
extends RefCounted

## How a carried thing sits in the hand (docs/STYLE_GUIDE.md, "Motion"):
## it grows a little, its shadow drops away, and it leans into its travel.
## Pure numbers; a view steps one of these each frame and copies the results
## onto whatever it draws. Nothing here knows what the thing looks like.
##
##   pose.step(delta, held, pointer_x)      # pointer_x in 0..1 stage widths
##   sprite.scale    = base * pose.scale_mul()
##   sprite.rotation = pose.tilt
##   shadow at sprite.position + pose.shadow_offset(drawn_px), half-size
##   pose.shadow_half(drawn_px), alpha times pose.shadow_strength()
##
## Built for a four-year-old's hand: a trembling finger does not rock the
## thing, a slow drift does not tilt it, and nothing ever swings past the cap.

const LIFT_TAU := 0.07          ## seconds; the lift is nearly done in a fifth of a second
const SPEED_TAU := 0.10         ## seconds; how long the speed is averaged over
const TILT_TAU := 0.12          ## seconds; how quickly the lean follows
const DEAD_SPEED := 0.04        ## stage widths a second; slower than this is "still"
const TILT_PER_SPEED := 0.33    ## radians of lean per stage width a second above DEAD_SPEED
const MAX_SPEED := 3.0          ## a jump (tap-tap, a hitch) counts as no faster than this

var lift := 0.0                 ## 0 on the shelf .. 1 carried
var tilt := 0.0                 ## radians; positive leans right (clockwise)

var _vx := 0.0
var _last_x := 0.0
var _has_last := false


func reset() -> void:
	lift = 0.0
	tilt = 0.0
	_vx = 0.0
	_has_last = false


## Jump straight to carried or to rest, upright. For fixtures and for a view
## that takes over a thing (a hand-over) and wants no leftover motion.
func snap(held: bool) -> void:
	reset()
	lift = 1.0 if held else 0.0


func step(delta: float, held: bool, x: float) -> void:
	if delta <= 0.0:
		return
	var target_tilt := 0.0
	if held:
		if _has_last:
			var v := clampf((x - _last_x) / delta, -MAX_SPEED, MAX_SPEED)
			_vx = lerpf(_vx, v, _toward(delta, SPEED_TAU))
		_last_x = x
		_has_last = true
		var over := absf(_vx) - DEAD_SPEED
		if over > 0.0:
			target_tilt = signf(_vx) * minf(over * TILT_PER_SPEED, deg_to_rad(Style.TILT_MAX_DEG))
	else:
		_vx = 0.0
		_has_last = false
	lift = clampf(lerpf(lift, 1.0 if held else 0.0, _toward(delta, LIFT_TAU)), 0.0, 1.0)
	tilt = lerpf(tilt, target_tilt, _toward(delta, TILT_TAU))


func scale_mul() -> float:
	return lerpf(1.0, Style.CARRY_SCALE, lift)


## Where the shadow's middle is, from the thing's middle; `drawn_px` is the
## thing's drawn height at rest.
func shadow_offset(drawn_px: float) -> Vector2:
	return Style.SHADOW_REST_OFFSET.lerp(Style.SHADOW_LIFT_OFFSET, lift) * drawn_px


func shadow_half(drawn_px: float) -> Vector2:
	return Style.SHADOW_REST_HALF.lerp(Style.SHADOW_LIFT_HALF, lift) * drawn_px


func shadow_strength() -> float:
	return lerpf(Style.SHADOW_REST_STRENGTH, Style.SHADOW_LIFT_STRENGTH, lift)


## The share of the way to a target covered in `delta` seconds; the same pose
## comes out at any frame rate.
static func _toward(delta: float, tau: float) -> float:
	return 1.0 - exp(-delta / tau)
