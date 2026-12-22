class_name ShelfBoards
extends Node2D

## The shelf boards under each row of things and the counter in front
## (docs/specs/M2-4b.md, style B from docs/STYLE_GUIDE.md). View only: it reads
## where the rows are from Zones and paints them in the shop's colour. The
## boards are drawn by the scene, not painted into the background, because the
## shelf moves with the knobs (items_on_shelf, drop_zone_size).
##
## Drawn above the background and below the things, in stage pixels.

const BOARD_BELOW_PX := 100.0   ## a board's top edge sits this far below its row's slot centres
const BOARD_PX := 28.0          ## the front edge's thickness
const BLEED := 400.0            ## the counter front runs past the stage bottom, for tall screens

var _zones: Zones
var _board := Color(0.79, 0.55, 0.29)
var _design := Vector2(1920, 1080)


func setup(zones: Zones, board: Color, design: Vector2) -> void:
	_zones = zones
	_board = board
	_design = design
	queue_redraw()


## Shelf boards (one per row, the 28 px front edge) then the counter, in design
## pixels. For tests and for the layout check in the run log.
func board_rects() -> Array:
	var out: Array = []
	if _zones == null:
		return out
	var span := _zones.shelf_span()
	var x0 := (span.x - 0.01) * _design.x
	var x1 := span.y * _design.x
	for y in _zones.row_ys():
		out.append(Rect2(x0, y * _design.y + BOARD_BELOW_PX, x1 - x0, BOARD_PX))
	var c := _zones.counter_rect()
	out.append(Rect2(c.position * _design, c.size * _design))
	return out


func _draw() -> void:
	if _zones == null:
		return
	var rects := board_rects()
	var wood := _board.darkened(0.35)
	for i in rects.size() - 1:
		_draw_board(rects[i], wood)
	_draw_counter(rects[rects.size() - 1])


func _draw_board(r: Rect2, wood: Color) -> void:
	var x0 := r.position.x
	var x1 := r.end.x
	var top := r.position.y
	# The shadow the board throws on the wall under it.
	_vgrad(Rect2(x0 - 6.0, r.end.y, x1 - x0 + 12.0, 40.0), Color(0.35, 0.20, 0.12, 0.32), Color(0.35, 0.20, 0.12, 0.0))
	# The top face things stand on, then the front edge, then the line of light between.
	var face := PackedVector2Array([Vector2(x0 + 14.0, top - 14.0), Vector2(x1 - 14.0, top - 14.0),
		Vector2(x1 + 6.0, top + 6.0), Vector2(x0 - 6.0, top + 6.0)])
	draw_colored_polygon(face, Style.lit(wood).lightened(0.15))
	_vgrad(Rect2(x0 - 6.0, top + 6.0, x1 - x0 + 12.0, r.end.y - top - 6.0), Style.lit(wood), Style.shaded(wood))
	draw_rect(Rect2(x0 - 6.0, top + 5.0, x1 - x0 + 12.0, 3.0), Color(1.0, 0.90, 0.70, 0.8))


func _draw_counter(r: Rect2) -> void:
	var x0 := r.position.x
	var x1 := r.end.x
	var top := r.position.y
	var bottom := _design.y + BLEED
	# The front, with panel lines, from under the lip to below the screen.
	_vgrad(Rect2(x0 - 26.0, top + 26.0, x1 - x0 + 52.0, bottom - top - 26.0), Color("#C76642"), Color("#94452F"))
	var px := x0 + 120.0
	while px < x1:
		draw_rect(Rect2(px, top + 48.0, 4.0, bottom - top - 48.0), Color(0.35, 0.14, 0.10, 0.22))
		px += 190.0
	# The top you could put things on, outlined.
	var face := PackedVector2Array([Vector2(x0 + 6.0, top - 22.0), Vector2(x1 - 6.0, top - 22.0),
		Vector2(x1 + 26.0, top + 26.0), Vector2(x0 - 26.0, top + 26.0)])
	var ring := face.duplicate()
	ring.append(face[0])
	draw_polyline(ring, Style.OUTLINE, 8.0)
	for v in face:
		draw_circle(v, 4.0, Style.OUTLINE)
	draw_polygon(face, PackedColorArray([Color("#FCC780"), Color("#FCC780"), Color("#EDA161"), Color("#EDA161")]))
	# The lip, and its soft shadow on the front.
	_vgrad(Rect2(x0 - 26.0, top + 26.0, x1 - x0 + 52.0, 22.0), Color("#E68F57"), Color("#BD6640"))
	_vgrad(Rect2(x0 - 20.0, top + 48.0, x1 - x0 + 40.0, 30.0), Color(0.30, 0.12, 0.10, 0.35), Color(0.30, 0.12, 0.10, 0.0))


func _vgrad(r: Rect2, top: Color, bottom: Color) -> void:
	if r.size.y <= 0.0 or r.size.x <= 0.0:
		return
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))
