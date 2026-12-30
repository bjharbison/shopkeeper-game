class_name ActivityLayout
extends RefCounted

## Where an activity that is not serving puts its places and its one thing
## (docs/specs/M3-4.md). Pure geometry in stage units (0..1 of the 16:9 stage),
## so it is the same on every screen. It does not follow drop_zone_size.

const BINS := Rect2(0.30, 0.09, 0.68, 0.47)
const THING := Vector2(0.66, 0.76)
const CRATE := Vector2(0.44, 0.71)


## n equal columns of BINS, left to right (n clamped to 2..3).
static func bin_rects(n: int) -> Array:
	var k := clampi(n, 2, 3)
	var w := BINS.size.x / float(k)
	var out: Array = []
	for i in k:
		out.append(Rect2(BINS.position.x + w * float(i), BINS.position.y, w, BINS.size.y))
	return out


## How many places fit when none may be narrower than hit_box_size: 3, 2 or 0.
static func max_bins(hit_box_size: float) -> int:
	if BINS.size.x / 3.0 >= hit_box_size - 0.0001:
		return 3
	if BINS.size.x / 2.0 >= hit_box_size - 0.0001:
		return 2
	return 0
