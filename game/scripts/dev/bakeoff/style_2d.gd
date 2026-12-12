extends Node2D

## Art bake-off (M1-1): styles B (layered 2D / 2.5D) and C (flat vector).
## One node, drawn in `_draw` from the shared BakeoffData and BakeoffArt, so the
## two pictures show the same shop and differ only in treatment.
##
##   C  flat:    solid colour shapes, no outlines, no shading.
##   B  layered: the same shapes with painted shading and a warm outline, on a
##               shop built in depth layers (wall, cabinet, boards with a top
##               face, counter with a top face), soft shadows under everything,
##               and a gentle vignette.
##
## Dev-only. Nothing in the playable game loads this folder.

const Data := preload("res://scripts/dev/bakeoff/bakeoff_data.gd")
const Art := preload("res://scripts/dev/bakeoff/bakeoff_art.gd")

const DESIGN := Vector2(1920, 1080)
const BLEED := 400.0   ## how far backgrounds run past the stage, to cover any screen shape

var mode: int = Art.Mode.FLAT
var data
var _pose: Dictionary = {}
var _soft: GradientTexture2D      # soft round shadow
var _glow: GradientTexture2D      # soft round light
var _vignette: GradientTexture2D


func setup(p_data, p_mode: int) -> void:
	data = p_data
	mode = p_mode
	_pose = data.pose(0)
	_soft = _radial(Color(0.20, 0.10, 0.12, 0.55), Color(0.20, 0.10, 0.12, 0.0))
	_glow = _radial(Color(1.0, 0.97, 0.85, 0.55), Color(1.0, 0.97, 0.85, 0.0))
	_vignette = _radial(Color(0.25, 0.12, 0.10, 0.0), Color(0.25, 0.12, 0.10, 0.34), 0.55)


func set_pose(p: Dictionary) -> void:
	_pose = p
	queue_redraw()


## Where slot i is drawn, 0..1 stage space. Used by the tests.
func slot_stage_pos(i: int) -> Vector2:
	return data.slot_center(i)


func _radial(inner: Color, outer: Color, inner_at: float = 0.0) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([inner_at, 1.0])
	g.colors = PackedColorArray([inner, outer])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


func _px(uv: Vector2) -> Vector2:
	return uv * DESIGN


func _item_xf(center_px: Vector2, scale_mul: float = 1.0) -> Transform2D:
	var half: float = data.ITEM_SIZE * DESIGN.x * 0.5 * scale_mul
	return Transform2D(0.0, Vector2(half, half), 0.0, center_px)


func _draw() -> void:
	if data == null:
		return
	var shaded := mode == Art.Mode.SHADED
	if shaded:
		_draw_room_layered()
	else:
		_draw_room_flat()

	# Shelf items. The ordered item leaves its slot once it is picked up.
	var held: bool = _pose.get("held", false)
	for i in data.ITEMS.size():
		if held and i == data.order_slot():
			continue
		var c := _px(data.slot_center(i))
		if shaded:
			_shadow(c + Vector2(0, 92), Vector2(150, 22), 0.9)
		Art.paint(self, Art.item_parts(data.ITEMS[i]), _item_xf(c), mode)

	_draw_counter(shaded)
	_draw_customer(shaded)

	if _pose.get("bubble", true):
		_draw_bubble(shaded)

	if held:
		var hc := _px(_pose["held_at"])
		var k: float = _pose.get("held_scale", 1.0)
		if shaded:
			# A lifted thing throws its shadow further away: that is the depth cue.
			_shadow(hc + Vector2(14, 122), Vector2(150, 30) * k, 0.55)
		Art.paint(self, Art.item_parts(data.ORDER_ITEM), _item_xf(hc, k), mode)

	if shaded:
		draw_texture_rect(_vignette, Rect2(Vector2(-BLEED, -BLEED), DESIGN + Vector2(BLEED, BLEED) * 2.0), false)


func _shadow(center: Vector2, half: Vector2, strength: float) -> void:
	draw_texture_rect(_soft, Rect2(center - half, half * 2.0), false, Color(1, 1, 1, strength))


# ------------------------------------------------------------- C: flat ----

func _draw_room_flat() -> void:
	var wall := Color(0.76, 0.90, 0.97)
	var floor_c := Color(0.97, 0.80, 0.56)
	draw_rect(Rect2(-BLEED, -BLEED, DESIGN.x + BLEED * 2.0, 800.0 + BLEED), wall)
	draw_rect(Rect2(-BLEED, 800.0, DESIGN.x + BLEED * 2.0, 280.0 + BLEED), floor_c)
	# The spot where the customer stands: the place to bring things to.
	draw_colored_polygon(Art.ellipse(_px(data.CUSTOMER_FEET) + Vector2(0, 8), 215, 40), Color(0.99, 0.88, 0.70))
	# Shelf: a pale panel and two boards.
	var x0 := 0.365 * DESIGN.x
	var x1 := 0.958 * DESIGN.x
	draw_colored_polygon(Art.rrect(Vector2((x0 + x1) * 0.5, 350.0), x1 - x0 + 36.0, 520.0, 34.0), Color(1.0, 0.97, 0.88))
	for row_y in _board_ys():
		draw_colored_polygon(Art.rrect(Vector2((x0 + x1) * 0.5, row_y + 14.0), x1 - x0, 28.0, 14.0), Color(0.84, 0.58, 0.34))


func _board_ys() -> Array:
	# Top of each board: just under the items of each row.
	var ys: Array = []
	for i in data.ITEMS.size():
		var y: float = data.slot_center(i).y * DESIGN.y + data.ITEM_SIZE * DESIGN.x * 0.5 + 2.0
		if not ys.has(y):
			ys.append(y)
	return ys


# ---------------------------------------------------------- B: layered ----

func _draw_room_layered() -> void:
	var full := Rect2(-BLEED, -BLEED, DESIGN.x + BLEED * 2.0, DESIGN.y + BLEED * 2.0)
	# Layer 1: wall, lit from above, with faint wallpaper stripes.
	_vgrad(Rect2(full.position.x, full.position.y, full.size.x, 760.0 + BLEED), Color(1.0, 0.91, 0.74), Color(0.97, 0.80, 0.60))
	var sx := -BLEED
	while sx < DESIGN.x + BLEED:
		draw_rect(Rect2(sx, -BLEED, 34.0, 760.0 + BLEED), Color(1, 1, 1, 0.07))
		sx += 96.0
	# A pool of light behind the customer draws the eye to where things go.
	draw_texture_rect(_glow, Rect2(_px(Vector2(0.165, 0.55)) - Vector2(520, 520), Vector2(1040, 1040)), false)
	# Wainscot and floor.
	_vgrad(Rect2(full.position.x, 700.0, full.size.x, 110.0), Color(0.80, 0.56, 0.38), Color(0.70, 0.46, 0.30))
	draw_rect(Rect2(full.position.x, 694.0, full.size.x, 12.0), Color(0.93, 0.74, 0.52))
	_vgrad(Rect2(full.position.x, 810.0, full.size.x, 270.0 + BLEED), Color(0.86, 0.64, 0.42), Color(0.72, 0.50, 0.32))
	for k in 5:
		var fy := 810.0 + 18.0 + float(k * k) * 14.0 + float(k) * 22.0
		draw_rect(Rect2(full.position.x, fy, full.size.x, 3.0), Color(0.45, 0.28, 0.18, 0.22))
	_shadow(Vector2(DESIGN.x * 0.5, 812.0), Vector2(DESIGN.x * 0.5 + BLEED, 26.0), 0.5)

	# Layer 2: the shelf cabinet, with an inset back and boards that have a top face.
	var x0 := 0.365 * DESIGN.x
	var x1 := 0.958 * DESIGN.x
	var mid := (x0 + x1) * 0.5
	_shadow(Vector2(mid + 10.0, 372.0), Vector2((x1 - x0) * 0.5 + 90.0, 330.0), 0.42)
	var frame := Art.rrect(Vector2(mid, 350.0), x1 - x0 + 64.0, 548.0, 36.0)
	_outlined(frame, Color(0.72, 0.46, 0.27), 5.0)
	draw_polygon(frame, _poly_vgrad(frame, Color(0.80, 0.54, 0.32), Color(0.66, 0.41, 0.24)))
	var back := Art.rrect(Vector2(mid, 350.0), x1 - x0 + 12.0, 496.0, 20.0)
	draw_polygon(back, _poly_vgrad(back, Color(0.93, 0.80, 0.60), Color(1.0, 0.92, 0.76)))
	_vgrad(Rect2(x0 - 6.0, 102.0, x1 - x0 + 12.0, 46.0), Color(0.35, 0.20, 0.12, 0.30), Color(0.35, 0.20, 0.12, 0.0))
	for row_y in _board_ys():
		# shadow the board throws on the back, then its top face, then its front edge
		_vgrad(Rect2(x0 - 6.0, row_y + 30.0, x1 - x0 + 12.0, 40.0), Color(0.35, 0.20, 0.12, 0.32), Color(0.35, 0.20, 0.12, 0.0))
		var top := PackedVector2Array([Vector2(x0 + 14.0, row_y - 14.0), Vector2(x1 - 14.0, row_y - 14.0), Vector2(x1 + 6.0, row_y + 6.0), Vector2(x0 - 6.0, row_y + 6.0)])
		draw_colored_polygon(top, Color(0.95, 0.76, 0.50))
		_vgrad(Rect2(x0 - 6.0, row_y + 6.0, x1 - x0 + 12.0, 24.0), Color(0.80, 0.55, 0.32), Color(0.64, 0.40, 0.23))
		draw_rect(Rect2(x0 - 6.0, row_y + 5.0, x1 - x0 + 12.0, 3.0), Color(1.0, 0.90, 0.70, 0.8))


func _draw_counter(shaded: bool) -> void:
	var r: Rect2 = data.zones.counter_rect()
	var x0 := r.position.x * DESIGN.x
	var x1 := r.end.x * DESIGN.x
	var top := r.position.y * DESIGN.y
	var till_at := Vector2(x1 - 190.0, top + (4.0 if shaded else 0.0))
	var till_xf := Transform2D(0.0, Vector2(118, 118), 0.0, till_at)
	if not shaded:
		draw_rect(Rect2(x0, top, x1 - x0, DESIGN.y - top + BLEED), Color(0.90, 0.45, 0.30))
		draw_colored_polygon(Art.rrect(Vector2((x0 + x1) * 0.5, top + 14.0), x1 - x0 + 40.0, 44.0, 22.0), Color(0.99, 0.66, 0.36))
		Art.paint(self, Art.till_parts(), till_xf, mode)
		return
	# Layer 4 (nearest): the counter has a top you could put things on.
	_shadow(Vector2((x0 + x1) * 0.5, top + 30.0), Vector2((x1 - x0) * 0.5 + 70.0, 60.0), 0.5)
	_vgrad(Rect2(x0, top + 26.0, x1 - x0, DESIGN.y - top + BLEED), Color(0.78, 0.40, 0.26), Color(0.58, 0.27, 0.19))
	var px := x0 + 120.0
	while px < x1:
		draw_rect(Rect2(px, top + 40.0, 4.0, DESIGN.y - top + BLEED), Color(0.35, 0.14, 0.10, 0.22))
		px += 190.0
	var face := PackedVector2Array([Vector2(x0 + 6.0, top - 22.0), Vector2(x1 - 6.0, top - 22.0), Vector2(x1 + 26.0, top + 26.0), Vector2(x0 - 26.0, top + 26.0)])
	_outlined(face, Art.OUTLINE_SHADED, 4.0)
	draw_polygon(face, _poly_vgrad(face, Color(0.99, 0.78, 0.50), Color(0.93, 0.63, 0.38)))
	_vgrad(Rect2(x0 - 26.0, top + 26.0, x1 - x0 + 52.0, 22.0), Color(0.90, 0.56, 0.34), Color(0.74, 0.40, 0.25))
	_vgrad(Rect2(x0 - 20.0, top + 48.0, x1 - x0 + 40.0, 30.0), Color(0.30, 0.12, 0.10, 0.35), Color(0.30, 0.12, 0.10, 0.0))
	_shadow(till_at + Vector2(6, 0), Vector2(120, 18), 0.8)
	Art.paint(self, Art.till_parts(), till_xf, mode)


func _draw_customer(shaded: bool) -> void:
	var feet := _px(data.CUSTOMER_FEET)
	var lift: float = float(_pose.get("lift", 0.0)) * DESIGN.y
	var sq: Vector2 = _pose.get("squash", Vector2.ONE)
	if shaded:
		var shrink := 1.0 - lift / 160.0
		_shadow(feet + Vector2(0, 6), Vector2(190, 34) * shrink, 0.9)
	var unit: float = data.CUSTOMER_HEIGHT * DESIGN.y / 2.4
	var xf := Transform2D(0.0, Vector2(unit * sq.x, unit * sq.y), 0.0, feet - Vector2(0, lift))
	Art.paint(self, Art.customer_parts(_pose.get("happy", false)), xf, mode)


func _draw_bubble(shaded: bool) -> void:
	# docs/specs/M0-4.md: 440 x 300, top edge at y = 60, centred on the strip.
	var strip: float = data.zones.drop_zone_size * DESIGN.x
	var body := Rect2(strip * 0.5 - 220.0, 60.0, 440.0, 300.0)
	var head_top := _px(data.CUSTOMER_FEET) - Vector2(-70.0, data.CUSTOMER_HEIGHT * DESIGN.y + 14.0)
	if shaded:
		_shadow(body.get_center() + Vector2(10, 26), body.size * 0.5 + Vector2(40, 40), 0.42)
	Art.paint_bubble(self, body, head_top, mode)
	# One picture, 210 px tall.
	var xf := Transform2D(0.0, Vector2(105, 105), 0.0, body.get_center())
	Art.paint(self, Art.item_parts(data.ORDER_ITEM), xf, mode)


# ----------------------------------------------------------- small tools --

func _vgrad(r: Rect2, top: Color, bottom: Color) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


func _poly_vgrad(pts: PackedVector2Array, top: Color, bottom: Color) -> PackedColorArray:
	var b := Art.bounds(pts)
	var out := PackedColorArray()
	for v in pts:
		out.append(top.lerp(bottom, (v.y - b.position.y) / maxf(b.size.y, 0.001)))
	return out


func _outlined(pts: PackedVector2Array, col: Color, w: float) -> void:
	var ring := pts.duplicate()
	ring.append(ring[0])
	draw_polyline(ring, col, w * 2.0)
	for v in ring:
		draw_circle(v, w, col)
