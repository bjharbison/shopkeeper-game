class_name SpriteArt
extends RefCounted

## Every item picture as a list of simple parts (docs/specs/M2-4a.md,
## docs/STYLE_GUIDE.md). tools/gen_sprites.sh paints them to the PNGs the game
## loads by slug; a painted file dropped in under the same slug replaces one.
## Dev-only: play never reads this file.
##
## Parts are in unit space (-1..1, y down) and use the part helpers and the
## painter of the art bake-off. The painter draws every outline first and every
## fill after, so touching parts melt into one silhouette; a part that must
## stand out from the one below it brings its own edge (see _over).

const Art := preload("res://scripts/dev/bakeoff/bakeoff_art.gd")

const IDS := [
	"apple", "bread", "teddy", "balloon", "flower", "fish", "cake", "hat",
	"banana", "orange", "pear", "strawberry", "lemon", "plum", "watermelon", "pineapple", "peach",
	"cookie", "cracker", "cupcake", "donut", "pie", "pretzel", "croissant", "bun",
	"ball", "car", "duck", "train", "kite", "drum", "block",
	"bird", "turtle", "hamster", "snail", "bone", "bowl", "yarn", "carrot", "bell",
]

const BARE := {"bare": true}
const SHINE := {"shine": true}
const DARK := Art.DARK
const STEM := Color(0.45, 0.28, 0.16)
const LEAF := Color(0.36, 0.72, 0.30)
const CREAM := Color(0.98, 0.91, 0.76)
const ICING := Color(0.96, 0.56, 0.69)
const GOLD := Color(0.88, 0.62, 0.29)
const TAN := Color(0.87, 0.68, 0.45)
const WOOD := Color(0.91, 0.74, 0.50)
const TYRE := Color(0.25, 0.21, 0.24)
const GLASS := Color(0.72, 0.89, 0.97)


static func item_ids() -> PackedStringArray:
	return PackedStringArray(IDS)


## Parts for one item; [] when there is no such drawing.
static func item_parts(id: String) -> Array:
	match id:
		"apple": return _recolour(Art.item_parts(id), {Color(0.90, 0.20, 0.19): _pal("red")})
		"bread": return Art.item_parts(id)
		"teddy": return _recolour(Art.item_parts(id), {Color(0.66, 0.44, 0.26): _pal("brown")})
		"balloon": return _recolour(Art.item_parts(id), {Color(0.22, 0.52, 0.95): _pal("blue")})
		"flower": return _recolour(Art.item_parts(id), {Color(0.98, 0.50, 0.70): _pal("pink")})
		"fish":
			var was := Color(0.98, 0.58, 0.14)
			return _recolour(Art.item_parts(id), {was: _pal("orange"), was.darkened(0.12): _pal("orange").darkened(0.12)})
		"cake": return _cake()
		"hat": return _hat()
		"banana": return _banana()
		"orange": return _orange()
		"pear": return _pear()
		"strawberry": return _strawberry()
		"lemon": return _lemon()
		"plum": return _plum()
		"watermelon": return _watermelon()
		"pineapple": return _pineapple()
		"peach": return _peach()
		"cookie": return _cookie()
		"cracker": return _cracker()
		"cupcake": return _cupcake()
		"donut": return _donut()
		"pie": return _pie()
		"pretzel": return _pretzel()
		"croissant": return _croissant()
		"bun": return _bun()
		"ball": return _ball()
		"car": return _car()
		"duck": return _duck()
		"train": return _train()
		"kite": return _kite()
		"drum": return _drum()
		"block": return _block()
		"bird": return _bird()
		"turtle": return _turtle()
		"hamster": return _hamster()
		"snail": return _snail()
		"bone": return _bone()
		"bowl": return _bowl()
		"yarn": return _yarn()
		"carrot": return _carrot()
		"bell": return _bell()
	return []


## The colour that covers most of a drawing: parts grouped by exact colour, areas
## added up. A fill counts with its bounding box, a stroke with what it paints
## (length x width): a thin stripe's box would outweigh the thing it crosses.
static func main_color(id: String) -> Color:
	return main_color_of(item_parts(id))


## The same for any list of parts (the coin, the shopkeeper); Color.TRANSPARENT for [].
static func main_color_of(parts: Array) -> Color:
	var area := colour_areas(parts)
	var best := Color.TRANSPARENT
	for c in area:
		if best == Color.TRANSPARENT or area[c] > area[best]:
			best = c
	return best


# ------------------------------------- colours and shapes (docs/specs/M3-3.md) ---

## The things that come in colours, in the data's order (a test keeps it equal to
## the items with `colors`).
const VARIANT_IDS := ["balloon", "flower", "cupcake", "donut", "ball", "car", "bowl", "yarn"]
## The ball's band and the bowl's paw on a white thing.
const VARIANT_GREY := Color("C9C6C0")
const SHAPE_IDS := ["circle", "square", "triangle", "star", "heart", "rectangle"]
## One wood for all six pieces, so colour never gives the answer; dark enough to
## stand out from every shop's wall and boards.
const SHAPE_WOOD := Color("9A6A3E")
## Where a piece's lowest point is, so it stands on the shelf like the things.
const SHAPE_FOOT := 0.9


## The thing drawn in that palette colour; [] when it has no variants.
static func variant_parts(item_id: String, color: String) -> Array:
	if not VARIANT_IDS.has(item_id) or not Palette.COLORS.has(color):
		return []
	var c := Palette.color(color)
	var white := Palette.color("white")
	var flip := color == "black"
	var light := VARIANT_GREY if color == "white" else white
	match item_id:
		"balloon": return _recolour(Art.item_parts("balloon"), {Color(0.22, 0.52, 0.95): c})
		"flower": return _recolour(Art.item_parts("flower"), {Color(0.98, 0.50, 0.70): c})
		"cupcake": return _cupcake(c, CREAM, TAN, flip)
		"donut": return _donut(c, true)
		"ball": return _ball(c, light)
		"car": return _car(c)
		"bowl": return _bowl(c, light, flip)
		"yarn": return _yarn(c, flip)
	return []


## A flat wooden shape piece standing at SHAPE_FOOT; [] for an unknown shape.
static func shape_parts(shape: String) -> Array:
	var pts := PackedVector2Array()
	match shape:
		"circle":
			pts = Art.ellipse(Vector2.ZERO, 0.8, 0.8)
		"square":
			pts = Art.rrect(Vector2.ZERO, 1.5, 1.5, 0.08)
		"rectangle":
			pts = Art.rrect(Vector2.ZERO, 1.7, 0.95, 0.08)
		"triangle":
			pts = _round_corners(PackedVector2Array([Vector2(0, -0.8), Vector2(0.8, 0.8), Vector2(-0.8, 0.8)]), 0.10)
		"star":
			var star := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + TAU * i / 10.0
				star.append(Vector2.from_angle(a) * (0.86 if i % 2 == 0 else 0.42))
			pts = _round_corners(star, 0.07)
		"heart":
			var heart := PackedVector2Array()
			for i in 64:
				var t := TAU * i / 64.0
				heart.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))))
			var box := Art.bounds(heart)
			var k := 1.6 / maxf(box.size.x, box.size.y)
			var mid := box.get_center()
			for i in heart.size():
				heart[i] = (heart[i] - mid) * k
			pts = heart
		_:
			return []
	var low := -INF
	for p in pts:
		low = maxf(low, p.y)
	for i in pts.size():
		pts[i] += Vector2(0, SHAPE_FOOT - low)
	return [Art.fill(SHAPE_WOOD, pts)]


## Each corner of the polygon cut by a small curve of radius r (docs/STYLE_GUIDE.md §3).
static func _round_corners(poly: PackedVector2Array, r: float, steps := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var prev := poly[(i + n - 1) % n]
		var p := poly[i]
		var next := poly[(i + 1) % n]
		var a := p + (prev - p).normalized() * minf(r, prev.distance_to(p) * 0.45)
		var b := p + (next - p).normalized() * minf(r, next.distance_to(p) * 0.45)
		for k in steps + 1:
			var t := float(k) / steps
			# A quadratic curve from a to b with p as its control point.
			out.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	return out


# ------------------------------------------ props (docs/specs/M3-4.md) ---

## Pictures that are neither a thing nor a person: an activity's places, its
## crate, its invitation card (M3-5, M3-6 and M3-12 add theirs).
const PROPS := ["bin_shelf", "crate", "card_restock"]
## Saved size; every other prop is Style.ITEM_PX (256).
const PROP_PX := {"bin_shelf": 512, "crate": 512}
const PROP_WOOD_DARK := Color(0.62, 0.42, 0.25)
const PROP_BACK := Color(0.50, 0.33, 0.21)


## PROPS, then swatch_<color> for every Content.COLORS.
static func prop_slugs() -> PackedStringArray:
	var out := PackedStringArray(PROPS)
	for c in Content.COLORS:
		out.append("swatch_" + c)
	return out


## [] for an unknown slug.
static func prop_parts(slug: String) -> Array:
	match slug:
		"bin_shelf": return _bin_shelf()
		"crate": return _crate()
		"card_restock": return _card_restock()
	if slug.begins_with("swatch_") and Palette.COLORS.has(slug.trim_prefix("swatch_")):
		return _swatch(slug.trim_prefix("swatch_"))
	return []


## An open wooden shelf box seen from the front, filling its drawing box: a pale
## frame, a darker back panel and one board across the lower third. Empty: the
## things put away are drawn on the board by the scene.
static func _bin_shelf() -> Array:
	var parts := [Art.fill(WOOD, Art.rrect(Vector2.ZERO, 2.0, 2.0, 0.10))]
	var back := Art.rrect(Vector2.ZERO, 1.74, 1.74, 0.05)
	parts.append(Art.fill(PROP_BACK, back, BARE))
	var ring := back.duplicate()
	ring.append(back[0])
	parts.append(Art.stroke(PROP_WOOD_DARK.darkened(0.25), ring, 0.035, BARE))
	# The board, and the shade it throws on the back panel under it.
	parts.append(Art.fill(Color(0.30, 0.18, 0.12, 0.45), _v([-0.87, 0.44, 0.87, 0.44, 0.87, 0.54, -0.87, 0.54]), BARE))
	parts.append(Art.fill(WOOD, _v([-0.87, 0.30, 0.87, 0.30, 0.87, 0.44, -0.87, 0.44]), BARE))
	parts.append(Art.stroke(Color(1.0, 0.92, 0.74, 0.85), _v([-0.86, 0.31, 0.86, 0.31]), 0.025, BARE))
	parts.append(Art.stroke(PROP_WOOD_DARK.darkened(0.25), _v([-0.86, 0.44, 0.86, 0.44]), 0.03, BARE))
	return parts


## A closed wooden delivery crate: three slats, two darker bands, a small
## arrow-up mark and no lettering.
static func _crate() -> Array:
	var parts := [Art.fill(WOOD, Art.rrect(Vector2(0.0, 0.10), 1.90, 1.56, 0.08))]
	for y in [-0.16, 0.36]:
		parts.append(Art.stroke(PROP_WOOD_DARK.darkened(0.2), _v([-0.93, y, 0.93, y]), 0.04, BARE))
	for x in [-0.62, 0.62]:
		parts.append(Art.fill(PROP_WOOD_DARK, _v([x - 0.13, -0.67, x + 0.13, -0.67, x + 0.13, 0.87, x - 0.13, 0.87]), BARE))
		for y in [-0.50, 0.10, 0.70]:
			parts.append(_dot(PROP_BACK, x, y, 0.045))
	# This way up.
	parts.append(Art.stroke(PROP_BACK, _v([0.0, 0.26, 0.0, 0.04]), 0.07, BARE))
	parts.append(Art.fill(PROP_BACK, _v([-0.15, 0.06, 0.0, -0.10, 0.15, 0.06]), BARE))
	return parts


## The invitation: a small crate at the bottom left, a curved arrow rising from
## it to a shelf at the top right with two round things on it.
static func _card_restock() -> Array:
	var parts := [Art.fill(WOOD, Art.rrect(Vector2(-0.48, 0.52), 0.86, 0.70, 0.06))]
	parts.append(Art.stroke(PROP_WOOD_DARK.darkened(0.2), _v([-0.89, 0.40, -0.07, 0.40]), 0.04, BARE))
	parts.append(Art.stroke(PROP_WOOD_DARK.darkened(0.2), _v([-0.89, 0.64, -0.07, 0.64]), 0.04, BARE))
	# The shelf and what is on it.
	parts.append(Art.fill(_pal("red"), Art.ellipse(Vector2(0.26, -0.50), 0.21, 0.21)))
	parts.append(Art.fill(_pal("yellow"), Art.ellipse(Vector2(0.70, -0.50), 0.21, 0.21)))
	parts.append(Art.fill(PROP_WOOD_DARK, Art.rrect(Vector2(0.48, -0.20), 0.98, 0.16, 0.04)))
	# The arrow, from the crate up to the shelf.
	var blue := _pal("blue")
	var path := _curve([-0.50, 0.02, -0.46, -0.34, -0.26, -0.56, -0.02, -0.60])
	parts.append(Art.stroke(Style.OUTLINE, path, 0.20, BARE))
	parts.append(Art.stroke(blue, path, 0.11, BARE))
	parts.append_array(_over(blue, _v([-0.10, -0.82, 0.18, -0.60, -0.10, -0.38])))
	return parts


## A round splat of paint with three small drops, filled from the palette. The
## white one has a light grey shadow smaller than the splat, so it shows on a
## white tag and white is still its main colour.
static func _swatch(color: String) -> Array:
	var c := Palette.color(color)
	var splat := PackedVector2Array()
	for i in 72:
		var a := TAU * float(i) / 72.0
		splat.append(Vector2.from_angle(a) * (0.66 + 0.07 * cos(a * 7.0) + 0.03 * sin(a * 3.0)) + Vector2(-0.04, -0.04))
	var parts := [Art.fill(c, splat)]
	for d in [[0.74, 0.58, 0.13], [0.46, 0.84, 0.09], [-0.78, 0.62, 0.10]]:
		parts.append(Art.fill(c, Art.ellipse(Vector2(d[0], d[1]), d[2], d[2], 0.0, 24)))
	if color == "white":
		parts.append(Art.fill(VARIANT_GREY, Art.ellipse(Vector2(0.10, 0.22), 0.44, 0.30, -20.0, 32), BARE))
	else:
		parts.append(_glint(-0.30, -0.36, 0.17, 0.10))
	return parts
# ---------------------------------------------------------------- helpers ---

static func _pal(name: String) -> Color:
	return Palette.color(name)


## A darker shade of c; on a black thing (flip) a lighter one, or it would vanish.
static func _shade(c: Color, by: float, flip: bool) -> Color:
	return c.lightened(by) if flip else c.darkened(by)


static func _recolour(parts: Array, to: Dictionary) -> Array:
	for p in parts:
		for was in to:
			if (p["col"] as Color).is_equal_approx(was):
				p["col"] = to[was]
				break
	return parts


static func _v(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(Vector2(a[i], a[i + 1]))
	return out


## A smooth line through the points [x, y, x, y, ...].
static func _curve(a: Array, n: int = 8) -> PackedVector2Array:
	var p := _v(a)
	var out := PackedVector2Array()
	for i in p.size() - 1:
		var before := p[maxi(0, i - 1)]
		var after := p[mini(p.size() - 1, i + 2)]
		for k in n:
			out.append(p[i].cubic_interpolate(p[i + 1], before, after, float(k) / n))
	out.append(p[-1])
	return out


## A smooth closed shape through the points.
static func _blob(a: Array, n: int = 8) -> PackedVector2Array:
	var p := _v(a)
	var m := p.size()
	var out := PackedVector2Array()
	for i in m:
		for k in n:
			out.append(p[i].cubic_interpolate(p[(i + 1) % m], p[(i + m - 1) % m], p[(i + 2) % m], float(k) / n))
	return out


## A smooth closed shape that is the same left and right: the points run down
## the right side, from the top middle to the bottom middle.
static func _sym(a: Array) -> PackedVector2Array:
	var full := a.duplicate()
	for i in range(a.size() - 4, 1, -2):
		full.append(-a[i])
		full.append(a[i + 1])
	return _blob(full)


## Shapes melted into one outline, so the shading runs over the whole.
static func _union(shapes: Array) -> PackedVector2Array:
	var out: PackedVector2Array = shapes[0]
	for i in range(1, shapes.size()):
		var biggest := PackedVector2Array()
		for poly in Geometry2D.merge_polygons(out, shapes[i]):
			if not Geometry2D.is_polygon_clockwise(poly) and (biggest.is_empty() or Art.bounds(poly).get_area() > Art.bounds(biggest).get_area()):
				biggest = poly
		out = biggest
	return out


## The parts of `shape` inside `inside`, as bare fills.
static func _clip(col: Color, shape: PackedVector2Array, inside: PackedVector2Array) -> Array:
	var out := []
	for poly in Geometry2D.intersect_polygons(shape, inside):
		out.append(Art.fill(col, poly, BARE))
	return out


## The stretch of a line inside a shape, as bare strokes.
static func _clip_line(col: Color, line: PackedVector2Array, w: float, inside: PackedVector2Array) -> Array:
	var out := []
	for l in Geometry2D.intersect_polyline_with_polygon(line, inside):
		out.append(Art.stroke(col, l, w, BARE))
	return out


## A filled part that lies on top of others and keeps its own edge.
static func _over(col: Color, pts: PackedVector2Array, opts: Dictionary = {}) -> Array:
	var ring := pts.duplicate()
	ring.append(pts[0])
	return [Art.stroke(Style.OUTLINE, ring, 0.075, BARE), Art.fill(col, pts, opts)]


static func _dot(col: Color, x: float, y: float, r: float) -> Dictionary:
	return Art.fill(col, Art.ellipse(Vector2(x, y), r, r, 0.0, 24), BARE)


## A leaf: pointed at both ends, from a to b.
static func _leaf(a: Vector2, b: Vector2, fat: float, col: Color = LEAF) -> Dictionary:
	var out := PackedVector2Array()
	var side := (b - a).orthogonal()
	for i in 13:
		var t := i / 12.0
		out.append(a.lerp(b, t) + side * fat * sin(PI * t))
	for i in range(11, 0, -1):
		var t := i / 12.0
		out.append(a.lerp(b, t) - side * fat * sin(PI * t))
	return Art.fill(col, out)


## The white glint, placed by hand where a shape's own box corner is empty (the
## painter's "shine" would land outside a curved or pointed thing).
static func _glint(x: float, y: float, rx: float = 0.16, ry: float = 0.09, deg: float = -32.0) -> Dictionary:
	return Art.fill(Color(1, 1, 1, Style.SHINE_ALPHA), Art.ellipse(Vector2(x, y), rx, ry, deg, 24), BARE)


static func _smile(x: float, y: float, r: float) -> Dictionary:
	return Art.stroke(DARK, Art.arc(Vector2(x, y), r, 25.0, 155.0, 10), 0.045, BARE)


# ------------------------------------------------------------ corner shop ---

static func _cake() -> Array:
	var body := Art.rrect(Vector2(0.0, 0.32), 1.72, 1.12, 0.14)
	var icing := PackedVector2Array()
	icing.append_array(_v([0.86, 0.02, 0.86, -0.20]))
	icing.append_array(Art.arc(Vector2(0.72, -0.24), 0.14, 0.0, -90.0, 6))
	icing.append_array(Art.arc(Vector2(-0.72, -0.24), 0.14, -90.0, -180.0, 6))
	icing.append(Vector2(-0.86, 0.02))
	var deep := [0.20, 0.34, 0.16, 0.38, 0.22]
	for i in 5:
		for k in range(1, 12):
			var t := k / 12.0
			icing.append(Vector2(-0.86 + 1.72 * (i + t) / 5.0, 0.02 + deep[i] * pow(sin(PI * t), 0.6)))
	return [
		Art.fill(Color(0.80, 0.86, 0.92), Art.rrect(Vector2(0.0, 0.88), 2.0, 0.16, 0.08)),
		Art.stroke(_pal("blue").lightened(0.25), _v([0.0, -0.36, 0.0, -0.66]), 0.15),
		Art.fill(_pal("yellow"), _blob([0.0, -1.0, 0.10, -0.80, 0.0, -0.70, -0.10, -0.80])),
		Art.fill(CREAM, body),
		Art.stroke(ICING, _v([-0.74, 0.56, 0.74, 0.56]), 0.09, BARE),
		Art.fill(ICING, icing, SHINE),
	]


static func _hat() -> Array:
	var cone := PackedVector2Array([Vector2(0.10, -0.74), Vector2(0.68, 0.78)])
	cone.append_array(_curve([0.68, 0.78, 0.40, 0.90, 0.0, 0.95, -0.40, 0.90, -0.68, 0.78]).slice(1))
	cone.append(Vector2(-0.10, -0.74))
	var parts := [Art.fill(_pal("blue"), cone)]
	for i in 4:
		var y := -0.52 + i * 0.52
		parts.append_array(_clip(_pal("yellow"), _v([-1.0, y + 0.30, 1.0, y - 0.30, 1.0, y - 0.06, -1.0, y + 0.54]), cone))
	parts.append_array(_over(_pal("red"), Art.ellipse(Vector2(0.0, -0.76), 0.24, 0.24), SHINE))
	return parts


# ------------------------------------------------------------ fruit stand ---

static func _banana() -> Array:
	var body := _blob([
		-0.95, -0.46, -0.74, -0.52, -0.62, -0.22, -0.28, 0.06, 0.20, 0.10, 0.60, -0.14, 0.76, -0.56,
		0.94, -0.58, 1.0, -0.22, 0.78, 0.30, 0.30, 0.62, -0.24, 0.62, -0.70, 0.28, -0.94, -0.16])
	return [
		Art.stroke(STEM, _v([0.85, -0.56, 0.87, -0.74]), 0.15),
		Art.fill(_pal("yellow"), body),
		_glint(-0.62, 0.04, 0.17, 0.07, 48.0),
		Art.fill(STEM, _blob([-0.96, -0.48, -0.74, -0.54, -0.72, -0.40, -0.94, -0.32]), BARE),
		Art.stroke(_pal("yellow").darkened(0.20), _curve([-0.76, -0.14, -0.34, 0.30, 0.22, 0.38, 0.66, 0.08, 0.84, -0.34]), 0.05, BARE),
	]


static func _orange() -> Array:
	var c := _pal("orange")
	return [
		Art.stroke(STEM, _v([0.0, -0.66, 0.02, -0.84]), 0.13),
		_leaf(Vector2(0.04, -0.72), Vector2(0.62, -0.90), 0.22),
		Art.fill(c, Art.ellipse(Vector2(0.0, 0.12), 0.84, 0.82), SHINE),
		_dot(c.darkened(0.16), 0.34, 0.38, 0.045),
		_dot(c.darkened(0.16), 0.50, 0.14, 0.045),
		_dot(c.darkened(0.16), 0.10, 0.60, 0.045),
	]


static func _pear() -> Array:
	return [
		Art.stroke(STEM, _curve([0.0, -0.66, 0.02, -0.84, 0.10, -0.98]), 0.10),
		_leaf(Vector2(0.06, -0.76), Vector2(0.60, -0.86), 0.24, LEAF.darkened(0.18)),
		Art.fill(_pal("green"), _sym([
			0.0, -0.74, 0.26, -0.64, 0.36, -0.36, 0.44, -0.04, 0.68, 0.30, 0.70, 0.66, 0.42, 0.94, 0.0, 0.98])),
		_glint(-0.34, 0.28, 0.12, 0.20, 24.0),
	]


static func _strawberry() -> Array:
	var parts := [
		Art.stroke(LEAF, _v([0.0, -0.56, 0.04, -0.88]), 0.11),
		Art.fill(_pal("red"), _sym([0.0, -0.52, 0.40, -0.62, 0.76, -0.40, 0.76, -0.02, 0.46, 0.52, 0.18, 0.88, 0.0, 0.96])),
		_glint(-0.56, -0.12, 0.08, 0.14, 20.0),
	]
	for x in [-0.66, 0.66, -0.36, 0.36, 0.0]:
		parts.append(_leaf(Vector2(0.0, -0.62), Vector2(x, -0.40 if absf(x) > 0.5 else -0.20 if absf(x) > 0.1 else -0.12), 0.20))
	for s in [[-0.42, 0.10], [0.0, 0.10], [0.42, 0.10], [-0.22, 0.42], [0.22, 0.42], [0.0, 0.70]]:
		parts.append(Art.fill(CREAM, Art.ellipse(Vector2(s[0], s[1]), 0.045, 0.075, 0.0, 16), BARE))
	return parts


static func _lemon() -> Array:
	var c := _pal("yellow")
	return [
		Art.fill(c, _blob([
			-1.0, 0.10, -0.90, -0.06, -0.72, -0.16, -0.42, -0.50, 0.02, -0.62, 0.44, -0.50, 0.72, -0.16, 0.90, -0.10,
			1.0, 0.04, 0.90, 0.16, 0.72, 0.24, 0.42, 0.56, 0.0, 0.66, -0.44, 0.56, -0.72, 0.26, -0.90, 0.20]), SHINE),
		_dot(c.darkened(0.16), 0.30, 0.30, 0.04),
		_dot(c.darkened(0.16), 0.46, 0.06, 0.04),
		_dot(c.darkened(0.16), 0.06, 0.42, 0.04),
	]


static func _plum() -> Array:
	var c := _pal("purple")
	return [
		Art.stroke(STEM, _curve([0.0, -0.66, 0.04, -0.84, 0.14, -0.96]), 0.10),
		Art.fill(c, _sym([0.0, -0.66, 0.34, -0.76, 0.66, -0.46, 0.76, 0.06, 0.62, 0.60, 0.30, 0.90, 0.0, 0.96]), SHINE),
		Art.stroke(c.darkened(0.28), _curve([0.0, -0.64, 0.20, -0.30, 0.24, 0.10, 0.14, 0.50]), 0.06, BARE),
	]


static func _watermelon() -> Array:
	var c := _pal("green")
	var body := Art.ellipse(Vector2(0.0, 0.06), 0.98, 0.74)
	var parts := [Art.stroke(STEM, _curve([0.0, -0.66, 0.02, -0.82, 0.16, -0.88]), 0.09), Art.fill(c, body, SHINE)]
	for k in [-0.72, -0.26, 0.26, 0.72]:
		var line := PackedVector2Array()
		for i in 17:
			var t := i / 16.0
			var wob := (0.05 if i % 4 == 1 else -0.05 if i % 4 == 3 else 0.0)
			line.append(Vector2(k * sin(PI * t) + wob * sin(PI * t), 0.06 - 0.70 * cos(PI * t)))
		parts.append_array(_clip_line(c.darkened(0.42), line, 0.12, body))
	return parts


static func _pineapple() -> Array:
	var body := Art.ellipse(Vector2(0.0, 0.34), 0.56, 0.64)
	var gold := Color(0.95, 0.70, 0.22)
	var parts := []
	for l in [[-0.62, -0.62], [0.62, -0.62], [-0.38, -0.88], [0.38, -0.88], [0.0, -1.0]]:
		parts.append(_leaf(Vector2(l[0] * 0.2, -0.14), Vector2(l[0], l[1]), 0.17, LEAF.darkened(0.08)))
	parts.append(Art.fill(gold, body))
	for i in range(-3, 4):
		for s in [-1.0, 1.0]:
			parts.append_array(_clip_line(gold.darkened(0.30), _v([i * 0.27 - s * 0.8, 0.34 - 0.8, i * 0.27 + s * 0.8, 0.34 + 0.8]), 0.05, body))
	return parts


static func _peach() -> Array:
	var c := Color(0.99, 0.68, 0.46)
	var body := _sym([0.0, -0.52, 0.36, -0.66, 0.76, -0.42, 0.88, 0.08, 0.64, 0.58, 0.26, 0.84, 0.0, 0.96])
	var parts := [
		Art.stroke(STEM, _v([0.0, -0.50, 0.0, -0.74]), 0.12),
		_leaf(Vector2(0.02, -0.62), Vector2(0.78, -0.84), 0.22),
		Art.fill(c, body, SHINE)]
	parts.append_array(_clip(Color(0.95, 0.40, 0.42, 0.45), Art.ellipse(Vector2(0.52, 0.24), 0.42, 0.50), body))
	parts.append(Art.stroke(Color(0.82, 0.40, 0.30), _curve([0.0, -0.50, -0.20, -0.16, -0.20, 0.24, -0.06, 0.56]), 0.06, BARE))
	return parts


# ----------------------------------------------------------------- bakery ---

static func _cookie() -> Array:
	var parts := [Art.fill(_pal("brown"), Art.ellipse(Vector2.ZERO, 0.92, 0.92))]
	parts.append(Art.fill(_pal("brown").lightened(0.16), Art.ellipse(Vector2(-0.03, -0.04), 0.76, 0.76), BARE))
	for c in [[-0.38, -0.36, 20.0], [0.30, -0.46, -30.0], [0.46, 0.18, 10.0], [-0.06, 0.08, 40.0], [-0.34, 0.48, -15.0]]:
		parts.append(Art.fill(Color(0.29, 0.17, 0.13), _spin(Art.rrect(Vector2.ZERO, 0.30, 0.25, 0.10, 4), Vector2(c[0], c[1]), c[2]), BARE))
	return parts


static func _spin(pts: PackedVector2Array, at: Vector2, deg: float) -> PackedVector2Array:
	return Transform2D(deg_to_rad(deg), at) * pts


static func _cracker() -> Array:
	var gold := Color(0.95, 0.79, 0.48)
	var parts := [Art.fill(gold, Art.rrect(Vector2.ZERO, 1.74, 1.74, 0.16))]
	for x in 3:
		for y in 3:
			parts.append(_dot(gold.darkened(0.42), (x - 1) * 0.50, (y - 1) * 0.50, 0.065))
	return parts


static func _cupcake(icing: Color = ICING, cup_col: Color = Color(0.62, 0.83, 0.94), stripe: Color = Color(0.38, 0.62, 0.82), flip := false) -> Array:
	var cup := _v([-0.66, 0.16, 0.66, 0.16, 0.46, 0.94, -0.46, 0.94])
	var parts := [
		Art.stroke(STEM, _curve([0.02, -0.80, 0.08, -0.94, 0.20, -1.0], 5), 0.06),
		Art.fill(_pal("red"), Art.ellipse(Vector2(0.0, -0.72), 0.19, 0.19), SHINE),
		Art.fill(cup_col, cup)]
	for i in 4:
		var x := -0.42 + i * 0.28
		parts.append(Art.stroke(stripe, _v([x, 0.30, x * 0.74, 0.88]), 0.07, BARE))
	var swirl := _union([
		Art.ellipse(Vector2(0.0, 0.08), 0.84, 0.25), Art.ellipse(Vector2(0.0, -0.20), 0.64, 0.25), Art.ellipse(Vector2(0.0, -0.46), 0.40, 0.22)])
	parts.append_array(_over(icing, swirl))
	for l in [[0.60, -0.04, 0.10], [0.38, -0.32, 0.08]]:
		parts.append(Art.stroke(_shade(icing, 0.22, flip), _curve([-l[0], l[1], 0.0, l[1] + l[2], l[0], l[1] - 0.02]), 0.05, BARE))
	parts.append(_glint(-0.24, -0.42, 0.12, 0.07))
	parts.append_array(_over(_pal("red"), Art.ellipse(Vector2(0.0, -0.72), 0.19, 0.19), SHINE))
	return parts


## A ring as one shape: out along a hair-thin slit and back round the hole.
static func _ring(outer: PackedVector2Array, hole: PackedVector2Array) -> PackedVector2Array:
	var out := outer.duplicate()
	out.append(outer[0] + Vector2(0.0, -0.001))
	for i in hole.size():
		out.append(hole[(hole.size() - i) % hole.size()] + (Vector2(0.0, -0.001) if i == 0 else Vector2.ZERO))
	out.append(hole[0])
	return out


## glazed (the colour variants, docs/specs/M3-3.md): the icing is the outlined
## ring itself and the dough shows only round the hole.
static func _donut(icing: Color = ICING, glazed := false) -> Array:
	var parts: Array
	if glazed:
		parts = [
			Art.fill(icing, _ring(Art.ellipse(Vector2.ZERO, 0.94, 0.94, 0.0, 72), Art.ellipse(Vector2.ZERO, 0.27, 0.27, 0.0, 72)), SHINE),
			Art.fill(TAN, _ring(Art.ellipse(Vector2.ZERO, 0.40, 0.40, 0.0, 72), Art.ellipse(Vector2.ZERO, 0.27, 0.27, 0.0, 72)), BARE)]
	else:
		var wavy := PackedVector2Array()
		for i in 72:
			var a := TAU * i / 72.0
			wavy.append(Vector2.from_angle(a) * (0.75 + 0.045 * sin(a * 7.0)))
		parts = [
			Art.fill(TAN, _ring(Art.ellipse(Vector2.ZERO, 0.94, 0.94, 0.0, 72), Art.ellipse(Vector2.ZERO, 0.27, 0.27, 0.0, 72))),
			Art.fill(icing, _ring(wavy, Art.ellipse(Vector2.ZERO, 0.36, 0.36, 0.0, 72)), {"bare": true, "shine": true})]
	var cols := [_pal("yellow"), _pal("blue"), _pal("white"), _pal("yellow"), _pal("blue"), _pal("white"), _pal("yellow"), _pal("blue"), _pal("white")]
	for i in cols.size():
		var at := Vector2.from_angle(TAU * i / 9.0 + 0.35) * (0.52 if i % 2 == 0 else 0.62)
		var d := Vector2.from_angle(i * 2.1) * 0.06
		parts.append(Art.stroke(cols[i], [at - d, at + d], 0.06, BARE))
	return parts


static func _pie() -> Array:
	var dish := Color(0.62, 0.68, 0.76)
	var dome := _blob([-0.84, 0.20, -0.78, -0.10, -0.46, -0.44, 0.0, -0.56, 0.46, -0.44, 0.78, -0.10, 0.84, 0.20, 0.40, 0.26, -0.40, 0.26])
	var parts := [
		Art.fill(GOLD, dome, SHINE),
		Art.fill(dish, _v([-0.86, 0.24, 0.86, 0.24, 0.62, 0.70, -0.62, 0.70]))]
	for x in [-0.30, 0.0, 0.30]:
		parts.append(Art.stroke(Color(0.55, 0.28, 0.16), _v([x, -0.30, x * 1.25, -0.08]), 0.08, BARE))
	var crust := []
	for i in 9:
		crust.append(Art.ellipse(Vector2(-0.84 + i * 0.21, 0.20), 0.15, 0.14, 0.0, 20))
	parts.append_array(_over(GOLD.lightened(0.12), _union(crust)))
	return parts


static func _pretzel() -> Array:
	var c := _pal("brown")
	var rope := _curve([
		0.46, 0.66, 0.20, 0.22, -0.10, -0.14, -0.42, -0.58, -0.76, -0.56, -0.88, -0.12, -0.66, 0.42, 0.0, 0.70,
		0.66, 0.42, 0.88, -0.12, 0.76, -0.56, 0.42, -0.58, 0.10, -0.14, -0.20, 0.22, -0.46, 0.66], 10)
	var parts := [Art.stroke(c, rope, 0.24)]
	# The second arm crosses over the first, and both ends lie on the loop.
	var last := rope.size() - 1
	for piece in [rope.slice(0, 13), rope.slice(last - 38, last + 1)]:
		parts.append(Art.stroke(Style.OUTLINE, piece, 0.32, BARE))
		parts.append(Art.stroke(c, piece, 0.24, BARE))
	parts.append(Art.stroke(c, rope.slice(last - 60, last - 30), 0.24, BARE))
	for run in [rope.slice(42, 58), rope.slice(82, 98)]:
		var lit := PackedVector2Array()
		for v in run:
			lit.append(v + Vector2(-0.03, -0.05))
		parts.append(Art.stroke(c.lightened(0.22), lit, 0.06, BARE))
	for s in [[-0.80, -0.40], [-0.84, 0.06], [-0.44, 0.56], [0.0, 0.72], [0.44, 0.56], [0.84, 0.06], [0.80, -0.40], [0.0, 0.0]]:
		parts.append(_dot(_pal("white"), s[0], s[1], 0.05))
	return parts


static func _croissant() -> Array:
	var c := Color(0.91, 0.61, 0.25)
	var lumps := []
	for l in [[0.0, -0.24, 0.40, 0.44, 0.0], [-0.42, -0.12, 0.34, 0.40, -28.0], [0.42, -0.12, 0.34, 0.40, 28.0],
			[-0.72, 0.18, 0.24, 0.33, -30.0], [0.72, 0.18, 0.24, 0.33, 30.0], [-0.84, 0.46, 0.13, 0.22, 0.0], [0.84, 0.46, 0.13, 0.22, 0.0]]:
		lumps.append(Art.ellipse(Vector2(l[0], l[1]), l[2], l[3], l[4], 40))
	var body := _union(lumps)
	var parts := [Art.fill(c, body, SHINE)]
	for s in [-1.0, 1.0]:
		for l in [[0.20, -0.62, 0.30, -0.24, 0.20, 0.20], [0.60, -0.40, 0.62, -0.02, 0.44, 0.28]]:
			parts.append_array(_clip_line(c.darkened(0.38), _curve([l[0] * s, l[1], l[2] * s, l[3], l[4] * s, l[5]]), 0.06, body))
	return parts


static func _bun() -> Array:
	var c := Color(0.90, 0.62, 0.30)
	var body := _blob([-0.92, 0.36, -0.84, -0.10, -0.48, -0.50, 0.0, -0.62, 0.48, -0.50, 0.84, -0.10, 0.92, 0.36, 0.72, 0.54, 0.0, 0.56, -0.72, 0.54])
	var parts := [Art.fill(c, body, SHINE)]
	for s in [[-0.10, -0.40, 10.0], [0.26, -0.34, -25.0], [0.06, -0.14, 30.0], [0.52, -0.10, -40.0], [-0.24, -0.06, -20.0], [0.30, 0.08, 15.0]]:
		parts.append(Art.fill(CREAM, Art.ellipse(Vector2(s[0], s[1]), 0.075, 0.045, s[2], 16), BARE))
	return parts


# --------------------------------------------------------------- toy shop ---

static func _ball(c: Color = Palette.color("red"), band_col: Color = Palette.color("white")) -> Array:
	var body := Art.ellipse(Vector2.ZERO, 0.92, 0.92)
	var parts := [Art.fill(c, body)]
	var band := _curve([-1.1, 0.10, -0.5, 0.34, 0.1, 0.30, 0.6, 0.02, 1.1, -0.50])
	var low := _curve([1.1, -0.06, 0.66, 0.40, 0.14, 0.66, -0.5, 0.70, -1.1, 0.50])
	band.append_array(low)
	parts.append_array(_clip(band_col, band, body))
	parts.append(Art.fill(Color(1, 1, 1, Style.SHINE_ALPHA), Art.ellipse(Vector2(-0.38, -0.46), 0.22, 0.13, -32.0), BARE))
	return parts


static func _car(c: Color = Palette.color("orange")) -> Array:
	var body := _union([
		Art.rrect(Vector2(0.0, 0.16), 1.96, 0.56, 0.24),
		_blob([-0.62, -0.06, -0.52, -0.44, -0.34, -0.62, 0.0, -0.64, 0.28, -0.60, 0.48, -0.36, 0.62, -0.06, 0.0, 0.10])])
	var parts := [Art.fill(c, body, {})]
	parts.append(Art.fill(GLASS, _blob([-0.40, -0.12, -0.34, -0.38, -0.20, -0.46, 0.16, -0.46, 0.32, -0.34, 0.42, -0.12, 0.0, -0.10]), BARE))
	parts.append(_dot(_pal("yellow"), 0.84, 0.10, 0.09))
	for x in [-0.52, 0.52]:
		parts.append_array(_over(TYRE, Art.ellipse(Vector2(x, 0.44), 0.27, 0.27)))
		parts.append(_dot(Color(0.86, 0.87, 0.90), x, 0.44, 0.12))
	return parts


static func _duck() -> Array:
	var c := _pal("yellow")
	var body := _union([
		_blob([-0.96, -0.16, -0.70, 0.02, -0.30, 0.06, 0.20, -0.02, 0.62, 0.10, 0.70, 0.44, 0.44, 0.78, -0.10, 0.88, -0.62, 0.74, -0.90, 0.34]),
		Art.ellipse(Vector2(0.28, -0.38), 0.46, 0.46)])
	return [
		Art.fill(_pal("orange"), _blob([0.62, -0.46, 0.86, -0.42, 1.0, -0.28, 0.84, -0.16, 0.60, -0.18])),
		Art.fill(c, body, {}),
		Art.stroke(c.darkened(0.24), _curve([-0.52, 0.30, -0.36, 0.56, -0.02, 0.60, 0.22, 0.38, 0.16, 0.26]), 0.07, BARE),
		_dot(DARK, 0.42, -0.48, 0.075),
		_dot(Color.WHITE, 0.445, -0.505, 0.025),
		Art.fill(Color(1, 1, 1, Style.SHINE_ALPHA), Art.ellipse(Vector2(0.10, -0.62), 0.13, 0.08, -32.0), BARE),
	]


static func _train() -> Array:
	var c := _pal("green")
	var parts := [
		Art.fill(TYRE, _v([0.40, -0.20, 0.44, -0.56, 0.34, -0.78, 0.82, -0.78, 0.72, -0.56, 0.76, -0.20])),
		Art.fill(_pal("red"), Art.rrect(Vector2(-0.52, -0.78), 1.0, 0.17, 0.08)),
		Art.fill(TYRE, _v([0.80, 0.30, 1.0, 0.62, 0.70, 0.62])),
		Art.fill(c, _union([
			Art.rrect(Vector2(-0.52, -0.16), 0.80, 1.14, 0.08), Art.rrect(Vector2(0.24, 0.04), 1.36, 0.60, 0.18), Art.rrect(Vector2(-0.02, 0.32), 1.84, 0.24, 0.06)])),
		Art.fill(Color(1.0, 0.94, 0.72), Art.rrect(Vector2(-0.52, -0.38), 0.44, 0.40, 0.07), BARE),
		Art.stroke(_pal("yellow"), _v([0.20, -0.20, 0.20, 0.18]), 0.07, BARE),
	]
	for w in [[-0.56, 0.52, 0.30], [0.10, 0.60, 0.22], [0.60, 0.60, 0.22]]:
		parts.append_array(_over(TYRE, Art.ellipse(Vector2(w[0], w[1]), w[2], w[2])))
		parts.append(_dot(_pal("red"), w[0], w[1], w[2] * 0.42))
	return parts


static func _kite() -> Array:
	var top := Vector2(0.14, -1.0)
	var right := Vector2(0.74, -0.42)
	var low := Vector2(0.14, 0.30)
	var left := Vector2(-0.46, -0.42)
	var mid := Vector2(0.14, -0.42)
	var tail := _curve([0.14, 0.30, 0.10, 0.52, -0.14, 0.54, -0.30, 0.66, -0.46, 0.92, -0.72, 0.88])
	var parts := [Art.stroke(STEM.lightened(0.1), tail, 0.05)]
	for b in [[tail[14], -4.0], [tail[29], -42.0]]:
		for s in [-1.0, 1.0]:
			parts.append(Art.fill(_pal("red"), _spin(_v([0.0, 0.0, s * 0.17, -0.11, s * 0.17, 0.11]), b[0], b[1])))
	parts.append_array([
		Art.fill(_pal("red"), PackedVector2Array([top, right, low, left])),
		Art.fill(_pal("yellow"), PackedVector2Array([top, right, mid]), BARE),
		Art.fill(_pal("green"), PackedVector2Array([mid, right, low]), BARE),
		Art.fill(_pal("blue"), PackedVector2Array([left, mid, low]), BARE),
		Art.stroke(Style.OUTLINE, [top, low], 0.03, BARE),
		Art.stroke(Style.OUTLINE, [left, right], 0.03, BARE),
	])
	return parts


static func _drum() -> Array:
	var side := PackedVector2Array([Vector2(-0.84, -0.22)])
	for i in 25:
		var a := PI - PI * i / 24.0
		side.append(Vector2(cos(a) * 0.84, 0.60 + sin(a) * 0.32))
	side.append(Vector2(0.84, -0.22))
	var zig := PackedVector2Array()
	for i in 9:
		var x := -0.80 + i * 0.20
		zig.append(Vector2(x, (0.10 if i % 2 == 0 else 0.56) + 0.24 * sqrt(1.0 - x * x)))
	var parts := [Art.fill(_pal("red"), side), Art.stroke(_pal("white"), zig, 0.07, BARE)]
	parts.append_array(_over(_pal("yellow"), Art.ellipse(Vector2(0.0, -0.20), 0.86, 0.35)))
	parts.append(Art.fill(CREAM, Art.ellipse(Vector2(0.0, -0.22), 0.74, 0.27), BARE))
	for s in [-1.0, 1.0]:
		var stick := _v([s * 0.78, -0.86, -s * 0.24, -0.24])
		parts.append(Art.stroke(Style.OUTLINE, stick, 0.17, BARE))
		parts.append(Art.stroke(Style.OUTLINE, stick.slice(1).duplicate() + stick.slice(1), 0.27, BARE))
		parts.append(Art.stroke(WOOD, stick, 0.09, BARE))
		parts.append(_dot(WOOD, -s * 0.24, -0.24, 0.095))
	return parts


## A plain wooden square reads as a picture frame; the painted face with a star
## is what makes it a toy block. The outline stays a true square.
static func _block() -> Array:
	var panel := Art.rrect(Vector2.ZERO, 1.22, 1.22, 0.12)
	var star := PackedVector2Array()
	for i in 10:
		star.append(Vector2(0.0, 0.03) + Vector2.from_angle(-PI * 0.5 + PI * i / 5.0) * (0.50 if i % 2 == 0 else 0.25))
	var parts := [Art.fill(WOOD, Art.rrect(Vector2.ZERO, 1.76, 1.76, 0.18))]
	parts.append(Art.fill(_pal("blue").lightened(0.12), panel, BARE))
	panel.append(panel[0])
	parts.append(Art.stroke(WOOD.darkened(0.42), panel, 0.05, BARE))
	parts.append_array(_over(_pal("yellow"), star))
	return parts


# --------------------------------------------------------------- pet shop ---

static func _bird() -> Array:
	var c := _pal("blue")
	var body := _union([
		Art.ellipse(Vector2(0.06, -0.06), 0.68, 0.70),
		_blob([-0.40, 0.02, -0.98, -0.12, -1.0, 0.10, -0.80, 0.26, -0.36, 0.42])])
	return [
		Art.stroke(_pal("orange"), _v([-0.12, 0.56, -0.12, 0.90, 0.06, 0.92]), 0.075),
		Art.stroke(_pal("orange"), _v([0.24, 0.56, 0.24, 0.90, 0.42, 0.92]), 0.075),
		Art.fill(_pal("orange"), _v([0.66, -0.34, 1.0, -0.16, 0.66, -0.02])),
		Art.fill(c, body, {}),
		Art.fill(c.lightened(0.62), Art.ellipse(Vector2(0.24, 0.26), 0.38, 0.34), BARE),
		Art.fill(c.darkened(0.24), _blob([-0.62, 0.06, -0.24, -0.16, 0.10, -0.02, 0.02, 0.28, -0.30, 0.36]), BARE),
		_dot(DARK, 0.40, -0.30, 0.08),
		_dot(Color.WHITE, 0.43, -0.33, 0.028),
		Art.fill(Color(1, 1, 1, Style.SHINE_ALPHA), Art.ellipse(Vector2(-0.12, -0.54), 0.16, 0.09, -32.0), BARE),
	]


static func _turtle() -> Array:
	var c := _pal("green")
	var skin := Color(0.72, 0.84, 0.42)
	var shell := _blob([-0.80, 0.28, -0.72, -0.18, -0.40, -0.56, -0.08, -0.66, 0.26, -0.54, 0.54, -0.18, 0.60, 0.28, 0.20, 0.36, -0.40, 0.36])
	var parts := [
		Art.fill(skin, Art.ellipse(Vector2(0.70, -0.06), 0.30, 0.28)),
		Art.fill(skin, _v([-0.74, 0.16, -1.0, 0.34, -0.70, 0.36])),
	]
	for x in [-0.56, -0.26, 0.14, 0.42]:
		parts.append(Art.fill(skin, Art.rrect(Vector2(x, 0.42), 0.24, 0.40, 0.11)))
	parts.append_array(_over(c, shell, SHINE))
	parts.append_array(_clip(c.darkened(0.30), Art.ellipse(Vector2(-0.10, -0.18), 0.21, 0.19, 0.0, 6), shell))
	parts.append_array(_clip(c.darkened(0.30), Art.ellipse(Vector2(-0.54, 0.08), 0.16, 0.15, 0.0, 6), shell))
	parts.append_array(_clip(c.darkened(0.30), Art.ellipse(Vector2(0.34, 0.08), 0.16, 0.15, 0.0, 6), shell))
	parts.append(_dot(DARK, 0.78, -0.14, 0.055))
	parts.append(_smile(0.80, -0.04, 0.13))
	return parts


static func _hamster() -> Array:
	var pink := Color(0.95, 0.62, 0.62)
	var parts := []
	for s in [-1.0, 1.0]:
		parts.append(Art.fill(TAN, Art.ellipse(Vector2(s * 0.50, -0.68), 0.21, 0.21)))
		parts.append(Art.fill(pink, Art.ellipse(Vector2(s * 0.30, 0.86), 0.20, 0.10)))
	parts.append(Art.fill(TAN, _sym([0.0, -0.78, 0.44, -0.68, 0.72, -0.30, 0.84, 0.18, 0.74, 0.64, 0.40, 0.86, 0.0, 0.90]), {}))
	for s in [-1.0, 1.0]:
		parts.append(_dot(pink, s * 0.50, -0.68, 0.11))
	parts.append(Art.fill(CREAM, Art.ellipse(Vector2(0.0, 0.46), 0.46, 0.38), BARE))
	for s in [-1.0, 1.0]:
		parts.append(Art.fill(CREAM, Art.ellipse(Vector2(s * 0.28, -0.12), 0.34, 0.25), BARE))
		parts.append(_dot(DARK, s * 0.32, -0.40, 0.085))
		parts.append(_dot(Color.WHITE, s * 0.32 - 0.025, -0.43, 0.03))
		parts.append(Art.fill(TAN.darkened(0.14), Art.ellipse(Vector2(s * 0.22, 0.32), 0.12, 0.09, s * 25.0), BARE))
	parts.append(Art.fill(pink, Art.ellipse(Vector2(0.0, -0.24), 0.08, 0.06), BARE))
	parts.append(_smile(-0.075, -0.14, 0.08))
	parts.append(_smile(0.075, -0.14, 0.08))
	return parts


static func _snail() -> Array:
	var skin := Color(0.95, 0.80, 0.58)
	var shell := Color(0.80, 0.45, 0.42)
	var body := _blob([-0.98, 0.72, -0.60, 0.50, 0.10, 0.44, 0.40, 0.16, 0.48, -0.16, 0.72, -0.28, 0.94, -0.10, 0.92, 0.26, 0.72, 0.62, 0.36, 0.78, -0.40, 0.80])
	var parts := [
		Art.stroke(skin, _v([0.62, -0.14, 0.54, -0.60]), 0.08),
		Art.stroke(skin, _v([0.80, -0.14, 0.90, -0.58]), 0.08),
		Art.fill(skin, Art.ellipse(Vector2(0.54, -0.62), 0.10, 0.10)),
		Art.fill(skin, Art.ellipse(Vector2(0.90, -0.60), 0.10, 0.10)),
		Art.fill(skin, body)]
	parts.append_array(_over(shell, Art.ellipse(Vector2(-0.22, -0.02), 0.62, 0.60)))
	var spiral := PackedVector2Array()
	for i in 57:
		var a := 0.6 + i * 0.22
		spiral.append(Vector2(-0.22, -0.02) + Vector2.from_angle(a) * (0.03 + 0.0088 * i))
	parts.append(Art.stroke(shell.darkened(0.42), spiral, 0.06, BARE))
	parts.append(_dot(DARK, 0.55, -0.63, 0.05))
	parts.append(_dot(DARK, 0.91, -0.61, 0.05))
	parts.append(_smile(0.76, 0.02, 0.12))
	return parts


static func _bone() -> Array:
	var shapes := [Art.rrect(Vector2.ZERO, 1.40, 0.38, 0.10)]
	for x in [-0.70, 0.70]:
		for y in [-0.22, 0.22]:
			shapes.append(Art.ellipse(Vector2(x, y), 0.28, 0.27))
	return [Art.fill(_pal("white"), _union(shapes))]


static func _bowl(c: Color = Palette.color("red"), paw: Color = Palette.color("white"), flip := false) -> Array:
	var body := _v([-0.72, -0.16, 0.72, -0.16, 0.96, 0.44, 0.90, 0.54, -0.90, 0.54, -0.96, 0.44])
	var parts := [Art.fill(c, body)]
	parts.append_array(_over(c.lightened(0.30), Art.ellipse(Vector2(0.0, -0.18), 0.76, 0.24)))
	var kibble := Color(0.60, 0.36, 0.20)
	parts.append(Art.fill(_shade(c, 0.45, flip), Art.ellipse(Vector2(0.0, -0.16), 0.62, 0.15), BARE))
	for k in [[-0.40, -0.18], [-0.14, -0.22], [0.14, -0.22], [0.40, -0.18], [-0.26, -0.12], [0.02, -0.11], [0.28, -0.12]]:
		parts.append(Art.fill(kibble, Art.ellipse(Vector2(k[0], k[1]), 0.12, 0.08), BARE))
	# A paw print says whose bowl it is.
	parts.append(Art.fill(paw, Art.ellipse(Vector2(0.0, 0.34), 0.13, 0.10), BARE))
	for t in [[-0.17, 0.22], [-0.06, 0.15], [0.06, 0.15], [0.17, 0.22]]:
		parts.append(_dot(paw, t[0], t[1], 0.045))
	return parts


static func _yarn(c: Color = Palette.color("purple"), flip := false) -> Array:
	var body := Art.ellipse(Vector2(-0.08, -0.10), 0.80, 0.80)
	var parts := [Art.stroke(c, _curve([0.20, 0.62, 0.50, 0.80, 0.78, 0.66, 0.70, 0.46, 0.60, 0.68, 0.76, 0.90, 0.98, 0.86]), 0.09), Art.fill(c, body)]
	var strands := []
	for i in 4:
		var o := i * 0.24
		strands.append(_curve([-1.0, -0.36 + o, -0.40, -0.52 + o * 1.1, 0.10, -0.94 + o * 1.4]))
	for i in 3:
		var o := i * 0.24
		strands.append(_curve([0.10 + o * 0.7, -1.0 + o, 0.34 + o * 0.3, -0.30 + o * 0.5, 0.24 + o * 0.1, 0.90]))
	for i in 2:
		strands.append(_curve([-0.80, 0.36 + i * 0.22, -0.30, 0.48 + i * 0.16, 0.24, 0.34 + i * 0.22]))
	for s in strands:
		parts.append_array(_clip_line(_shade(c, 0.34, flip), s, 0.05, body))
	return parts


static func _carrot() -> Array:
	var c := _pal("orange")
	var body := _blob([0.20, -0.52, 0.44, -0.44, 0.52, -0.20, 0.30, 0.12, -0.20, 0.56, -0.74, 0.92, -0.94, 0.94, -0.92, 0.74, -0.56, 0.20, -0.12, -0.30])
	var parts := []
	for l in [[0.50, -1.0], [0.98, -0.52], [0.92, -0.92]]:
		parts.append(_leaf(Vector2(0.30, -0.32), Vector2(l[0], l[1]), 0.18))
	parts.append(Art.fill(c, body))
	parts.append(_glint(-0.02, -0.20, 0.17, 0.07, -46.0))
	for l in [[-0.06, -0.34, 0.14, -0.14], [0.40, 0.04, 0.16, -0.10], [-0.52, 0.18, -0.30, 0.34], [0.00, 0.40, -0.18, 0.26], [-0.62, 0.84, -0.72, 0.68]]:
		parts.append_array(_clip_line(c.darkened(0.30), _v([l[0], l[1], l[2], l[3]]), 0.05, body))
	return parts


static func _bell() -> Array:
	var c := _pal("yellow")
	var ring := Art.ellipse(Vector2(0.0, -0.80), 0.15, 0.15, 0.0, 24)
	ring.append(ring[0])
	return [
		Art.stroke(c.darkened(0.14), ring, 0.09),
		Art.fill(c.darkened(0.30), Art.ellipse(Vector2(0.0, 0.76), 0.20, 0.20)),
		Art.fill(c, _sym([0.0, -0.66, 0.34, -0.54, 0.50, -0.14, 0.58, 0.28, 0.84, 0.54, 0.78, 0.70, 0.40, 0.72, 0.0, 0.72])),
		_glint(-0.24, -0.20, 0.10, 0.20, 14.0),
		Art.stroke(c.darkened(0.26), _curve([-0.60, 0.40, 0.0, 0.48, 0.60, 0.40]), 0.06, BARE),
	]


# ---------------------------------------------------------------- backgrounds
# docs/specs/M2-4b.md, "Style": a shop's wall, awning and floor, in style B.
# No shelf, no counter, no window: those move with the knobs and are drawn by
# the scene (ShelfBoards). The left third stays plain for the customer.

const WALL_TO_WHITE := 0.72
const WALL_SHADE := Color("#A66B3D")
const SUNSET_TOP := Color("#F9D9A0")
const SUNSET_BOTTOM := Color("#F2A65A")
const FLOOR_TOP := Color("#DBA36B")
const FLOOR_BOTTOM := Color("#B8804F")
const PLANK := Color(0.45, 0.28, 0.18, 0.22)
const AWNING_PX := 80.0
const AWNING_STRIPE_PX := 120.0
const SCALLOP_R := 60.0

## A wall that fights the things in front of it is lifted toward white
## (docs/STYLE_GUIDE.md §11 squint test): its top goes up to 85% white and its
## foot is lightened to match. Found by looking at the shop fixtures, 2026-12-21:
## the fruit stand's green wall swallowed the pear and the pineapple's leaves.
const WALL_LIFT := {"fruit_stand": 0.13}


static func wall_colours(col: Color, lift: float = 0.0) -> Array:
	var top := col.lerp(Color.WHITE, WALL_TO_WHITE + lift)
	var foot := col.lerp(WALL_SHADE, 0.12).lerp(Color.WHITE, lift * 2.5)
	return [top, foot]


## Paint one background onto `ci`, 1920x1080 stage pixels.
static func paint_background(ci: CanvasItem, col: Color, sunset: bool, lift: float = 0.0) -> void:
	var w := float(Style.BACKGROUND_PX.x)
	var h := float(Style.BACKGROUND_PX.y)
	var wall_end := h * 0.80
	var wc := wall_colours(col, lift)
	if sunset:
		wc = [SUNSET_TOP, SUNSET_BOTTOM]
	_bg_vgrad(ci, Rect2(0, 0, w, wall_end), wc[0], wc[1])
	var x := 0.0
	while x < w:
		ci.draw_rect(Rect2(x, 0, 34.0, wall_end), Color(1, 1, 1, 0.07))
		x += 96.0
	# Floor, planks wider apart toward the front.
	_bg_vgrad(ci, Rect2(0, wall_end, w, h - wall_end), FLOOR_TOP, FLOOR_BOTTOM)
	for k in 5:
		var fy := wall_end + 12.0 + float(k * k) * 7.0 + float(k) * 16.0
		ci.draw_rect(Rect2(0, fy, w, 3.0), PLANK)
	# Skirting, and the soft shadow where the wall meets the floor.
	ci.draw_rect(Rect2(0, h * 0.78, w, 22.0), col.darkened(0.2))
	_bg_vgrad(ci, Rect2(0, h * 0.78 + 22.0, w, 26.0), Color(0.30, 0.16, 0.12, 0.30), Color(0.30, 0.16, 0.12, 0.0))
	# The awning: its shadow on the wall first, then the stripes.
	_bg_vgrad(ci, Rect2(0, AWNING_PX + SCALLOP_R - 6.0, w, 46.0), Color(0.30, 0.16, 0.12, 0.26), Color(0.30, 0.16, 0.12, 0.0))
	var i := 0
	var sx := 0.0
	var edge := PackedVector2Array()
	while sx < w:
		var stripe := col if i % 2 == 0 else Color.WHITE
		var pts := PackedVector2Array([Vector2(sx, 0), Vector2(sx + AWNING_STRIPE_PX, 0)])
		var arc := PackedVector2Array()
		for s in 13:
			var a := PI * float(s) / 12.0   # right to left along the bottom
			arc.append(Vector2(sx + AWNING_STRIPE_PX * 0.5 + cos(a) * SCALLOP_R, AWNING_PX + sin(a) * SCALLOP_R))
		pts.append_array(arc)
		var cols := PackedColorArray()
		for v in pts:
			cols.append(Style.lit(stripe).lerp(Style.shaded(stripe), v.y / (AWNING_PX + SCALLOP_R)))
		ci.draw_polygon(pts, cols)
		var rev := arc.duplicate()
		rev.reverse()
		edge.append_array(rev)
		sx += AWNING_STRIPE_PX
		i += 1
	ci.draw_polyline(edge, Style.OUTLINE, 4.0, true)


static func _bg_vgrad(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	ci.draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


# ------------------------------------------------------------- customers ---
# docs/specs/M2-5.md. The unit space of the bake-off customer: feet at (0, 0),
# about 2.4 units tall, y up is negative. Every point stays within x ±0.88 and
# y -2.50..0.03 (a stroke counted grown by half its width), so nothing is cut by
# the file's edge at 320 px per unit. Arms hang at the sides.

const CUSTOMER_IDS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const SKIN := Color(0.90, 0.69, 0.52)
const SKIN_DEEP := Color(0.55, 0.36, 0.24)
const CHEEK := Color(0.98, 0.52, 0.52, 0.55)
const HEAD := Vector2(0.0, -1.86)
const SHOULDER := Vector2(0.44, -1.16)
const HAND := Vector2(0.66, -0.62)


static func customer_ids() -> PackedInt32Array:
	return PackedInt32Array(CUSTOMER_IDS)


## Parts for one customer; an unknown id draws customer 1.
static func customer_parts(id: int) -> Array:
	match id:
		2: return _grandma()
		3: return _dog()
		4: return _robot()
		5: return _rabbit()
		6: return _grandpa()
		7: return _cat()
		8: return _penguin()
		9: return _astronaut()
		10: return _farmer()
	return _child()


## { colour: area }, a fill counted by its box and a stroke by what it paints,
## as main_color counts (the "three largest colours" test of M2-5).
static func colour_areas(parts: Array) -> Dictionary:
	var area := {}
	for p in parts:
		var a := 0.0
		if p.has("pts"):
			a = Art.bounds(p["pts"]).get_area()
		else:
			var line: PackedVector2Array = p["line"]
			for i in range(1, line.size()):
				a += line[i].distance_to(line[i - 1])
			a *= float(p["w"])
		area[p["col"]] = float(area.get(p["col"], 0.0)) + a
	return area


## The legs, shoes, sleeves, hands and a body shape: the frame most customers share.
static func _frame(legs: Color, shoes: Color, sleeves: Color, hands: Color, body: Color) -> Array:
	return [
		Art.fill(legs, Art.rrect(Vector2(-0.22, -0.26), 0.28, 0.52, 0.12)),
		Art.fill(legs, Art.rrect(Vector2(0.22, -0.26), 0.28, 0.52, 0.12)),
		Art.fill(shoes, Art.ellipse(Vector2(-0.25, -0.09), 0.23, 0.11)),
		Art.fill(shoes, Art.ellipse(Vector2(0.25, -0.09), 0.23, 0.11)),
		Art.stroke(sleeves, _v([-SHOULDER.x, SHOULDER.y, -0.605, -0.755]), 0.22),
		Art.stroke(sleeves, _v([SHOULDER.x, SHOULDER.y, 0.605, -0.755]), 0.22),
		Art.fill(hands, Art.ellipse(Vector2(-HAND.x, HAND.y), 0.14, 0.14)),
		Art.fill(hands, Art.ellipse(HAND, 0.14, 0.14)),
		Art.fill(body, Art.rrect(Vector2(0.0, -0.88), 1.02, 1.02, 0.36), SHINE),
	]


## Dot eyes, round cheeks and a small closed smile around a head centre.
static func _face(c: Vector2, cheeks: bool = true) -> Array:
	var out := []
	if cheeks:
		out.append(Art.fill(CHEEK, Art.ellipse(c + Vector2(-0.33, 0.16), 0.09, 0.07), BARE))
		out.append(Art.fill(CHEEK, Art.ellipse(c + Vector2(0.33, 0.16), 0.09, 0.07), BARE))
	out.append(Art.fill(DARK, Art.ellipse(c + Vector2(-0.19, 0.02), 0.065, 0.075), BARE))
	out.append(Art.fill(DARK, Art.ellipse(c + Vector2(0.19, 0.02), 0.065, 0.075), BARE))
	out.append(Art.stroke(DARK, Art.arc(c + Vector2(0.0, 0.10), 0.19, 25.0, 155.0, 12), 0.05, BARE))
	return out


## 1 — the bake-off child, arms down and shoes a step higher.
static func _child() -> Array:
	var parts := _frame(Art.TROUSERS, Art.SHOES, Art.SHIRT, SKIN, Art.SHIRT)
	parts.append(Art.fill(SKIN, Art.ellipse(HEAD, 0.52, 0.50)))
	var hair := Art.arc(HEAD, 0.58, 188.0, 352.0, 20)
	hair.append_array(_v([0.40, -2.04, 0.14, -2.12, -0.12, -2.02, -0.40, -2.06]))
	parts.append(Art.fill(Art.HAIR, hair))
	parts.append_array(_face(HEAD))
	return parts


## 2 — grandma: grey bun, round glasses, teal cardigan, long plum skirt, handbag.
static func _grandma() -> Array:
	var teal := Color(0.18, 0.62, 0.62)
	var plum := Color(0.55, 0.24, 0.47)
	var grey := Color(0.80, 0.80, 0.84)
	var bag := Color(0.93, 0.70, 0.30)
	var parts := [
		Art.fill(DARK.lightened(0.25), Art.ellipse(Vector2(-0.22, -0.09), 0.20, 0.10)),
		Art.fill(DARK.lightened(0.25), Art.ellipse(Vector2(0.22, -0.09), 0.20, 0.10)),
		Art.fill(plum, _v([-0.40, -0.80, 0.40, -0.80, 0.56, -0.14, -0.56, -0.14])),
		Art.stroke(teal, _v([-SHOULDER.x, SHOULDER.y, -0.605, -0.755]), 0.22),
		Art.stroke(teal, _v([SHOULDER.x, SHOULDER.y, 0.605, -0.755]), 0.22),
		Art.stroke(bag.darkened(0.3), Art.arc(Vector2(0.66, -0.50), 0.13, 180.0, 360.0, 10), 0.04),
		Art.fill(bag, Art.rrect(Vector2(0.66, -0.36), 0.34, 0.26, 0.07)),
		Art.fill(SKIN, Art.ellipse(Vector2(-HAND.x, HAND.y), 0.14, 0.14)),
		Art.fill(SKIN, Art.ellipse(HAND, 0.14, 0.14)),
		Art.fill(teal, Art.rrect(Vector2(0.0, -1.0), 0.98, 0.82, 0.32), SHINE),
		Art.stroke(teal.darkened(0.25), _v([0.0, -1.36, 0.0, -0.66]), 0.04, BARE),
		_dot(Color(0.98, 0.92, 0.80), 0.09, -1.18, 0.04),
		_dot(Color(0.98, 0.92, 0.80), 0.09, -0.92, 0.04),
		Art.fill(grey, Art.ellipse(Vector2(0.0, -2.36), 0.20, 0.13)),
		Art.fill(SKIN, Art.ellipse(HEAD, 0.50, 0.48)),
	]
	var hair := Art.arc(HEAD, 0.55, 190.0, 350.0, 20)
	hair.append_array(_v([0.36, -2.06, 0.0, -2.14, -0.36, -2.06]))
	parts.append(Art.fill(grey, hair))
	parts.append_array(_face(HEAD))
	for x in [-0.19, 0.19]:
		parts.append(Art.stroke(DARK, Art.arc(HEAD + Vector2(x, 0.02), 0.14, 0.0, 360.0, 20), 0.035, BARE))
	parts.append(Art.stroke(DARK, _v([-0.05, -1.84, 0.05, -1.84]), 0.035, BARE))
	return parts


## 3 — a tan dog on two legs: floppy darker ears, cream muzzle, red collar, tail.
static func _dog() -> Array:
	var tan := Color(0.84, 0.62, 0.38)
	var ear := Color(0.58, 0.38, 0.22)
	var cream := Color(0.98, 0.90, 0.76)
	var red := Color(0.88, 0.24, 0.24)
	var parts := [
		Art.stroke(tan, _curve([0.36, -0.50, 0.62, -0.62, 0.74, -0.92, 0.70, -1.12]), 0.14),
		Art.fill(tan, Art.rrect(Vector2(-0.22, -0.26), 0.28, 0.52, 0.12)),
		Art.fill(tan, Art.rrect(Vector2(0.22, -0.26), 0.28, 0.52, 0.12)),
		Art.fill(cream, Art.ellipse(Vector2(-0.25, -0.09), 0.22, 0.11)),
		Art.fill(cream, Art.ellipse(Vector2(0.25, -0.09), 0.22, 0.11)),
		Art.stroke(tan, _v([-SHOULDER.x, SHOULDER.y, -0.605, -0.755]), 0.22),
		Art.stroke(tan, _v([SHOULDER.x, SHOULDER.y, 0.605, -0.755]), 0.22),
		Art.fill(cream, Art.ellipse(Vector2(-HAND.x, HAND.y), 0.14, 0.14)),
		Art.fill(cream, Art.ellipse(HAND, 0.14, 0.14)),
		Art.fill(tan, Art.rrect(Vector2(0.0, -0.88), 1.0, 1.02, 0.40), SHINE),
		Art.fill(cream, Art.ellipse(Vector2(0.0, -0.80), 0.30, 0.38), BARE),
		Art.stroke(red, _v([-0.34, -1.38, 0.34, -1.38]), 0.14),
		_dot(Color(0.99, 0.80, 0.22), 0.0, -1.28, 0.07),
		Art.fill(tan, Art.ellipse(HEAD, 0.50, 0.48)),
		Art.fill(ear, Art.ellipse(Vector2(-0.50, -1.84), 0.15, 0.32, 14.0)),
		Art.fill(ear, Art.ellipse(Vector2(0.50, -1.84), 0.15, 0.32, -14.0)),
		Art.fill(cream, Art.ellipse(Vector2(0.0, -1.68), 0.26, 0.19), BARE),
		_dot(DARK, -0.19, -1.90, 0.065),
		_dot(DARK, 0.19, -1.90, 0.065),
		Art.fill(DARK, Art.ellipse(Vector2(0.0, -1.76), 0.09, 0.065), BARE),
		Art.stroke(DARK, Art.arc(Vector2(-0.07, -1.68), 0.07, 20.0, 160.0, 8), 0.035, BARE),
		Art.stroke(DARK, Art.arc(Vector2(0.07, -1.68), 0.07, 20.0, 160.0, 8), 0.035, BARE),
	]
	return parts


## 4 — a light-blue robot: square head, round yellow eyes, antenna with a red ball.
static func _robot() -> Array:
	var blue := Color(0.55, 0.78, 0.95)
	var grey := Color(0.62, 0.64, 0.70)
	var yellow := Color(0.99, 0.84, 0.25)
	var parts := [
		Art.fill(grey, Art.rrect(Vector2(-0.22, -0.28), 0.22, 0.52, 0.06)),
		Art.fill(grey, Art.rrect(Vector2(0.22, -0.28), 0.22, 0.52, 0.06)),
		Art.fill(grey.darkened(0.3), Art.rrect(Vector2(-0.25, -0.09), 0.40, 0.18, 0.06)),
		Art.fill(grey.darkened(0.3), Art.rrect(Vector2(0.25, -0.09), 0.40, 0.18, 0.06)),
		Art.stroke(grey, _v([-0.46, -1.16, -0.62, -0.74]), 0.14),
		Art.stroke(grey, _v([0.46, -1.16, 0.62, -0.74]), 0.14),
		Art.fill(grey.darkened(0.3), Art.ellipse(Vector2(-0.66, -0.62), 0.14, 0.14)),
		Art.fill(grey.darkened(0.3), Art.ellipse(Vector2(0.66, -0.62), 0.14, 0.14)),
		Art.fill(blue, Art.rrect(Vector2(0.0, -0.88), 1.04, 0.98, 0.10), SHINE),
		Art.fill(blue.darkened(0.2), Art.rrect(Vector2(0.0, -0.86), 0.54, 0.40, 0.06), BARE),
		_dot(Color(0.95, 0.36, 0.30), -0.12, -0.86, 0.07),
		_dot(Color(0.36, 0.78, 0.40), 0.12, -0.86, 0.07),
		Art.stroke(grey, _v([0.0, -2.26, 0.0, -2.38]), 0.06),
		_dot(Color(0.92, 0.25, 0.25), 0.0, -2.40, 0.08),
		Art.fill(grey, Art.rrect(Vector2(0.0, -1.42), 0.30, 0.14, 0.04)),
		Art.fill(blue, Art.rrect(Vector2(0.0, -1.84), 1.00, 0.84, 0.14), SHINE),
		_dot(yellow, -0.22, -1.90, 0.13),
		_dot(yellow, 0.22, -1.90, 0.13),
		_dot(DARK, -0.22, -1.90, 0.06),
		_dot(DARK, 0.22, -1.90, 0.06),
		Art.stroke(DARK, Art.arc(Vector2(0.0, -1.70), 0.14, 25.0, 155.0, 10), 0.05, BARE),
	]
	return parts


## 5 — a white rabbit: long ears with pink inside, pink nose, green dungarees.
static func _rabbit() -> Array:
	var white := Color(0.97, 0.96, 0.94)
	var pink := Color(0.97, 0.64, 0.72)
	var green := Color(0.30, 0.66, 0.36)
	var c := Vector2(0.0, -1.78)
	var parts := [
		Art.fill(green, Art.rrect(Vector2(-0.22, -0.28), 0.28, 0.52, 0.12)),
		Art.fill(green, Art.rrect(Vector2(0.22, -0.28), 0.28, 0.52, 0.12)),
		Art.fill(white, Art.ellipse(Vector2(-0.25, -0.09), 0.23, 0.11)),
		Art.fill(white, Art.ellipse(Vector2(0.25, -0.09), 0.23, 0.11)),
		Art.stroke(white, _v([-SHOULDER.x, SHOULDER.y, -0.605, -0.755]), 0.22),
		Art.stroke(white, _v([SHOULDER.x, SHOULDER.y, 0.605, -0.755]), 0.22),
		Art.fill(white, Art.ellipse(Vector2(-HAND.x, HAND.y), 0.14, 0.14)),
		Art.fill(white, Art.ellipse(HAND, 0.14, 0.14)),
		Art.fill(white, Art.rrect(Vector2(0.0, -0.92), 0.98, 0.96, 0.38)),
		Art.fill(green, Art.rrect(Vector2(0.0, -0.66), 0.98, 0.52, 0.20), SHINE),
		Art.fill(green, Art.rrect(Vector2(0.0, -0.98), 0.54, 0.40, 0.08)),
		Art.stroke(green, _v([-0.24, -1.14, -0.36, -1.34]), 0.08),
		Art.stroke(green, _v([0.24, -1.14, 0.36, -1.34]), 0.08),
		_dot(Color(0.99, 0.84, 0.25), -0.18, -1.08, 0.05),
		_dot(Color(0.99, 0.84, 0.25), 0.18, -1.08, 0.05),
		Art.fill(white, Art.ellipse(Vector2(-0.20, -2.18), 0.13, 0.30, -8.0)),
		Art.fill(white, Art.ellipse(Vector2(0.20, -2.18), 0.13, 0.30, 8.0)),
		Art.fill(pink, Art.ellipse(Vector2(-0.20, -2.18), 0.06, 0.21, -8.0), BARE),
		Art.fill(pink, Art.ellipse(Vector2(0.20, -2.18), 0.06, 0.21, 8.0), BARE),
		Art.fill(white, Art.ellipse(c, 0.48, 0.44), SHINE),
	]
	parts.append_array(_face(c))
	parts.append(Art.fill(pink, Art.ellipse(c + Vector2(0.0, 0.07), 0.07, 0.05), BARE))
	return parts


## 6 — grandpa: white side hair and moustache, mustard jumper, brown trousers, green flat cap.
static func _grandpa() -> Array:
	var mustard := Color(0.89, 0.70, 0.22)
	var brown := Color(0.50, 0.34, 0.22)
	var cap := Color(0.34, 0.56, 0.32)
	var white := Color(0.96, 0.96, 0.95)
	var parts := _frame(brown, DARK.lightened(0.2), mustard, SKIN, mustard)
	parts.append(Art.stroke(mustard.darkened(0.2), _v([-0.46, -0.42, 0.46, -0.42]), 0.08, BARE))
	parts.append(Art.fill(white, Art.ellipse(Vector2(-0.48, -1.86), 0.13, 0.20)))
	parts.append(Art.fill(white, Art.ellipse(Vector2(0.48, -1.86), 0.13, 0.20)))
	parts.append(Art.fill(SKIN, Art.ellipse(HEAD, 0.50, 0.48)))
	parts.append_array(_face(HEAD))
	parts.append(Art.fill(white, _blob([-0.24, -1.74, 0.0, -1.80, 0.24, -1.74, 0.12, -1.69, 0.0, -1.72, -0.12, -1.69]), BARE))
	parts.append(Art.fill(cap, Art.arc(HEAD + Vector2(0.0, -0.02), 0.54, 192.0, 348.0, 18), SHINE))
	parts.append(Art.fill(cap.darkened(0.15), Art.ellipse(Vector2(0.0, -1.98), 0.58, 0.07)))
	return parts


## 7 — an orange tabby: pointed ears, white muzzle and paws, curled tail, blue scarf.
static func _cat() -> Array:
	var orange := Color(0.96, 0.60, 0.24)
	var stripe := Color(0.80, 0.42, 0.14)
	var white := Color(0.98, 0.96, 0.92)
	var blue := Color(0.28, 0.48, 0.88)
	var parts := [
		Art.stroke(orange, _curve([0.30, -0.42, 0.66, -0.50, 0.78, -0.82, 0.64, -1.06, 0.50, -0.94]), 0.13),
		Art.fill(orange, Art.rrect(Vector2(-0.22, -0.26), 0.28, 0.52, 0.12)),
		Art.fill(orange, Art.rrect(Vector2(0.22, -0.26), 0.28, 0.52, 0.12)),
		Art.fill(white, Art.ellipse(Vector2(-0.25, -0.09), 0.22, 0.11)),
		Art.fill(white, Art.ellipse(Vector2(0.25, -0.09), 0.22, 0.11)),
		Art.stroke(orange, _v([-SHOULDER.x, SHOULDER.y, -0.605, -0.755]), 0.22),
		Art.stroke(orange, _v([SHOULDER.x, SHOULDER.y, 0.605, -0.755]), 0.22),
		Art.fill(white, Art.ellipse(Vector2(-HAND.x, HAND.y), 0.14, 0.14)),
		Art.fill(white, Art.ellipse(HAND, 0.14, 0.14)),
		Art.fill(orange, Art.rrect(Vector2(0.0, -0.88), 0.98, 1.02, 0.40), SHINE),
		Art.fill(white, Art.ellipse(Vector2(0.0, -0.78), 0.26, 0.34), BARE),
		Art.fill(orange, _v([-0.46, -2.06, -0.40, -2.44, -0.12, -2.24])),
		Art.fill(orange, _v([0.46, -2.06, 0.40, -2.44, 0.12, -2.24])),
		Art.fill(orange, Art.ellipse(HEAD, 0.50, 0.44), SHINE),
		Art.fill(Color(0.97, 0.64, 0.72), _v([-0.38, -2.10, -0.36, -2.32, -0.20, -2.20]), BARE),
		Art.fill(Color(0.97, 0.64, 0.72), _v([0.38, -2.10, 0.36, -2.32, 0.20, -2.20]), BARE),
		Art.stroke(stripe, _v([0.0, -2.26, 0.0, -2.12]), 0.05, BARE),
		Art.stroke(stripe, _v([-0.12, -2.24, -0.10, -2.12]), 0.04, BARE),
		Art.stroke(stripe, _v([0.12, -2.24, 0.10, -2.12]), 0.04, BARE),
		Art.fill(white, Art.ellipse(Vector2(0.0, -1.68), 0.24, 0.16), BARE),
		_dot(DARK, -0.19, -1.88, 0.065),
		_dot(DARK, 0.19, -1.88, 0.065),
		Art.fill(Color(0.97, 0.56, 0.64), _v([-0.06, -1.78, 0.06, -1.78, 0.0, -1.72]), BARE),
		Art.stroke(DARK, Art.arc(Vector2(-0.06, -1.68), 0.06, 20.0, 160.0, 8), 0.03, BARE),
		Art.stroke(DARK, Art.arc(Vector2(0.06, -1.68), 0.06, 20.0, 160.0, 8), 0.03, BARE),
		Art.stroke(blue, _v([-0.40, -1.40, 0.40, -1.40]), 0.16),
		Art.fill(blue, _v([0.14, -1.42, 0.34, -1.42, 0.30, -1.00, 0.16, -1.02])),
	]
	return parts


## 8 — a penguin: black body, white belly and face, orange beak and feet, red bobble hat.
static func _penguin() -> Array:
	var black := Color(0.18, 0.18, 0.24)
	var white := Color(0.98, 0.98, 0.97)
	var orange := Color(0.98, 0.62, 0.18)
	var red := Color(0.90, 0.24, 0.26)
	var parts := [
		Art.fill(orange, Art.ellipse(Vector2(-0.26, -0.08), 0.22, 0.10)),
		Art.fill(orange, Art.ellipse(Vector2(0.26, -0.08), 0.22, 0.10)),
		Art.fill(black, Art.ellipse(Vector2(-0.62, -0.96), 0.13, 0.40, 18.0)),
		Art.fill(black, Art.ellipse(Vector2(0.62, -0.96), 0.13, 0.40, -18.0)),
		Art.fill(black, Art.ellipse(Vector2(0.0, -1.12), 0.66, 1.06)),
		Art.fill(white, Art.ellipse(Vector2(0.0, -0.78), 0.46, 0.66), BARE),
		Art.fill(white, Art.ellipse(Vector2(-0.16, -1.72), 0.23, 0.25), BARE),
		Art.fill(white, Art.ellipse(Vector2(0.16, -1.72), 0.23, 0.25), BARE),
		_glint(-0.36, -1.40, 0.10, 0.06),
		_dot(DARK, -0.17, -1.80, 0.065),
		_dot(DARK, 0.17, -1.80, 0.065),
		Art.fill(CHEEK, Art.ellipse(Vector2(-0.30, -1.62), 0.08, 0.06), BARE),
		Art.fill(CHEEK, Art.ellipse(Vector2(0.30, -1.62), 0.08, 0.06), BARE),
		Art.fill(orange, _v([-0.12, -1.70, 0.12, -1.70, 0.0, -1.56])),
		Art.fill(red, Art.arc(Vector2(0.0, -2.02), 0.40, 195.0, 345.0, 16)),
		Art.fill(white.darkened(0.06), Art.rrect(Vector2(0.0, -2.08), 0.78, 0.10, 0.05)),
		Art.fill(red, Art.ellipse(Vector2(0.0, -2.38), 0.09, 0.09)),
	]
	return parts


## 9 — an astronaut: white suit with blue trim, round helmet with the visor open
## on a smiling face, a little pennant patch (no real flag).
static func _astronaut() -> Array:
	var suit := Color(0.95, 0.95, 0.97)
	var trim := Color(0.26, 0.46, 0.86)
	var boots := Color(0.50, 0.54, 0.62)
	var visor := Color(0.40, 0.56, 0.78)
	var parts := _frame(suit, boots, suit, suit, suit)
	parts.append(Art.stroke(trim, _v([-0.46, -0.46, 0.46, -0.46]), 0.09, BARE))
	parts.append(Art.stroke(trim, _v([-0.06, -1.20, -0.06, -0.52]), 0.05, BARE))
	parts.append(Art.fill(Color(0.98, 0.62, 0.18), _v([0.14, -1.18, 0.40, -1.08, 0.14, -0.98]), BARE))
	parts.append(Art.stroke(trim, _v([-0.66, -0.80, -0.56, -0.80]), 0.06, BARE))
	parts.append(Art.stroke(trim, _v([0.56, -0.80, 0.66, -0.80]), 0.06, BARE))
	parts.append(Art.fill(suit, Art.ellipse(HEAD, 0.58, 0.56), SHINE))
	parts.append(Art.fill(visor, Art.arc(HEAD + Vector2(0, -0.02), 0.50, 200.0, 340.0, 14), BARE))
	parts.append(Art.fill(SKIN_DEEP, Art.ellipse(HEAD + Vector2(0, 0.08), 0.38, 0.34), BARE))
	parts.append(Art.fill(DARK.lightened(0.1), Art.arc(HEAD + Vector2(0, 0.02), 0.36, 200.0, 340.0, 12), BARE))
	parts.append(Art.fill(CHEEK, Art.ellipse(HEAD + Vector2(-0.23, 0.20), 0.07, 0.05), BARE))
	parts.append(Art.fill(CHEEK, Art.ellipse(HEAD + Vector2(0.23, 0.20), 0.07, 0.05), BARE))
	parts.append(_dot(DARK, -0.14, -1.76, 0.06))
	parts.append(_dot(DARK, 0.14, -1.76, 0.06))
	parts.append(Art.stroke(DARK, Art.arc(HEAD + Vector2(0, 0.18), 0.14, 25.0, 155.0, 10), 0.045, BARE))
	return parts


## 10 — a farmer: straw hat, red checked shirt, blue dungarees, brown boots, freckles.
static func _farmer() -> Array:
	var red := Color(0.86, 0.26, 0.24)
	var check := Color(0.66, 0.14, 0.16)
	var denim := Color(0.30, 0.46, 0.76)
	var boots := Color(0.48, 0.30, 0.18)
	var straw := Color(0.96, 0.84, 0.48)
	var parts := _frame(denim, boots, red, SKIN, red)
	var torso := Art.rrect(Vector2(0.0, -0.88), 1.02, 1.02, 0.36)
	for x in [-0.30, -0.10, 0.10, 0.30]:
		parts.append_array(_clip_line(check, _v([x, -1.40, x, -0.36]), 0.04, torso))
	for y in [-1.20, -1.00]:
		parts.append_array(_clip_line(check, _v([-0.52, y, 0.52, y]), 0.04, torso))
	parts.append(Art.fill(denim, Art.rrect(Vector2(0.0, -0.60), 1.02, 0.48, 0.18)))
	parts.append(Art.fill(denim, Art.rrect(Vector2(0.0, -0.92), 0.56, 0.40, 0.08), SHINE))
	parts.append(Art.stroke(denim, _v([-0.24, -1.10, -0.36, -1.34]), 0.08))
	parts.append(Art.stroke(denim, _v([0.24, -1.10, 0.36, -1.34]), 0.08))
	parts.append(_dot(Color(0.99, 0.84, 0.25), -0.18, -1.04, 0.05))
	parts.append(_dot(Color(0.99, 0.84, 0.25), 0.18, -1.04, 0.05))
	parts.append(Art.fill(SKIN, Art.ellipse(HEAD, 0.50, 0.48)))
	parts.append_array(_face(HEAD))
	for f in [[-0.30, -1.76], [-0.38, -1.72], [-0.28, -1.68], [0.30, -1.76], [0.38, -1.72], [0.28, -1.68]]:
		parts.append(_dot(Color(0.66, 0.40, 0.24), f[0], f[1], 0.022))
	parts.append(Art.fill(straw, Art.rrect(Vector2(0.0, -2.30), 0.66, 0.34, 0.14), SHINE))
	parts.append(Art.fill(red, Art.rrect(Vector2(0.0, -2.17), 0.66, 0.08, 0.03), BARE))
	parts.append(Art.fill(straw, Art.ellipse(Vector2(0.0, -2.12), 0.84, 0.11)))
	return parts


# ------------------------------------------------- extras (docs/specs/M1-4b.md) ---

## The coin: a yellow disc, a darker ring and a darker star, one point up.
## No numeral, no letter, no face, no currency sign: every coin is worth one.
## Item unit space, -1..1.
static func coin_parts() -> Array:
	var y := _pal("yellow")
	var d := y.darkened(0.30)
	var ring := Art.ellipse(Vector2.ZERO, 0.66, 0.66)
	ring.append(ring[0])
	var star := PackedVector2Array()
	for i in 10:
		var r := 0.38 if i % 2 == 0 else 0.17
		var a := -PI * 0.5 + TAU * float(i) / 10.0
		star.append(Vector2(cos(a), sin(a)) * r)
	var star_ring := star.duplicate()
	star_ring.append(star[0])
	return [
		Art.fill(y, Art.ellipse(Vector2.ZERO, 0.92, 0.92), SHINE),
		Art.stroke(d, ring, 0.07, BARE),
		Art.fill(d, star, BARE),
		Art.stroke(d, star_ring, 0.07, BARE),
	]


## The launcher icon's awning (docs/specs/M5-2b.md, "The icon"): five stripes
## 26 px wide, red and white by turns, red at both ends, x 151 to 281 and y 110 to
## 142, in the 432 px icon canvas's own pixels (paint it with an identity
## transform). Its top corners stay inside the middle 264 px circle launchers keep.
const ICON_AWNING_LEFT := 151.0
const ICON_AWNING_TOP := 110.0
const ICON_AWNING_BOTTOM := 142.0
const ICON_STRIPE_PX := 26.0
const ICON_STRIPES := 5


static func icon_awning_parts() -> Array:
	var parts := []
	for i in ICON_STRIPES:
		var x0 := ICON_AWNING_LEFT + ICON_STRIPE_PX * i
		var x1 := x0 + ICON_STRIPE_PX
		var col := _pal("red") if i % 2 == 0 else _pal("white")
		parts.append(Art.fill(col, PackedVector2Array([
			Vector2(x0, ICON_AWNING_TOP), Vector2(x1, ICON_AWNING_TOP),
			Vector2(x1, ICON_AWNING_BOTTOM), Vector2(x0, ICON_AWNING_BOTTOM)])))
	return parts


## The shopkeeper, waving: hair bunches on top, a yellow top, a white apron with a
## pink pocket, green trousers, pink shoes; the raised hand drawn last so it is in
## front of her hair. Customer unit space: feet at (0, 0), y up is negative.
static func shopkeeper_parts() -> Array:
	var top := _pal("yellow")
	var green := _pal("green")
	var pink := _pal("pink")
	var white := _pal("white")
	var parts := [
		Art.fill(green, Art.rrect(Vector2(-0.22, -0.26), 0.28, 0.52, 0.12)),
		Art.fill(green, Art.rrect(Vector2(0.22, -0.26), 0.28, 0.52, 0.12)),
		Art.fill(pink, Art.ellipse(Vector2(-0.25, -0.09), 0.23, 0.11)),
		Art.fill(pink, Art.ellipse(Vector2(0.25, -0.09), 0.23, 0.11)),
		Art.stroke(SKIN, _v([-SHOULDER.x, SHOULDER.y, -0.605, -0.755]), 0.16),
		Art.stroke(top, _v([-SHOULDER.x, SHOULDER.y, -0.52, -0.96]), 0.22),
		Art.fill(SKIN, Art.ellipse(Vector2(-HAND.x, HAND.y), 0.14, 0.14)),
		Art.stroke(SKIN, _v([SHOULDER.x, SHOULDER.y, 0.70, -1.46, 0.72, -1.80]), 0.16),
		Art.stroke(top, _v([SHOULDER.x, SHOULDER.y, 0.57, -1.31]), 0.22),
		Art.fill(top, Art.rrect(Vector2(0.0, -0.88), 1.02, 1.02, 0.36), SHINE),
	]
	parts.append(Art.stroke(white, _v([-0.24, -1.20, -0.32, -1.38]), 0.08))
	parts.append(Art.stroke(white, _v([0.24, -1.20, 0.32, -1.38]), 0.08))
	parts.append_array(_over(white, _union([Art.rrect(Vector2(0.0, -1.02), 0.52, 0.44, 0.10), Art.rrect(Vector2(0.0, -0.66), 0.92, 0.56, 0.16)])))
	parts.append_array(_over(pink, Art.rrect(Vector2(0.0, -0.64), 0.40, 0.26, 0.08)))
	parts.append(Art.fill(Art.HAIR, Art.ellipse(Vector2(-0.40, -2.24), 0.20, 0.20)))
	parts.append(Art.fill(Art.HAIR, Art.ellipse(Vector2(0.40, -2.24), 0.20, 0.20)))
	parts.append(Art.fill(SKIN, Art.ellipse(HEAD, 0.52, 0.50)))
	var fringe := Art.arc(HEAD, 0.58, 190.0, 350.0, 20)
	fringe.append_array(_v([0.36, -2.02, 0.0, -2.12, -0.36, -2.02]))
	parts.append(Art.fill(Art.HAIR, fringe))
	parts.append(Art.fill(CHEEK, Art.ellipse(HEAD + Vector2(-0.33, 0.16), 0.09, 0.07), BARE))
	parts.append(Art.fill(CHEEK, Art.ellipse(HEAD + Vector2(0.33, 0.16), 0.09, 0.07), BARE))
	parts.append(Art.fill(DARK, Art.ellipse(HEAD + Vector2(-0.19, 0.02), 0.065, 0.075), BARE))
	parts.append(Art.fill(DARK, Art.ellipse(HEAD + Vector2(0.19, 0.02), 0.065, 0.075), BARE))
	parts.append(Art.fill(DARK, Art.arc(HEAD + Vector2(0.0, 0.13), 0.17, 0.0, 180.0, 14), BARE))
	parts.append(Art.fill(SKIN, Art.ellipse(Vector2(0.72, -1.95), 0.15, 0.15)))
	return parts
