class_name OrderBubble
extends Node2D

## The speech bubble over the customer: a picture of what was asked for, so the
## game is playable with the sound off and nothing needs reading. A view only:
## it draws a Prompt and knows no rules. Drawn in code (no asset); the pictures
## inside are the usual `item_<id>` sprites, fetched by slug.
##
## Local coordinates: the origin is the middle of the body, so pop-in and pulse
## scale around the bubble's own center.

const FILL := Color(1, 1, 1, 0.96)
const OUTLINE := Style.OUTLINE
const OUTLINE_PX := 6.0
const CORNER_PX := 48.0
const INSET_PX := 40.0            ## picture area = body inset by this much
const PICTURE_PX := 210.0         ## height of one picture when it is alone
const TAIL_HALF_WIDTH_PX := 34.0
const PULSE_PEAK := 1.12
const _CORNER_STEPS := 8
## A copy still to be handed over (docs/specs/M3-2.md): drawn pale until it comes.
const PALE_ALPHA := 0.35
## A picture that is not the one asked for (the other sizes, docs/specs/M3-3.md).
const FADED_ALPHA := 0.3
const BOUNCE_FROM := 1.25
const BOUNCE_SECONDS := 0.2
## With six to ten pictures each is at most this share of the gap between two centres.
const MANY_GAP_SHARE := 0.9
## The bubble floats on one soft blob (docs/STYLE_GUIDE.md §5): its middle this far
## right and below the body's middle, this much bigger than the body on each side.
const SHADOW_OFFSET := Vector2(10, 28)
const SHADOW_GROW := Vector2(60, 50)
const SHADOW_STRENGTH := 1.0

var _size := Vector2(440, 300)
var _tail_tip := Vector2(0, 190)
var _slugs: Array = []
var _pictures: Array[Sprite2D] = []
var _fill: Array[bool] = []        ## per picture: it is a copy that fills in
var _full: Array[bool] = []        ## per picture: drawn at full strength because handed over
var _base_scale: Array[Vector2] = []
var _px: Array[float] = []          ## per picture: its drawn height
var _tween: Tween = null
var _pulses := 0
var _shadow: Sprite2D = null


## Body size and where the tail points (local coordinates, origin = body center).
func setup(size_px: Vector2, tail_tip_px: Vector2) -> void:
	_size = Vector2(maxf(size_px.x, CORNER_PX * 2.0), maxf(size_px.y, CORNER_PX * 2.0))
	_tail_tip = tail_tip_px
	_place_shadow()
	queue_redraw()


func body_size() -> Vector2:
	return _size


## Height in pixels of the largest picture as drawn now (0 when none).
func picture_height() -> float:
	var h := 0.0
	for v in _px:
		h = maxf(h, v)
	return h


## Draw this prompt and pop in. An empty prompt hides the bubble. Pictures
## already handed over ("got") are drawn full; nothing bounces.
func show_prompt(p: Prompt) -> void:
	if not _draw_prompt(p):
		visible = false
		return
	_place_shadow()
	_shadow.visible = true
	visible = true
	_kill_tween()
	scale = Vector2.ONE
	if _can_animate():
		scale = Vector2(0.6, 0.6)
		_tween = create_tween()
		_tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The same order, drawn again with no pop-in: a picture newly handed over turns
## full and bounces once (docs/specs/M3-2.md).
func update_prompt(p: Prompt) -> void:
	var was := _full.duplicate()
	if not _draw_prompt(p):
		return
	for i in _pictures.size():
		if _full[i] and (i >= was.size() or not was[i]):
			_bounce(i)


## The last hand-over: every copy still pale turns full and bounces.
func fill_all() -> void:
	for i in _pictures.size():
		if _fill[i] and not _full[i]:
			_full[i] = true
			_pictures[i].modulate.a = 1.0
			_bounce(i)


## The prompt drawn has copies that fill in (false for a plain order and when cleared).
func fills() -> bool:
	return visible and _fill.has(true)


## Pictures drawn at full strength because they were handed over.
func shown_got() -> int:
	var n := 0
	for i in _full.size():
		if _fill[i] and _full[i]:
			n += 1
	return n


## Builds the pictures of p; false (and nothing drawn) when p is empty. Where
## each sits and how big comes from BubbleLayout.place (docs/specs/M3-3.md).
func _draw_prompt(p: Prompt) -> bool:
	_clear_pictures()
	if p == null or p.is_empty():
		return false
	var entries: Array = p.pictures
	var placed := BubbleLayout.place(entries)
	var area := Rect2(-_size * 0.5 + Vector2(INSET_PX, INSET_PX), _size - Vector2(INSET_PX, INSET_PX) * 2.0)
	var base := minf(PICTURE_PX, minf(area.size.x, area.size.y))
	var many := entries.size() == 1 and placed.size() >= 6
	# Several entries: when the largest would be wider than 0.9 of a column, all
	# are made smaller by the same factor, so the sizes keep their ratio.
	var shrink := 1.0
	if entries.size() > 1 and not placed.is_empty():
		var largest := 0.0
		for d in placed:
			largest = maxf(largest, base * float(d["size"]))
		var column := area.size.x / float(mini(entries.size(), 3))
		if largest > MANY_GAP_SHARE * column:
			shrink = MANY_GAP_SHARE * column / largest
	for d in placed:
		var e: Dictionary = entries[int(d["entry"])]
		var fills_in := bool(e.get("fill", false))
		var faded := bool(e.get("faded", false))
		var got := int(e.get("got", 0))
		var full := fills_in and not faded and int(d["index"]) < got
		var px := base * float(d["size"]) * shrink
		if many:
			px = minf(px, MANY_GAP_SHARE * 0.2 * area.size.x)
		var spr := Sprite2D.new()
		var slug := str(e.get("sprite", ""))
		var tex := AssetLibrary.texture(slug)
		spr.texture = tex
		if tex != null and tex.get_height() > 0:
			var sc := px / float(maxi(tex.get_width(), tex.get_height()))
			spr.scale = Vector2(sc, sc)
		spr.position = area.position + (d["center"] as Vector2) * area.size
		_slugs.append(slug)
		_fill.append(fills_in and not faded)
		_full.append(full)
		_px.append(px)
		_base_scale.append(spr.scale)
		if faded:
			spr.modulate.a = FADED_ALPHA
		elif fills_in and not full:
			spr.modulate.a = PALE_ALPHA
		add_child(spr)
		_pictures.append(spr)
	return true


## [{ "sprite", "alpha", "size" (drawn height, px) }] in drawing order (tests).
func shown_pictures() -> Array:
	var out: Array = []
	for i in _pictures.size():
		var spr := _pictures[i]
		var h := _px[i]
		if spr.texture != null:
			h = spr.texture.get_height() * spr.scale.y
		out.append({"sprite": _slugs[i], "alpha": spr.modulate.a, "size": h})
	return out


func _bounce(i: int) -> void:
	if i < 0 or i >= _pictures.size() or not _can_animate():
		return
	var spr := _pictures[i]
	spr.scale = _base_scale[i] * BOUNCE_FROM
	var t := spr.create_tween()
	t.tween_property(spr, "scale", _base_scale[i], BOUNCE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## "Look here": a quick swell and back. Restarts if already pulsing.
func pulse() -> void:
	if not visible:
		return
	_pulses += 1
	_kill_tween()
	scale = Vector2.ONE
	if _can_animate():
		_tween = create_tween()
		_tween.tween_property(self, "scale", Vector2(PULSE_PEAK, PULSE_PEAK), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Hold the bubble at the top of its pulse (dev fixtures, for looking at).
func hold_at_peak() -> void:
	_kill_tween()
	scale = Vector2(PULSE_PEAK, PULSE_PEAK)


## Hidden, with nothing in it (during the celebration).
func clear() -> void:
	_kill_tween()
	_clear_pictures()
	scale = Vector2.ONE
	if _shadow != null:
		_shadow.visible = false
	visible = false


## Sprite slugs currently drawn, with repeats (tests).
func shown_sprites() -> Array:
	return _slugs.duplicate()


## The soft blob it floats on (tests).
func shadow() -> Sprite2D:
	return _shadow


## How many times it has pulsed (tests).
func pulse_count() -> int:
	return _pulses


func _clear_pictures() -> void:
	for spr in _pictures:
		remove_child(spr)
		spr.queue_free()
	_pictures.clear()
	_slugs.clear()
	_fill.clear()
	_full.clear()
	_base_scale.clear()
	_px.clear()


# Made the first time it is needed and kept as child 0; pictures never shadow.
func _place_shadow() -> void:
	if _shadow == null:
		_shadow = SoftBlob.make_shadow()
		_shadow.show_behind_parent = true
		add_child(_shadow)
		move_child(_shadow, 0)
	SoftBlob.place(_shadow, SHADOW_OFFSET, _size * 0.5 + SHADOW_GROW, SHADOW_STRENGTH)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


# Still pictures (frozen clock) and a bubble outside the tree show the end state.
func _can_animate() -> bool:
	return is_inside_tree() and not ViewClock.is_frozen()


func _draw() -> void:
	var pts := _outline_points()
	draw_colored_polygon(pts, FILL)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, OUTLINE, OUTLINE_PX, true)


# One closed outline, clockwise from the top-left corner: a rounded rectangle
# with the tail let into its bottom edge, so the fill and the line have no seam.
func _outline_points() -> PackedVector2Array:
	var h := _size * 0.5
	var r := minf(CORNER_PX, minf(h.x, h.y))
	var pts := PackedVector2Array()
	_arc(pts, Vector2(-h.x + r, -h.y + r), r, PI, PI * 1.5)       # top-left
	_arc(pts, Vector2(h.x - r, -h.y + r), r, PI * 1.5, TAU)        # top-right
	_arc(pts, Vector2(h.x - r, h.y - r), r, 0.0, PI * 0.5)         # bottom-right
	# The tail: along the bottom edge, right to left.
	var limit := maxf(0.0, h.x - r - TAIL_HALF_WIDTH_PX)
	var root_x := clampf(_tail_tip.x, -limit, limit)
	if _tail_tip.y > h.y:
		pts.append(Vector2(root_x + TAIL_HALF_WIDTH_PX, h.y))
		pts.append(_tail_tip)
		pts.append(Vector2(root_x - TAIL_HALF_WIDTH_PX, h.y))
	_arc(pts, Vector2(-h.x + r, h.y - r), r, PI * 0.5, PI)         # bottom-left
	return pts


func _arc(pts: PackedVector2Array, center: Vector2, r: float, from: float, to: float) -> void:
	for i in _CORNER_STEPS + 1:
		var a := lerpf(from, to, float(i) / float(_CORNER_STEPS))
		pts.append(center + Vector2(cos(a), sin(a)) * r)
