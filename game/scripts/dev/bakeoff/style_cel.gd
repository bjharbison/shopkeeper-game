extends Node

## Art bake-off (M1-1): style A, cel-shaded 3D with ink outlines and a fixed
## friendly camera. The shop is a real little room built from simple solids;
## a two-tone toon shader and an ink hull give the hand-drawn look.
##
## Everything is placed through CelCamera, so the six shelf slots are seen
## exactly at the `Zones` slot centres: the hit boxes, the bot and the tests keep
## working in 0..1 stage space whatever the style (docs/ARCHITECTURE.md §2.5).
##
## The order bubble stays a flat picture on top of the 3D room (the PNG icon of
## the item, per the proposed style-A asset contract in docs/ART_STYLE.md).
##
## Dev-only. Nothing in the playable game loads this folder.

const Data := preload("res://scripts/dev/bakeoff/bakeoff_data.gd")
const Art := preload("res://scripts/dev/bakeoff/bakeoff_art.gd")
const CelCamera := preload("res://scripts/dev/bakeoff/cel_camera.gd")

const DESIGN := Vector2(1920, 1080)
const EYE := Vector3(0.0, 2.9, 10.0)
const TARGET := Vector3(0.0, 1.25, 0.0)
const HFOV := 46.0
const SHELF_Z := 0.0       ## plane the shelf items stand on
const CUSTOMER_Z := 1.0    ## plane the customer stands on (a step nearer)
const HELD_Z := 1.4        ## a carried item comes toward the child
const INK_WORLD := 0.022   ## ink line thickness in world units

const TOON_SHADER := "
shader_type spatial;
render_mode ambient_light_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float shade = 0.66;
uniform float shine = 0.0;
void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.0, 0.035, ndl);
	vec3 dark = vec3(shade) * vec3(0.93, 0.90, 1.06);
	DIFFUSE_LIGHT += mix(dark, vec3(1.0), lit);
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += vec3(step(0.975, dot(NORMAL, h)) * shine * lit);
}
"

var data
var cam
var _world: Node3D
var _overlay: Node2D
var _customer: Node3D
var _blob: Node3D
var _customer_happy: Node3D
var _customer_rest: Node3D
var _items: Array[Node3D] = []
var _item_home: Array[Vector3] = []
var _item_unit := 1.0
var _customer_unit := 1.0
var _customer_home := Vector3.ZERO
var _stage_h_world := 1.0
var _pose: Dictionary = {}
var _mats: Dictionary = {}
var _ink_mat: StandardMaterial3D
var _toon: Shader
var _ink := 0.02   # ink width in the local units of whatever is being built


func setup(p_data) -> void:
	data = p_data
	cam = CelCamera.new(EYE, TARGET, HFOV)
	_pose = data.pose(0)
	_toon = Shader.new()
	_toon.code = TOON_SHADER
	_ink_mat = StandardMaterial3D.new()
	_ink_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink_mat.albedo_color = Art.OUTLINE_INK
	_ink_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	_build()


func set_stage_origin(v: Vector2) -> void:
	if _overlay:
		_overlay.position = v


## Where slot i is drawn, 0..1 stage space: the item's 3D home, seen through
## the camera. Used by the tests.
func slot_stage_pos(i: int) -> Vector2:
	return cam.project(_item_home[i])


func set_pose(p: Dictionary) -> void:
	_pose = p
	var sq: Vector2 = p.get("squash", Vector2.ONE)
	_customer.scale = Vector3(sq.x, sq.y, sq.x) * _customer_unit
	_customer.position = _customer_home + Vector3(0, float(p.get("lift", 0.0)) * _stage_h_world, 0)
	var shrink := 1.0 - float(p.get("lift", 0.0)) * 6.0
	_blob.scale = Vector3(shrink, 1.0, shrink)
	var happy: bool = p.get("happy", false)
	_customer_happy.visible = happy
	_customer_rest.visible = not happy
	var slot: int = data.order_slot()
	var node := _items[slot]
	if p.get("held", false):
		# Nearer the camera things look bigger, so scale the world size back to
		# keep the drawn size at exactly held_scale.
		var z := HELD_Z
		var k: float = cam.world_per_stage_width(z) / cam.world_per_stage_width(SHELF_Z)
		node.position = cam.to_plane(p["held_at"], z)
		node.scale = Vector3.ONE * _item_unit * k * float(p.get("held_scale", 1.0))
	else:
		node.position = _item_home[slot]
		node.scale = Vector3.ONE * _item_unit
	node.rotation.y = _yaw_to_camera(node.position)
	_overlay.visible = p.get("bubble", true)


## Turn a thing to face the camera, so things at the sides of the stage are not
## seen from the side.
func _yaw_to_camera(pos: Vector3) -> float:
	return atan2(EYE.x - pos.x, EYE.z - pos.z)


# ------------------------------------------------------------------ build --

func _build() -> void:
	_world = Node3D.new()
	add_child(_world)

	var c := Camera3D.new()
	c.transform = cam.transform
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.fov = HFOV
	c.near = 0.5
	c.far = 60.0
	_world.add_child(c)
	c.make_current()

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.76, 0.90, 0.97)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)

	var sun := DirectionalLight3D.new()
	# No cast shadows: on a shelf they smear down the back panel and onto the
	# wall. Each thing gets a flat blob shadow instead, the usual cel answer.
	sun.shadow_enabled = false
	_world.add_child(sun)
	sun.look_at_from_position(Vector3(-3.0, 11.0, 8.0), Vector3(0.4, 1.0, 0.0), Vector3.UP)

	var stage_w0: float = cam.world_per_stage_width(SHELF_Z)
	_item_unit = data.ITEM_SIZE * stage_w0 * 0.5
	_stage_h_world = cam.world_per_stage_width(CUSTOMER_Z) * 9.0 / 16.0
	_customer_unit = data.CUSTOMER_HEIGHT * _stage_h_world / 2.4
	_customer_home = cam.to_plane(data.CUSTOMER_FEET, CUSTOMER_Z)
	var floor_y := _customer_home.y

	# Room: wall, floor, a round rug where the customer stands.
	_ink = INK_WORLD
	_box(_world, Vector3(0, 6.0, -1.6), Vector3(60, 24, 0.2), Color(0.76, 0.90, 0.97), false)
	_box(_world, Vector3(0, floor_y - 0.1, 6.0), Vector3(60, 0.2, 16.0), Color(0.97, 0.80, 0.56), false)
	_cyl(_world, Vector3(_customer_home.x, floor_y + 0.012, CUSTOMER_Z), 0.82, 0.82, 0.024, Color(0.99, 0.88, 0.70), Vector3.ZERO, false)

	# Shelf: back panel and one board under each row of slots.
	var left: Vector3 = cam.to_plane(Vector2(0.362, 0.33), SHELF_Z)
	var right: Vector3 = cam.to_plane(Vector2(0.961, 0.33), SHELF_Z)
	var mid_x := (left.x + right.x) * 0.5
	var width := right.x - left.x
	var board_ys: Array = []
	for i in data.ITEMS.size():
		var home: Vector3 = cam.to_plane(data.slot_center(i), SHELF_Z)
		_item_home.append(home)
		var by: float = home.y - _item_unit
		var seen := false
		for y in board_ys:
			if absf(y - by) < 0.01:
				seen = true
		if not seen:
			board_ys.append(by)
	var top_y: float = board_ys.max() + _item_unit * 2.0 + 0.45
	var bottom_y: float = board_ys.min() - 0.30
	_box(_world, Vector3(mid_x, (top_y + bottom_y) * 0.5, -0.62), Vector3(width + 0.3, top_y - bottom_y, 0.14), Color(1.0, 0.95, 0.84), true, false)
	for by in board_ys:
		_box(_world, Vector3(mid_x, by - 0.06, -0.08), Vector3(width, 0.12, 1.0), Color(0.86, 0.60, 0.36), true, false)

	# Items.
	for i in data.ITEMS.size():
		var n := Node3D.new()
		_world.add_child(n)
		n.position = _item_home[i]
		n.scale = Vector3.ONE * _item_unit
		n.rotation.y = _yaw_to_camera(n.position)
		_ink = INK_WORLD / _item_unit
		_build_item(n, data.ITEMS[i])
		_items.append(n)
		_ink = INK_WORLD
		_cyl(_world, Vector3(_item_home[i].x, _item_home[i].y - _item_unit + 0.004, 0.02), 0.36, 0.36, 0.006, Color(0.66, 0.43, 0.25), Vector3.ZERO, false, Vector3(1.0, 1.0, 0.55))

	# Counter and till, nearest the camera.
	_ink = INK_WORLD
	var cr: Rect2 = data.zones.counter_rect()
	var front_z := 3.0
	var c_left: Vector3 = cam.to_plane(Vector2(cr.position.x, cr.position.y + 0.035), front_z)
	var c_right: Vector3 = cam.to_plane(Vector2(cr.end.x, cr.position.y + 0.035), front_z)
	var c_top := c_left.y
	var c_w := c_right.x - c_left.x
	var c_mid := (c_left.x + c_right.x) * 0.5
	_box(_world, Vector3(c_mid, (c_top + floor_y) * 0.5 - 0.5, front_z - 0.55), Vector3(c_w, c_top - floor_y + 1.0, 1.0), Color(0.90, 0.45, 0.30))
	_box(_world, Vector3(c_mid, c_top - 0.05, front_z - 0.55), Vector3(c_w + 0.16, 0.12, 1.2), Color(0.99, 0.70, 0.40))
	var till := Node3D.new()
	_world.add_child(till)
	till.position = Vector3(c_right.x - 0.72, c_top + 0.01, front_z - 0.6)
	till.scale = Vector3.ONE * 0.42
	_ink = INK_WORLD / 0.42
	_build_till(till)

	_blob = Node3D.new()
	_world.add_child(_blob)
	_blob.position = Vector3(_customer_home.x, floor_y + 0.03, CUSTOMER_Z)
	_cyl(_blob, Vector3.ZERO, 0.50, 0.50, 0.006, Color(0.84, 0.66, 0.46), Vector3.ZERO, false, Vector3(1.0, 1.0, 0.6))

	# Customer (two versions of the arms and mouth, switched by the pose).
	_customer = Node3D.new()
	_world.add_child(_customer)
	_customer.position = _customer_home
	_customer.scale = Vector3.ONE * _customer_unit
	_customer.rotation.y = _yaw_to_camera(_customer_home)
	_ink = INK_WORLD / _customer_unit
	_build_customer(_customer)

	# The bubble: a flat picture over the room.
	var layer := CanvasLayer.new()
	add_child(layer)
	_overlay = Node2D.new()
	_overlay.set_script(_BubbleOverlay)
	_overlay.set("data", data)
	layer.add_child(_overlay)


func _build_item(n: Node3D, id: String) -> void:
	match id:
		"apple":
			_limb(n, Vector3(0.0, 0.50, 0.0), Vector3(0.07, 0.86, 0.0), 0.05, Color(0.45, 0.28, 0.16))
			_ball(n, Vector3(0.34, 0.74, 0.0), Vector3(0.27, 0.07, 0.15), Color(0.36, 0.72, 0.30), Vector3(0, 0, 24))
			_ball(n, Vector3(0.0, -0.20, 0.0), Vector3(0.80, 0.76, 0.80), Color(0.90, 0.20, 0.19), Vector3.ZERO, 0.9)
		"bread":
			_limb(n, Vector3(-0.42, -0.50, 0.0), Vector3(0.42, -0.50, 0.0), 0.50, Color(0.86, 0.60, 0.30))
			for x in [-0.45, 0.0, 0.45]:
				_limb(n, Vector3(x - 0.11, -0.26, 0.45), Vector3(x + 0.11, -0.56, 0.50), 0.05, Color(0.97, 0.82, 0.56), true)
		"teddy":
			var fur := Color(0.66, 0.44, 0.26)
			var pale := Color(0.90, 0.76, 0.56)
			_ball(n, Vector3(-0.44, 0.72, 0.0), Vector3(0.20, 0.20, 0.12), fur)
			_ball(n, Vector3(0.44, 0.72, 0.0), Vector3(0.20, 0.20, 0.12), fur)
			_ball(n, Vector3(-0.56, -0.30, 0.10), Vector3(0.18, 0.30, 0.18), fur, Vector3(0, 0, -18))
			_ball(n, Vector3(0.56, -0.30, 0.10), Vector3(0.18, 0.30, 0.18), fur, Vector3(0, 0, 18))
			_ball(n, Vector3(-0.30, -0.84, 0.22), Vector3(0.21, 0.16, 0.26), fur)
			_ball(n, Vector3(0.30, -0.84, 0.22), Vector3(0.21, 0.16, 0.26), fur)
			_ball(n, Vector3(0.0, -0.44, 0.0), Vector3(0.50, 0.52, 0.44), fur)
			_ball(n, Vector3(0.0, 0.36, 0.0), Vector3(0.50, 0.46, 0.44), fur)
			_ball(n, Vector3(0.0, -0.46, 0.30), Vector3(0.28, 0.30, 0.20), pale, Vector3.ZERO, 0.0, true)
			_ball(n, Vector3(0.0, 0.24, 0.34), Vector3(0.24, 0.18, 0.18), pale, Vector3.ZERO, 0.0, true)
			_ball(n, Vector3(-0.19, 0.46, 0.40), Vector3.ONE * 0.06, Art.DARK, Vector3.ZERO, 0.0, true)
			_ball(n, Vector3(0.19, 0.46, 0.40), Vector3.ONE * 0.06, Art.DARK, Vector3.ZERO, 0.0, true)
			_ball(n, Vector3(0.0, 0.30, 0.51), Vector3(0.07, 0.05, 0.05), Art.DARK, Vector3.ZERO, 0.0, true)
		"balloon":
			var blue := Color(0.22, 0.52, 0.95)
			_limb(n, Vector3(0.0, -0.55, 0.0), Vector3(0.0, -0.98, 0.0), 0.02, Color(0.50, 0.50, 0.55), true)
			_cyl(n, Vector3(0.0, -0.54, 0.0), 0.0, 0.11, 0.16, blue)
			_ball(n, Vector3(0.0, 0.22, 0.0), Vector3(0.62, 0.72, 0.62), blue, Vector3.ZERO, 0.9)
		"flower":
			var pink := Color(0.98, 0.50, 0.70)
			var pot := Color(0.80, 0.42, 0.26)
			var green := Color(0.30, 0.66, 0.30)
			_cyl(n, Vector3(0.0, -0.74, 0.0), 0.40, 0.30, 0.50, pot)
			_cyl(n, Vector3(0.0, -0.46, 0.0), 0.47, 0.47, 0.15, pot.lightened(0.12))
			_limb(n, Vector3(0.0, -0.42, 0.0), Vector3(0.0, 0.34, 0.0), 0.05, green)
			_ball(n, Vector3(0.24, -0.16, 0.0), Vector3(0.24, 0.06, 0.13), green, Vector3(0, 0, 30))
			for k in 6:
				var a := TAU * float(k) / 6.0 + PI * 0.5
				_ball(n, Vector3(cos(a) * 0.32, 0.50 + sin(a) * 0.32, 0.0), Vector3(0.22, 0.22, 0.09), pink)
			_ball(n, Vector3(0.0, 0.50, 0.08), Vector3(0.20, 0.20, 0.13), Color(0.99, 0.82, 0.22), Vector3.ZERO, 0.6)
			(n.get_child(n.get_child_count() - 2) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"fish":
			var orange := Color(0.98, 0.58, 0.14)
			_cyl(n, Vector3(0.70, -0.40, 0.0), 0.0, 0.44, 0.52, orange.darkened(0.12), Vector3(0, 0, 90), true, Vector3(1.0, 1.0, 0.30))
			_ball(n, Vector3(-0.02, 0.08, 0.0), Vector3(0.28, 0.20, 0.05), orange.darkened(0.12), Vector3(0, 0, 20))
			_ball(n, Vector3(-0.10, -0.40, 0.0), Vector3(0.76, 0.48, 0.34), orange, Vector3.ZERO, 0.9)
			_ball(n, Vector3(-0.50, -0.30, 0.25), Vector3.ONE * 0.14, Color.WHITE, Vector3.ZERO, 0.0, true)
			_ball(n, Vector3(-0.54, -0.30, 0.36), Vector3.ONE * 0.07, Art.DARK, Vector3.ZERO, 0.0, true)


func _build_till(n: Node3D) -> void:
	var body := Color(0.22, 0.60, 0.62)
	_box(n, Vector3(0.0, 0.20, 0.0), Vector3(1.50, 0.40, 1.0), body.darkened(0.15))
	_box(n, Vector3(0.0, 0.72, -0.05), Vector3(1.20, 0.66, 0.8), body)
	_box(n, Vector3(-0.18, 0.82, 0.36), Vector3(0.56, 0.30, 0.04), Color(0.86, 0.96, 0.92), false)
	_ball(n, Vector3(0.34, 0.86, 0.36), Vector3(0.09, 0.09, 0.05), Color(0.99, 0.80, 0.22), Vector3.ZERO, 0.0, true)
	_ball(n, Vector3(0.34, 0.60, 0.36), Vector3(0.09, 0.09, 0.05), Color(0.95, 0.36, 0.30), Vector3.ZERO, 0.0, true)
	_ball(n, Vector3(0.0, 0.20, 0.50), Vector3(0.10, 0.10, 0.05), Color(0.99, 0.80, 0.22), Vector3.ZERO, 0.0, true)


func _build_customer(n: Node3D) -> void:
	_ball(n, Vector3(-0.25, 0.09, 0.10), Vector3(0.21, 0.11, 0.32), Art.SHOES)
	_ball(n, Vector3(0.25, 0.09, 0.10), Vector3(0.21, 0.11, 0.32), Art.SHOES)
	_limb(n, Vector3(-0.22, 0.16, 0.0), Vector3(-0.22, 0.44, 0.0), 0.14, Art.TROUSERS)
	_limb(n, Vector3(0.22, 0.16, 0.0), Vector3(0.22, 0.44, 0.0), 0.14, Art.TROUSERS)
	_limb(n, Vector3(0.0, 0.76, 0.0), Vector3(0.0, 1.00, 0.0), 0.50, Art.SHIRT)
	_ball(n, Vector3(0.0, 1.86, 0.0), Vector3(0.52, 0.50, 0.50), Art.SKIN)
	_ball(n, Vector3(0.0, 1.97, -0.10), Vector3(0.57, 0.48, 0.54), Art.HAIR)
	_ball(n, Vector3(-0.19, 1.84, 0.455), Vector3(0.065, 0.075, 0.05), Art.DARK, Vector3.ZERO, 0.0, true)
	_ball(n, Vector3(0.19, 1.84, 0.455), Vector3(0.065, 0.075, 0.05), Art.DARK, Vector3.ZERO, 0.0, true)
	_ball(n, Vector3(-0.33, 1.70, 0.38), Vector3(0.09, 0.07, 0.04), Color(0.97, 0.52, 0.50), Vector3.ZERO, 0.0, true)
	_ball(n, Vector3(0.33, 1.70, 0.38), Vector3(0.09, 0.07, 0.04), Color(0.97, 0.52, 0.50), Vector3.ZERO, 0.0, true)

	_customer_rest = Node3D.new()
	n.add_child(_customer_rest)
	_arm(_customer_rest, Vector3(-0.46, 1.16, 0.0), Vector3(-0.66, 0.62, 0.10))
	_arm(_customer_rest, Vector3(0.46, 1.16, 0.0), Vector3(0.88, 1.02, 0.20))
	# Smile: a ring sunk into the face so only its lower arc shows.
	var ring := TorusMesh.new()
	ring.inner_radius = 0.165
	ring.outer_radius = 0.215
	var smile := MeshInstance3D.new()
	smile.mesh = ring
	smile.material_override = _mat(Art.DARK, 0.0)
	smile.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(64.0), 0, 0)), Vector3(0.0, 1.80, 0.40))
	smile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_customer_rest.add_child(smile)

	_customer_happy = Node3D.new()
	n.add_child(_customer_happy)
	_arm(_customer_happy, Vector3(-0.46, 1.16, 0.0), Vector3(-0.98, 1.80, 0.10))
	_arm(_customer_happy, Vector3(0.46, 1.16, 0.0), Vector3(0.98, 1.80, 0.10))
	_ball(_customer_happy, Vector3(0.0, 1.69, 0.44), Vector3(0.19, 0.13, 0.06), Color(0.62, 0.16, 0.22), Vector3.ZERO, 0.0, true)
	_customer_happy.visible = false


func _arm(parent: Node3D, shoulder: Vector3, hand: Vector3) -> void:
	_limb(parent, shoulder, shoulder.lerp(hand, 0.78), 0.11, Art.SHIRT)
	_ball(parent, hand, Vector3.ONE * 0.14, Art.SKIN)


# ------------------------------------------------------------- primitives --

func _mat(col: Color, shine: float) -> ShaderMaterial:
	var key := "%s|%.2f" % [col.to_html(), shine]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = _toon
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("shine", shine)
	_mats[key] = m
	return m


func _put(parent: Node3D, mesh: Mesh, hull: Mesh, xf: Transform3D, hull_xf: Transform3D, col: Color, shine: float, bare: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(col, shine)
	mi.transform = xf
	if bare:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if bare or hull == null:
		return
	var h := MeshInstance3D.new()
	h.mesh = hull
	h.material_override = _ink_mat
	h.transform = hull_xf
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(h)


func _ball(parent: Node3D, pos: Vector3, radii: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, shine: float = 0.0, bare: bool = false) -> void:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 48
	m.rings = 24
	var rot := Basis.from_euler(rot_deg * PI / 180.0)
	var xf := Transform3D(rot * Basis.from_scale(radii), pos)
	var hxf := Transform3D(rot * Basis.from_scale(radii + Vector3.ONE * _ink), pos)
	_put(parent, m, m, xf, hxf, col, shine, bare)


func _limb(parent: Node3D, a: Vector3, b: Vector3, r: float, col: Color, bare: bool = false) -> void:
	var len := (b - a).length()
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = len + r * 2.0
	m.radial_segments = 32
	var h := CapsuleMesh.new()
	h.radius = r + _ink
	h.height = len + (r + _ink) * 2.0
	h.radial_segments = 32
	var dir := (b - a).normalized()
	var basis := Basis.IDENTITY
	if absf(dir.dot(Vector3.UP)) < 0.9999:
		basis = Basis(Quaternion(Vector3.UP, dir))
	var xf := Transform3D(basis, (a + b) * 0.5)
	_put(parent, m, h, xf, xf, col, 0.0, bare)


func _cyl(parent: Node3D, pos: Vector3, r_top: float, r_bottom: float, height: float, col: Color, rot_deg: Vector3 = Vector3.ZERO, ink: bool = true, squash: Vector3 = Vector3.ONE) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = 40
	var h: CylinderMesh = null
	if ink:
		h = CylinderMesh.new()
		h.top_radius = r_top + _ink
		h.bottom_radius = r_bottom + _ink
		h.height = height + _ink * 2.0
		h.radial_segments = 40
	var xf := Transform3D(Basis.from_euler(rot_deg * PI / 180.0) * Basis.from_scale(squash), pos)
	_put(parent, m, h, xf, xf, col, 0.0, false)


func _box(parent: Node3D, pos: Vector3, size: Vector3, col: Color, ink: bool = true, casts: bool = true) -> void:
	var m := BoxMesh.new()
	m.size = size
	var h: BoxMesh = null
	if ink:
		h = BoxMesh.new()
		h.size = size + Vector3.ONE * _ink * 2.0
	var xf := Transform3D(Basis.IDENTITY, pos)
	_put(parent, m, h, xf, xf, col, 0.0, false)
	if not casts:
		(parent.get_child(parent.get_child_count() - (2 if ink else 1)) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ----------------------------------------------------------------- bubble --

const _BubbleOverlay := preload("res://scripts/dev/bakeoff/cel_bubble.gd")


## Where the ordered item is drawn right now, 0..1 stage space. Used by the tests.
func order_item_stage_pos() -> Vector2:
	return cam.project(_items[data.order_slot()].position)
