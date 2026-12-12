extends RefCounted

## The fixed camera of the cel-shaded 3D style, as plain maths (no nodes).
##
## docs/ARCHITECTURE.md §2.5: rules, the bot and the tests speak 0..1 stage
## coordinates, so a 3D view has to put its things where `Zones` says they are.
## This class is how: `to_plane(uv, z)` answers "where in the 3D room is the
## point the child sees at stage position uv", and `project(world)` goes back.
## The style places every item with `to_plane`, so slots land on the Zones
## centres by construction, and a test proves the round trip.
##
## The stage is 16:9. `hfov_deg` is the HORIZONTAL field of view across the
## stage (Camera3D.KEEP_WIDTH), so a taller screen (16:10 tablet) shows more
## room above and below the stage and never crops its sides.

const STAGE_ASPECT := 16.0 / 9.0

var transform: Transform3D
var hfov_deg: float


func _init(eye: Vector3, target: Vector3, p_hfov_deg: float) -> void:
	transform = Transform3D(Basis.IDENTITY, eye).looking_at(target, Vector3.UP)
	hfov_deg = p_hfov_deg


func _half_w() -> float:
	return tan(deg_to_rad(hfov_deg) * 0.5)


## World-space direction of the ray through stage point uv (0..1, y down).
func ray_dir(uv: Vector2) -> Vector3:
	var hw := _half_w()
	var local := Vector3((uv.x * 2.0 - 1.0) * hw, -(uv.y * 2.0 - 1.0) * hw / STAGE_ASPECT, -1.0)
	return (transform.basis * local).normalized()


## The world point on the plane z = plane_z seen at stage point uv.
func to_plane(uv: Vector2, plane_z: float) -> Vector3:
	var o := transform.origin
	var d := ray_dir(uv)
	if absf(d.z) < 0.000001:
		return o
	var t := (plane_z - o.z) / d.z
	return o + d * t


## Stage point (0..1) at which a world point is seen.
func project(world: Vector3) -> Vector2:
	var local := transform.affine_inverse() * world
	if local.z > -0.000001:
		return Vector2(-1, -1)
	var hw := _half_w()
	var x := (local.x / -local.z) / hw
	var y := (local.y / -local.z) / (hw / STAGE_ASPECT)
	return Vector2(x * 0.5 + 0.5, -y * 0.5 + 0.5)


## World units per stage-width fraction at the given plane: how big to build a
## thing so it is drawn `frac` of the stage width wide.
func world_per_stage_width(plane_z: float) -> float:
	var a := to_plane(Vector2(0.5, 0.5), plane_z)
	var dist := (a - transform.origin).length()
	return 2.0 * dist * _half_w()
