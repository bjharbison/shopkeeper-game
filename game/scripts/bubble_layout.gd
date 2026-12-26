class_name BubbleLayout
extends RefCounted

## Where the pictures sit inside the order bubble. Pure geometry in bubble-local
## units: the picture area is the unit square (0..1, 0..1). The patterns are the
## ones a child knows from dice, so "three" always looks like the same three.

const _SCALES := [1.0, 0.62, 0.55, 0.48, 0.42]
const _MAX := 10
const _MANY_SCALE := 0.30         ## six to ten pictures (docs/specs/M3-2.md)


## 1: center. 2: left and right. 3: one above two. 4: two by two. 5: dice five.
## 6..10: two rows of five places (y 0.3 and 0.7), the top row filled first.
## Below one: empty. Above ten: the ten pattern.
static func picture_centers(count: int) -> PackedVector2Array:
	var n := clampi(count, 0, _MAX)
	if n >= 6:
		var many := PackedVector2Array()
		for i in n:
			many.append(Vector2(0.1 + 0.2 * float(i % 5), 0.3 if i < 5 else 0.7))
		return many
	match n:
		1:
			return PackedVector2Array([Vector2(0.5, 0.5)])
		2:
			return PackedVector2Array([Vector2(0.25, 0.5), Vector2(0.75, 0.5)])
		3:
			return PackedVector2Array([Vector2(0.5, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)])
		4:
			return PackedVector2Array([Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)])
		5:
			return PackedVector2Array([Vector2(0.2, 0.2), Vector2(0.8, 0.2), Vector2(0.5, 0.5), Vector2(0.2, 0.8), Vector2(0.8, 0.8)])
	return PackedVector2Array()


## How big each picture is drawn, as a share of the one-picture size.
static func picture_scale(count: int) -> float:
	if count < 1:
		return 0.0
	if count >= 6:
		return _MANY_SCALE
	return _SCALES[count - 1]
