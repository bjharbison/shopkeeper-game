class_name ScreenFit
extends RefCounted

## Where the 16:9 stage sits on a screen of any shape (docs/specs/M0-9.md).
##
## Pure: no nodes, no viewport. Every view lays itself out in DESIGN units
## (1920x1080); these helpers say where that stage lands so it is centered,
## the background can cover the rest, and a touch is measured across the stage
## rather than across the whole screen.
##
## Two spaces, because Godot uses both:
##   - window pixels: what the device reports (1280x800 on a 16:10 tablet);
##   - canvas units: what nodes and touch positions use under the
##     project's canvas_items / expand stretch (1920x1200 on that tablet).
## The stage is 1920x1080 canvas units on every screen.

const DESIGN := Vector2(1920, 1080)


## The stage in window pixels: scaled to fit, centered.
static func stage_in_window(window_px: Vector2) -> Rect2:
	if window_px.x <= 0.0 or window_px.y <= 0.0:
		return Rect2(Vector2.ZERO, DESIGN)
	var scale := minf(window_px.x / DESIGN.x, window_px.y / DESIGN.y)
	var size := DESIGN * scale
	return Rect2((window_px - size) * 0.5, size)


## The stage in canvas units, given the visible canvas size; never at a
## negative position.
static func stage_in_canvas(visible: Vector2) -> Rect2:
	var pos := Vector2(maxf(0.0, (visible.x - DESIGN.x) * 0.5), maxf(0.0, (visible.y - DESIGN.y) * 0.5))
	return Rect2(pos, DESIGN)


## The visible canvas size for a window, as canvas_items / expand produces it.
static func visible_for_window(window_px: Vector2) -> Vector2:
	if window_px.x <= 0.0 or window_px.y <= 0.0:
		return DESIGN
	var scale := minf(window_px.x / DESIGN.x, window_px.y / DESIGN.y)
	return window_px / scale


## The uniform scale that makes a picture cover the whole visible area.
static func cover_scale(texture_size: Vector2, visible: Vector2) -> float:
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return 1.0
	return maxf(visible.x / texture_size.x, visible.y / texture_size.y)
