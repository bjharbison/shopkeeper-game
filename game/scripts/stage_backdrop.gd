class_name StageBackdrop
extends RefCounted

## The background behind a stage-sized scene: a flat fill and a picture that
## together cover the whole visible area, not just the 16:9 stage
## (docs/specs/M0-9.md).
## View code only; the rules never see it.
##
## A scene keeps the two nodes this makes and calls fit() whenever the visible
## size changes, after moving itself to the stage's position.

const FILL_COLOR := Color(0.76, 0.66, 0.53)   # the placeholder tone, for a missing picture


## Adds the fill, the picture and its two edge strips to `scene`; returns them
## as [fill, picture]. `behind` puts them behind the scene's own _draw().
static func build(scene: Node2D, texture: Texture2D, behind: bool) -> Array:
	var fill := ColorRect.new()
	fill.name = "BackdropFill"
	fill.color = FILL_COLOR
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.show_behind_parent = behind
	fill.size = ScreenFit.DESIGN
	scene.add_child(fill)
	var bg := Sprite2D.new()
	bg.name = "Backdrop"
	bg.centered = false
	bg.show_behind_parent = behind
	if texture != null:
		bg.texture = texture
	scene.add_child(bg)
	for edge_name in ["BackdropEdgeA", "BackdropEdgeB"]:
		var e := Sprite2D.new()
		e.name = edge_name
		e.centered = false
		e.show_behind_parent = behind
		e.region_enabled = true
		e.visible = false
		e.texture = texture
		bg.add_child(e)
	return [fill, bg]


## Size the fill and the picture to the visible area. Positions are local to a
## scene that already sits at `stage_pos`.
##
## The picture is painted for the stage (its shelf boards sit where the items
## hang), so it stays at stage scale and lines up with the stage. The extra
## bands a 16:10 or 4:3 screen shows above and below (or a 21:9 one left and
## right) are filled by stretching the picture's own outermost row or column,
## so its colors run to every edge. (The spec's cover scale was tried first and
## moved the boards away from the items on 4:3; docs/specs/M0-9.md, "Corrections".)
static func fit(fill: ColorRect, bg: Sprite2D, visible: Vector2, stage_pos: Vector2) -> void:
	if fill != null:
		fill.position = -stage_pos
		fill.size = visible
	if bg == null or bg.texture == null:
		return
	var tex := bg.texture.get_size()
	var s := ScreenFit.cover_scale(tex, ScreenFit.DESIGN)   # fill the stage itself
	bg.scale = Vector2(s, s)
	bg.position = ScreenFit.DESIGN * 0.5 - tex * s * 0.5
	var a: Sprite2D = bg.get_node_or_null("BackdropEdgeA")
	var b: Sprite2D = bg.get_node_or_null("BackdropEdgeB")
	if a == null or b == null:
		return
	# The picture's rect in scene units, and the screen's.
	var pic := Rect2(bg.position, tex * s)
	var screen := Rect2(-stage_pos, visible)
	var top := pic.position.y - screen.position.y
	var bottom := screen.end.y - pic.end.y
	var left := pic.position.x - screen.position.x
	var right := screen.end.x - pic.end.x
	a.visible = false
	b.visible = false
	# Edge sprites are children of bg, so their units are picture pixels.
	if top > 0.5 or bottom > 0.5:
		a.region_rect = Rect2(0, 0, tex.x, 1)
		a.position = Vector2(0, -top / s)
		a.scale = Vector2(1, top / s)
		a.visible = top > 0.5
		b.region_rect = Rect2(0, tex.y - 1, tex.x, 1)
		b.position = Vector2(0, tex.y)
		b.scale = Vector2(1, bottom / s)
		b.visible = bottom > 0.5
	elif left > 0.5 or right > 0.5:
		a.region_rect = Rect2(0, 0, 1, tex.y)
		a.position = Vector2(-left / s, 0)
		a.scale = Vector2(left / s, 1)
		a.visible = left > 0.5
		b.region_rect = Rect2(tex.x - 1, 0, 1, tex.y)
		b.position = Vector2(tex.x, 0)
		b.scale = Vector2(right / s, 1)
		b.visible = right > 0.5
