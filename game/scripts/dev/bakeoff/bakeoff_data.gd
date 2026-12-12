extends RefCounted

## Art bake-off (backlog M1-1): the ONE scene description all three style
## fixtures draw. Pure data and maths, no nodes, so the three pictures differ in
## style and nothing else: same shelf, same six items in the same slots, same
## customer asking for the same thing, same motion frames.
##
## Dev-only. Nothing in the playable game loads this folder.

const ZonesCls := preload("res://scripts/zones.gd")

const DESIGN := Vector2(1920, 1080)

## Shelf contents, slot 0..5, read left to right, top row first.
const ITEMS: PackedStringArray = ["apple", "bread", "teddy", "balloon", "flower", "fish"]
## What the customer is asking for. Slug `item_apple`, line `order_apple`.
const ORDER_ITEM := "apple"
const CUSTOMER_NO := 1

## Frames: 0 is the still picture; 1..4 the customer's bounce while asking;
## 5..8 the item being picked up, carried and handed over.
const FRAME_COUNT := 9
const HERO_FRAME := 0

## Stage geometry in 0..1, the same numbers the game's views use.
const CUSTOMER_FEET := Vector2(0.165, 0.86)   ## where the customer stands (middle of the strip)
const CUSTOMER_HANDS := Vector2(0.165, 0.68)  ## where a delivered item ends up
const ITEM_SIZE := 0.094                      ## drawn item height as a fraction of stage WIDTH (180 px at 1920)
const CUSTOMER_HEIGHT := 0.46                 ## drawn customer height as a fraction of stage HEIGHT

var zones


func _init() -> void:
	# The shipped defaults: six items, hit box 0.22, drop zone 0.33.
	zones = ZonesCls.new(ITEMS.size(), 0.22, 0.33)


func order_slot() -> int:
	return ITEMS.find(ORDER_ITEM)


## Centre of slot i in 0..1 stage space (straight from Zones).
func slot_center(i: int) -> Vector2:
	return zones.slot_center(i)


## The pose every style must draw for a frame. All positions are 0..1 stage
## space; `squash` multiplies the customer's width and height about the feet;
## `lift` is how far the feet are off the floor as a fraction of stage height.
func pose(frame: int) -> Dictionary:
	var f := clampi(frame, 0, FRAME_COUNT - 1)
	var p := {
		"frame": f,
		"squash": Vector2.ONE,
		"lift": 0.0,
		"happy": false,
		"held": false,
		"held_at": slot_center(order_slot()),
		"held_scale": 1.0,
		"bubble": true,
	}
	match f:
		1:  # anticipation: wider and shorter
			p["squash"] = Vector2(1.10, 0.90)
		2:  # take-off: taller and thinner
			p["squash"] = Vector2(0.92, 1.09)
			p["lift"] = 0.025
		3:  # top of the hop
			p["lift"] = 0.045
		4:  # landing
			p["squash"] = Vector2(1.07, 0.93)
		5:  # picked up: pops a little bigger, lifted off the board
			p["held"] = true
			p["held_at"] = slot_center(order_slot()) + Vector2(0.0, -0.03)
			p["held_scale"] = 1.18
		6, 7:  # carried toward the customer
			p["held"] = true
			var k := 0.45 if f == 6 else 0.82
			p["held_at"] = _carry(k)
			p["held_scale"] = 1.18
		8:  # handed over: the bubble is gone, the customer is delighted
			p["held"] = true
			p["held_at"] = CUSTOMER_HANDS
			p["held_scale"] = 1.0
			p["happy"] = true
			p["bubble"] = false
			p["squash"] = Vector2(0.94, 1.07)
			p["lift"] = 0.03
	return p


## A gentle arc from the shelf slot to the customer's hands.
func _carry(k: float) -> Vector2:
	var a: Vector2 = slot_center(order_slot()) + Vector2(0.0, -0.03)
	var b := CUSTOMER_HANDS
	var pos := a.lerp(b, k)
	pos.y -= sin(k * PI) * 0.05
	return pos
