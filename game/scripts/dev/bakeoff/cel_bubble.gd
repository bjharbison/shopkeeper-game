extends Node2D

## Art bake-off (M1-1), style A: the order bubble drawn flat over the 3D room,
## with an inked 2D picture of the item (the "icon" PNG of the style-A contract).

const Art := preload("res://scripts/dev/bakeoff/bakeoff_art.gd")
const DESIGN := Vector2(1920, 1080)

var data


func _draw() -> void:
	if data == null:
		return
	var strip: float = data.zones.drop_zone_size * DESIGN.x
	var body := Rect2(strip * 0.5 - 220.0, 60.0, 440.0, 300.0)
	var head_top: Vector2 = data.CUSTOMER_FEET * DESIGN - Vector2(-70.0, data.CUSTOMER_HEIGHT * DESIGN.y + 14.0)
	Art.paint_bubble(self, body, head_top, Art.Mode.INK)
	var xf := Transform2D(0.0, Vector2(105, 105), 0.0, body.get_center())
	Art.paint(self, Art.item_parts(data.ORDER_ITEM), xf, Art.Mode.INK, 6.0)
