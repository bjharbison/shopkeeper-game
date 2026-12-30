class_name BinView
extends Node2D

## One place of an activity (docs/specs/M3-4.md): its picture (a shelf), its
## picture tag across the top, and the things put there so far, drawn small.
## View only. It has no _process: shop.gd tells it its look every frame
## (set_look) and nothing else writes its scale, rotation or modulate.

const HELD_PX := 84.0
const HELD_SHOWN := 4
const TAG_SHARE := 0.6            ## the tag's width, as a share of the picture's
const TAG_PX := 150.0             ## and its height
const TAG_CORNER_PX := 28.0
const TAG_PICTURE_PX := 120.0     ## one picture alone on a tag
const TAG_FADED_ALPHA := 0.3
const FRAME_GROW_PX := 16.0       ## the hint's frame, larger than the picture on every side
const FRAME_CORNER_PX := 36.0
const BOARD_SHARE := 0.645        ## where the things stand, down the drawn picture (the shelf's board)
const OVER_SCALE := 1.05
const BACK_SCALE := 0.85
const BACK_ALPHA := 0.4
const DIM_ALPHA := 0.55
const WIGGLE_RAD := 0.05
const WIGGLE_HZ := 3.0
const HOP_PX := 24.0              ## as shop.gd's HOP_PX

var _home := Vector2.ZERO
var _pic := Rect2()               ## the picture as drawn, local to this node
var _shelf: Sprite2D
var _tag: Panel = null
var _labels: Array = []           ## the tag's pictures (Sprite2D)
var _label_slugs: Array = []
var _held: Array = []             ## Sprite2D, the things put here (at most HELD_SHOWN)
var _held_total := 0
var _held_root: Node2D
var _glow := 0
var _wiggle := false
var _dim := false
var _back := false
var _back_amount := 0.0
var _over := false
var _hop := 0.0
var _hop_tween: Tween = null


func setup(rect_px: Rect2, sprite: String, label: Array) -> void:
	_home = rect_px.get_center()
	position = _home
	_shelf = Sprite2D.new()
	var tex := AssetLibrary.texture(sprite)
	var side := Vector2(rect_px.size.x, rect_px.size.y)
	if tex != null and tex.get_width() > 0 and tex.get_height() > 0:
		_shelf.texture = tex
		var k := minf(rect_px.size.x / float(tex.get_width()), rect_px.size.y / float(tex.get_height()))
		_shelf.scale = Vector2(k, k)
		side = Vector2(tex.get_width(), tex.get_height()) * k
	_pic = Rect2(-side * 0.5, side)
	add_child(_shelf)
	_held_root = Node2D.new()
	add_child(_held_root)
	if not label.is_empty():
		_build_tag(label)
	queue_redraw()


func _build_tag(label: Array) -> void:
	var size := Vector2(_pic.size.x * TAG_SHARE, TAG_PX)
	_tag = Panel.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.position = Vector2(-size.x * 0.5, _pic.position.y)
	_tag.size = size
	var box := StyleBoxFlat.new()
	box.bg_color = OrderBubble.FILL
	box.border_color = OrderBubble.OUTLINE
	box.set_border_width_all(int(OrderBubble.OUTLINE_PX))
	box.set_corner_radius_all(int(TAG_CORNER_PX))
	_tag.add_theme_stylebox_override("panel", box)
	add_child(_tag)
	var inset := 14.0
	var area := Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0)
	for d in BubbleLayout.place(label):
		var e: Dictionary = label[int(d["entry"])]
		var slug := str(e.get("sprite", ""))
		var t := AssetLibrary.texture(slug)
		var spr := Sprite2D.new()
		var px := TAG_PICTURE_PX * float(d["size"])
		if t != null and t.get_height() > 0:
			spr.texture = t
			var k := px / float(t.get_height())
			spr.scale = Vector2(k, k)
		spr.position = area.position + (d["center"] as Vector2) * area.size
		if bool(e.get("faded", false)):
			spr.modulate.a = TAG_FADED_ALPHA
		_tag.add_child(spr)
		_labels.append(spr)
		_label_slugs.append(slug)


## [{ sprite, scale }]: small pictures (HELD_PX * scale high, feet on one line)
## in a row on the shelf's board, at most four shown, the newest last.
func set_holds(entries: Array) -> void:
	for s in _held:
		_held_root.remove_child(s)
		(s as Node).queue_free()
	_held.clear()
	_held_total = entries.size()
	var first := maxi(0, entries.size() - HELD_SHOWN)
	for i in range(first, entries.size()):
		var e: Dictionary = entries[i]
		var sc := float(e.get("scale", 1.0))
		var spr := Sprite2D.new()
		var t := AssetLibrary.texture(str(e.get("sprite", "")))
		if t != null and t.get_height() > 0:
			spr.texture = t
			var k := HELD_PX * sc / float(t.get_height())
			spr.scale = Vector2(k, k)
		spr.position = _held_local(i - first, sc)
		_held_root.add_child(spr)
		_held.append(spr)


## Stage pixels: where the next thing put here will rest (the flight ends there).
## `scale` is that thing's own scale: a small one stands lower, on the same line.
func hold_pos(scale_of_thing: float = 1.0) -> Vector2:
	return _home + _held_local(mini(_held_total, HELD_SHOWN - 1), scale_of_thing)


func _held_local(index: int, sc: float) -> Vector2:
	var row := minf(_pic.size.x * 0.80, HELD_PX * 1.06 * float(HELD_SHOWN))
	var x := -row * 0.5 + row * (float(index) + 0.5) / float(HELD_SHOWN)
	var feet := _pic.position.y + _pic.size.y * BOARD_SHARE
	return Vector2(x, feet - HELD_PX * sc * 0.5)


## Up HOP_PX and back, as the customer's hop; nothing when frozen.
func hop() -> void:
	if ViewClock.is_frozen() or not is_inside_tree():
		return
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
	_hop = 0.0
	_hop_tween = create_tween()
	_hop_tween.tween_method(_set_hop, 0.0, HOP_PX, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_method(_set_hop, HOP_PX, 0.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _set_hop(v: float) -> void:
	_hop = v
	position = _home - Vector2(0, _hop)


## TurnHelp.shown's dictionary; applied at once. `back` is how far the step
## back has come (0..1) for a place that is not the right one.
func set_look(look: Dictionary, is_right: bool, back: float = 1.0) -> void:
	var glow := int(look.get("glow", 0)) if is_right else 0
	if glow != _glow:
		_glow = glow
		queue_redraw()
	_wiggle = is_right and bool(look.get("wiggle", false))
	_dim = not is_right and bool(look.get("dim_others", false))
	_back = not is_right and bool(look.get("block_others", false))
	_back_amount = clampf(back, 0.0, 1.0) if _back else 0.0
	_apply()


func set_over(on: bool) -> void:
	if on == _over:
		return
	_over = on
	_apply()


func _apply() -> void:
	position = _home - Vector2(0, _hop)
	rotation = WIGGLE_RAD * cos(TAU * WIGGLE_HZ * ViewClock.now()) if _wiggle else 0.0
	var s := lerpf(1.0, BACK_SCALE, _back_amount) * (OVER_SCALE if _over else 1.0)
	scale = Vector2(s, s)
	var a := 1.0
	if _back:
		a = lerpf(1.0, BACK_ALPHA, _back_amount)
	elif _dim:
		a = DIM_ALPHA
	modulate = Color(1, 1, 1, a)


## The picture as drawn, in stage pixels at rest (tests: it lies inside its column).
func picture_rect() -> Rect2:
	return Rect2(_home + _pic.position, _pic.size)


func label_sprites() -> Array:
	return _label_slugs.duplicate()


func held_count() -> int:
	return _held_total


func look() -> Dictionary:
	return {"glow": _glow, "wiggle": _wiggle, "dim": _dim, "back": _back, "over": _over}


## The hint: a yellow frame round the place, under the picture.
func _draw() -> void:
	if _glow <= 0:
		return
	var r := _pic.grow(FRAME_GROW_PX)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Style.HINT_HALO, Style.HINT_HALO_STRONG if _glow >= 2 else Style.HINT_HALO_SOFT)
	box.set_corner_radius_all(int(FRAME_CORNER_PX))
	draw_style_box(box, r)
