class_name Palette
extends RefCounted

## The ten learning colours, by the names the game says aloud
## (docs/STYLE_GUIDE.md §2, docs/LEARNING.md §2). A thing whose data says
## `color: "red"` is filled with exactly this red; a test checks every picture.
## Rules only: no nodes, no pictures.

const COLORS := {
	"red": Color("e5342f"),
	"blue": Color("3885f2"),
	"yellow": Color("f7ce3a"),
	"green": Color("4daf4a"),
	"orange": Color("f58a1f"),
	"purple": Color("8e56c2"),
	"pink": Color("f58fb0"),
	"brown": Color("a8703f"),
	"black": Color("2a2224"),
	"white": Color("f7f3ea"),
}


## White for a name that is not in the palette.
static func color(name: String) -> Color:
	return COLORS.get(name, Color.WHITE)


## The name of the palette colour closest to `c` (plain RGB distance).
static func nearest_name(c: Color) -> String:
	var best := ""
	var best_d := INF
	for n in COLORS:
		var k: Color = COLORS[n]
		var d := Vector3(c.r - k.r, c.g - k.g, c.b - k.b).length_squared()
		if d < best_d:
			best_d = d
			best = n
	return best
