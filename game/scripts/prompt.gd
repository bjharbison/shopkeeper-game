class_name Prompt
extends RefCounted

## What is being asked, as plain data: the line to speak and the pictures that
## say the same thing. The view draws it (order_bubble.gd), audio speaks it
## (audio.gd, by slug). Nothing is ever said that is not also shown.
## No nodes, no textures: sprites are named by slug.

var line_slug: String = ""      ## "order_apple"
var pictures: Array = []        ## Array[Dictionary]: { "sprite": "item_apple", "count": 1 }
                                ## and optionally (M3-2) "got": int (0), "scale": float (1.0),
                                ## "faded": bool (false), "fill": bool (copies start pale), "want": int
var speaker: int = 0            ## customer number; 0 = nobody


## One thing, once: today's plain order.
static func single(p_line_slug: String, sprite: String, p_speaker: int) -> Prompt:
	var p := Prompt.new()
	p.line_slug = p_line_slug
	p.pictures = [{"sprite": sprite, "count": 1}]
	p.speaker = p_speaker
	return p


## How many things are pictured in all (the sum of the counts).
func total_count() -> int:
	var n := 0
	for pic in pictures:
		n += maxi(0, int((pic as Dictionary).get("count", 1)))
	return n


func is_empty() -> bool:
	return pictures.is_empty()
