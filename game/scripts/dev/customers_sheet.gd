extends Node2D

## All ten customers on the tan sheet, two rows of five, no labels: the picture
## Brian gets of who visits the shop (docs/specs/M2-5.md, fixture customers_all).
## Dev-only. No input, no sound; the project's canvas stretch does the scaling.

const SHEET_TAN := Color(0.76, 0.66, 0.53)
const FIGURE_PX := 360.0

var _bg: ColorRect


func _ready() -> void:
	_bg = ColorRect.new()
	_bg.color = SHEET_TAN
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	for i in 10:
		var id := i + 1
		var spr := Sprite2D.new()
		var tex := AssetLibrary.texture("customer_%d" % id)
		if tex != null:
			spr.texture = tex
			var s := FIGURE_PX / float(tex.get_height())
			spr.scale = Vector2(s, s)
		spr.position = Vector2(192.0 + 384.0 * (i % 5), 290.0 if id <= 5 else 790.0)
		add_child(spr)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var visible := get_viewport().get_visible_rect().size
	position = ScreenFit.stage_in_canvas(visible).position
	_bg.position = -position
	_bg.size = visible
