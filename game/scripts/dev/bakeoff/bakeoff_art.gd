extends RefCounted

## Art bake-off (M1-1): the shop's things as lists of simple 2D parts, and one
## painter that can draw the same parts three ways. Sharing the shapes keeps
## the comparison honest: styles B and C (and the bubble picture in style A)
## differ in treatment, not in drawing skill.
##
## Parts are in "unit" space: an item fits in -1..1 with y down; a customer
## stands with feet at (0, 0) and is 2.4 units tall (y negative is up).
##
## Dev-only. Nothing in the playable game loads this folder.

enum Mode { FLAT, SHADED, INK }

const OUTLINE_SHADED := Color(0.36, 0.22, 0.16)
const OUTLINE_INK := Color(0.13, 0.10, 0.15)

const SKIN := Color(0.90, 0.69, 0.52)
const HAIR := Color(0.36, 0.22, 0.14)
const SHIRT := Color(0.56, 0.40, 0.82)
const TROUSERS := Color(0.24, 0.34, 0.60)
const SHOES := Color(0.90, 0.30, 0.28)
const DARK := Color(0.16, 0.12, 0.13)


# ----------------------------------------------------------------- shapes --

static func ellipse(c: Vector2, rx: float, ry: float, rot_deg: float = 0.0, n: int = 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rot := deg_to_rad(rot_deg)
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


static func rrect(c: Vector2, w: float, h: float, r: float, n: int = 8) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var hw := w * 0.5
	var hh := h * 0.5
	r = minf(r, minf(hw, hh))
	var corners := [Vector2(hw - r, -hh + r), Vector2(hw - r, hh - r), Vector2(-hw + r, hh - r), Vector2(-hw + r, -hh + r)]
	for k in 4:
		var a0 := -PI * 0.5 + PI * 0.5 * float(k)
		for i in n + 1:
			var a := a0 + PI * 0.5 * float(i) / float(n)
			pts.append(c + corners[k] + Vector2(cos(a), sin(a)) * r)
	return pts


static func arc(c: Vector2, r: float, from_deg: float, to_deg: float, n: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(from_deg, to_deg, float(i) / float(n)))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


## A filled part. opts: "shine" (bool), "bare" (bool: no outline, e.g. eyes).
static func fill(col: Color, pts: PackedVector2Array, opts: Dictionary = {}) -> Dictionary:
	var d := {"pts": pts, "col": col}
	d.merge(opts)
	return d


## A stroked part with round ends (stems, strings, arms, smiles).
static func stroke(col: Color, pts: PackedVector2Array, w: float, opts: Dictionary = {}) -> Dictionary:
	var d := {"line": pts, "w": w, "col": col}
	d.merge(opts)
	return d


# ------------------------------------------------------------------ items --

static func item_ids() -> PackedStringArray:
	return ["apple", "bread", "teddy", "balloon", "flower", "fish"]


static func item_parts(id: String) -> Array:
	match id:
		"apple":
			return [
				stroke(Color(0.45, 0.28, 0.16), [Vector2(0.0, -0.50), Vector2(0.07, -0.88)], 0.10),
				fill(Color(0.36, 0.72, 0.30), ellipse(Vector2(0.36, -0.74), 0.27, 0.13, -24.0)),
				fill(Color(0.90, 0.20, 0.19), ellipse(Vector2(0.0, 0.14), 0.80, 0.74), {"shine": true}),
			]
		"bread":
			var crust := Color(0.86, 0.60, 0.30)
			var score := Color(0.97, 0.82, 0.56)
			return [
				fill(crust, rrect(Vector2(0.0, 0.20), 1.86, 1.04, 0.52), {"shine": true}),
				stroke(score, [Vector2(-0.62, 0.02), Vector2(-0.38, 0.36)], 0.10, {"bare": true}),
				stroke(score, [Vector2(-0.12, 0.02), Vector2(0.12, 0.36)], 0.10, {"bare": true}),
				stroke(score, [Vector2(0.38, 0.02), Vector2(0.62, 0.36)], 0.10, {"bare": true}),
			]
		"teddy":
			var fur := Color(0.66, 0.44, 0.26)
			var pale := Color(0.90, 0.76, 0.56)
			return [
				fill(fur, ellipse(Vector2(-0.46, -0.70), 0.21, 0.21)),
				fill(fur, ellipse(Vector2(0.46, -0.70), 0.21, 0.21)),
				fill(fur, ellipse(Vector2(-0.58, 0.30), 0.19, 0.30, 18.0)),
				fill(fur, ellipse(Vector2(0.58, 0.30), 0.19, 0.30, -18.0)),
				fill(fur, ellipse(Vector2(-0.30, 0.82), 0.22, 0.17)),
				fill(fur, ellipse(Vector2(0.30, 0.82), 0.22, 0.17)),
				fill(fur, ellipse(Vector2(0.0, 0.42), 0.50, 0.50)),
				fill(fur, ellipse(Vector2(0.0, -0.36), 0.50, 0.46), {"shine": true}),
				fill(pale, ellipse(Vector2(0.0, 0.46), 0.28, 0.30), {"bare": true}),
				fill(pale, ellipse(Vector2(0.0, -0.24), 0.24, 0.18), {"bare": true}),
				fill(DARK, ellipse(Vector2(-0.19, -0.46), 0.06, 0.06), {"bare": true}),
				fill(DARK, ellipse(Vector2(0.19, -0.46), 0.06, 0.06), {"bare": true}),
				fill(DARK, ellipse(Vector2(0.0, -0.30), 0.07, 0.05), {"bare": true}),
			]
		"balloon":
			var blue := Color(0.22, 0.52, 0.95)
			return [
				stroke(Color(0.50, 0.50, 0.55), [Vector2(0.0, 0.50), Vector2(0.06, 0.74), Vector2(-0.05, 0.98)], 0.045, {"bare": true}),
				fill(blue, PackedVector2Array([Vector2(0.0, 0.46), Vector2(-0.11, 0.62), Vector2(0.11, 0.62)])),
				fill(blue, ellipse(Vector2(0.0, -0.22), 0.62, 0.72), {"shine": true}),
			]
		"flower":
			var pink := Color(0.98, 0.50, 0.70)
			var pot := Color(0.80, 0.42, 0.26)
			var green := Color(0.30, 0.66, 0.30)
			var parts: Array = [
				stroke(green, [Vector2(0.0, 0.44), Vector2(0.0, -0.30)], 0.10),
				fill(green, ellipse(Vector2(0.24, 0.16), 0.24, 0.10, -30.0)),
				fill(pot, PackedVector2Array([Vector2(-0.40, 0.46), Vector2(0.40, 0.46), Vector2(0.30, 0.98), Vector2(-0.30, 0.98)])),
				fill(pot.lightened(0.12), rrect(Vector2(0.0, 0.46), 0.98, 0.17, 0.08)),
			]
			for k in 6:
				var a := TAU * float(k) / 6.0 - PI * 0.5
				parts.append(fill(pink, ellipse(Vector2(0.0, -0.50) + Vector2(cos(a), sin(a)) * 0.32, 0.22, 0.22)))
			parts.append(fill(Color(0.99, 0.82, 0.22), ellipse(Vector2(0.0, -0.50), 0.20, 0.20), {"shine": true}))
			return parts
		"fish":
			var orange := Color(0.98, 0.58, 0.14)
			return [
				fill(orange.darkened(0.12), PackedVector2Array([Vector2(0.44, 0.0), Vector2(0.96, -0.44), Vector2(0.82, 0.0), Vector2(0.96, 0.44)])),
				fill(orange.darkened(0.12), PackedVector2Array([Vector2(-0.30, -0.40), Vector2(0.10, -0.74), Vector2(0.26, -0.36)])),
				fill(orange, ellipse(Vector2(-0.10, 0.0), 0.76, 0.48), {"shine": true}),
				fill(Color.WHITE, ellipse(Vector2(-0.50, -0.10), 0.14, 0.14), {"bare": true}),
				fill(DARK, ellipse(Vector2(-0.53, -0.09), 0.07, 0.07), {"bare": true}),
				stroke(DARK, arc(Vector2(-0.66, 0.12), 0.14, 20.0, 110.0, 8), 0.04, {"bare": true}),
			]
	return []


# --------------------------------------------------------------- customer --

static func customer_parts(happy: bool) -> Array:
	var hand_l := Vector2(-0.98, -1.80) if happy else Vector2(-0.66, -0.62)
	var hand_r := Vector2(0.98, -1.80) if happy else Vector2(0.88, -1.02)
	var parts: Array = [
		fill(TROUSERS, rrect(Vector2(-0.22, -0.26), 0.28, 0.52, 0.12)),
		fill(TROUSERS, rrect(Vector2(0.22, -0.26), 0.28, 0.52, 0.12)),
		fill(SHOES, ellipse(Vector2(-0.25, -0.07), 0.23, 0.11)),
		fill(SHOES, ellipse(Vector2(0.25, -0.07), 0.23, 0.11)),
		stroke(SHIRT, [Vector2(-0.44, -1.16), hand_l.lerp(Vector2(-0.44, -1.16), 0.25)], 0.22),
		stroke(SHIRT, [Vector2(0.44, -1.16), hand_r.lerp(Vector2(0.44, -1.16), 0.25)], 0.22),
		fill(SKIN, ellipse(hand_l, 0.14, 0.14)),
		fill(SKIN, ellipse(hand_r, 0.14, 0.14)),
		fill(SHIRT, rrect(Vector2(0.0, -0.88), 1.02, 1.02, 0.36), {"shine": true}),
		fill(SKIN, ellipse(Vector2(0.0, -1.86), 0.52, 0.50)),
	]
	# Hair: a cap over the top of the head with a soft fringe.
	var hair := arc(Vector2(0.0, -1.86), 0.58, 188.0, 352.0, 20)
	hair.append(Vector2(0.40, -2.04))
	hair.append(Vector2(0.14, -2.12))
	hair.append(Vector2(-0.12, -2.02))
	hair.append(Vector2(-0.40, -2.06))
	parts.append(fill(HAIR, hair))
	parts.append(fill(Color(0.98, 0.52, 0.52, 0.55), ellipse(Vector2(-0.33, -1.70), 0.09, 0.07), {"bare": true}))
	parts.append(fill(Color(0.98, 0.52, 0.52, 0.55), ellipse(Vector2(0.33, -1.70), 0.09, 0.07), {"bare": true}))
	parts.append(fill(DARK, ellipse(Vector2(-0.19, -1.84), 0.065, 0.075), {"bare": true}))
	parts.append(fill(DARK, ellipse(Vector2(0.19, -1.84), 0.065, 0.075), {"bare": true}))
	if happy:
		var mouth := arc(Vector2(0.0, -1.74), 0.21, 0.0, 180.0, 14)
		parts.append(fill(Color(0.62, 0.16, 0.22), mouth, {"bare": true}))
	else:
		parts.append(stroke(DARK, arc(Vector2(0.0, -1.76), 0.19, 25.0, 155.0, 12), 0.05, {"bare": true}))
	return parts


# ------------------------------------------------------------------- till --

## The till on the counter. Base at (0, 0), about 1.5 wide and 1.25 tall.
static func till_parts() -> Array:
	var body := Color(0.22, 0.60, 0.62)
	return [
		fill(body.darkened(0.15), rrect(Vector2(0.0, -0.20), 1.50, 0.40, 0.08)),
		fill(body, rrect(Vector2(0.0, -0.70), 1.20, 0.70, 0.14), {"shine": true}),
		fill(Color(0.86, 0.96, 0.92), rrect(Vector2(-0.18, -0.82), 0.56, 0.30, 0.06), {"bare": true}),
		fill(Color(0.99, 0.80, 0.22), ellipse(Vector2(0.34, -0.86), 0.09, 0.09), {"bare": true}),
		fill(Color(0.95, 0.36, 0.30), ellipse(Vector2(0.34, -0.60), 0.09, 0.09), {"bare": true}),
		fill(Color(0.99, 0.80, 0.22), ellipse(Vector2(0.0, -0.20), 0.10, 0.10), {"bare": true}),
	]


# ---------------------------------------------------------------- painter --

## Draw parts onto `ci` (call from its _draw). `xf` maps unit space to canvas
## pixels; `outline_px` is the outline width for SHADED and INK.
static func paint(ci: CanvasItem, parts: Array, xf: Transform2D, mode: int, outline_px: float = 5.0) -> void:
	var s := xf.get_scale().x
	if mode != Mode.FLAT:
		var oc := OUTLINE_SHADED if mode == Mode.SHADED else OUTLINE_INK
		for p in parts:
			if p.get("bare", false):
				continue
			if p.has("pts"):
				var ring: PackedVector2Array = xf * (p["pts"] as PackedVector2Array)
				ring.append(ring[0])
				ci.draw_polyline(ring, oc, outline_px * 2.0)
				for v in ring:
					ci.draw_circle(v, outline_px, oc)
			else:
				_stroke(ci, xf * (p["line"] as PackedVector2Array), float(p["w"]) * s + outline_px * 2.0, oc)
	for p in parts:
		var col: Color = p["col"]
		if p.has("pts"):
			var src: PackedVector2Array = p["pts"]
			var pts: PackedVector2Array = xf * src
			if mode == Mode.SHADED:
				ci.draw_polygon(pts, _gradient(src, col))
			else:
				ci.draw_colored_polygon(pts, col)
			if p.get("shine", false) and mode != Mode.FLAT:
				_shine(ci, src, xf, mode)
		else:
			_stroke(ci, xf * (p["line"] as PackedVector2Array), float(p["w"]) * s, col)


static func _stroke(ci: CanvasItem, pts: PackedVector2Array, w: float, col: Color) -> void:
	ci.draw_polyline(pts, col, w)
	for v in pts:
		ci.draw_circle(v, w * 0.5, col)


static func bounds(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for v in pts:
		r = r.expand(v)
	return r


## Per-vertex colours: lighter and warmer at the top, darker and cooler below.
static func _gradient(src: PackedVector2Array, col: Color) -> PackedColorArray:
	var b := bounds(src)
	var light := col.lerp(Color(1.0, 0.97, 0.86, col.a), 0.30)
	var dark := col.lerp(Color(0.30, 0.16, 0.30, col.a), 0.34)
	var out := PackedColorArray()
	for v in src:
		var t := 0.5
		if b.size.y > 0.0001:
			t = (v.y - b.position.y) / b.size.y
		var tx := 0.5
		if b.size.x > 0.0001:
			tx = (v.x - b.position.x) / b.size.x
		var k := clampf(t * 0.8 + tx * 0.2, 0.0, 1.0)
		out.append(light.lerp(dark, k))
	return out


static func _shine(ci: CanvasItem, src: PackedVector2Array, xf: Transform2D, mode: int) -> void:
	var b := bounds(src)
	var c := b.position + Vector2(b.size.x * 0.30, b.size.y * 0.24)
	var blob := ellipse(c, b.size.x * 0.13, b.size.y * 0.075, -32.0, 20)
	var a := 0.42 if mode == Mode.SHADED else 0.85
	ci.draw_colored_polygon(xf * blob, Color(1, 1, 1, a))


# ----------------------------------------------------------------- bubble --

## The order bubble, per docs/specs/M0-4.md: body rect and a tail to tail_tip,
## in canvas pixels.
static func paint_bubble(ci: CanvasItem, body: Rect2, tail_tip: Vector2, mode: int) -> void:
	var c := body.get_center()
	var ring := rrect(c, body.size.x, body.size.y, 48.0, 10)
	var base_x := clampf(tail_tip.x, body.position.x + 110.0, body.end.x - 110.0)
	var tail := PackedVector2Array([
		Vector2(base_x - 46.0, body.end.y - 8.0), Vector2(base_x + 46.0, body.end.y - 8.0), tail_tip])
	var white := Color(1, 1, 1, 0.97)
	if mode == Mode.FLAT:
		var drop := Transform2D(0.0, Vector2(0, 10))
		ci.draw_colored_polygon(drop * ring, Color(0.20, 0.30, 0.45, 0.16))
		ci.draw_colored_polygon(drop * tail, Color(0.20, 0.30, 0.45, 0.16))
		ci.draw_colored_polygon(tail, Color.WHITE)
		ci.draw_colored_polygon(ring, Color.WHITE)
		return
	var oc := OUTLINE_SHADED if mode == Mode.SHADED else OUTLINE_INK
	var w := 6.0 if mode == Mode.SHADED else 8.0
	for shape in [tail, ring]:
		var closed: PackedVector2Array = shape.duplicate()
		closed.append(closed[0])
		ci.draw_polyline(closed, oc, w * 2.0)
		for v in closed:
			ci.draw_circle(v, w, oc)
	ci.draw_colored_polygon(tail, white)
	ci.draw_colored_polygon(ring, white)
