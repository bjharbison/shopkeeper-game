class_name CustomerMoves
extends RefCounted

## Each customer's small happy move, and the giggle after a wrong thing, as pure
## curves (docs/specs/M2-5.md). t runs 0..1; the view applies the pose to the
## customer sprite about its feet. Every kind is at rest at t = 0 and t = 1.

const KINDS := ["hop", "bounce", "sway", "wiggle", "spin", "stretch"]
const SECONDS := 0.6


## { "offset": Vector2 (design px), "rotation": float (radians), "scale": Vector2 }
static func pose(kind: String, t: float) -> Dictionary:
	var offset := Vector2.ZERO
	var rot := 0.0
	var sc := Vector2.ONE
	match kind:
		"bounce":
			offset.y = -40.0 * absf(sin(TAU * t))
		"sway":
			rot = 0.14 * sin(TAU * t)
		"wiggle":
			rot = 0.08 * sin(3.0 * TAU * t)
		"spin":
			# A paper-doll turn: she shows her edge halfway round, no rotation.
			sc.x = cos(TAU * t)
			offset.y = -20.0 * sin(PI * t)
		"stretch":
			sc = Vector2(1.0 - 0.10 * sin(PI * t), 1.0 + 0.14 * sin(PI * t))
		_:
			offset.y = -60.0 * sin(PI * t)   # hop, and any unknown kind
	return _rest_at_ends(offset, rot, sc, t)


## The same small shake for everyone after a wrong thing (under 3° each way).
static func giggle(t: float) -> Dictionary:
	return _rest_at_ends(Vector2.ZERO, 0.05 * sin(2.0 * TAU * t), Vector2.ONE, t)


static func _rest_at_ends(offset: Vector2, rot: float, sc: Vector2, t: float) -> Dictionary:
	if t <= 0.0 or t >= 1.0:
		return {"offset": Vector2.ZERO, "rotation": 0.0, "scale": Vector2.ONE}
	return {"offset": offset, "rotation": rot, "scale": sc}
