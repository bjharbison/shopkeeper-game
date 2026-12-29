extends Node2D

## Every thing that comes in colours, in all ten, on the tan sheet: one row per
## thing, colours in Content.COLORS order, no labels (docs/specs/M3-3.md, fixture
## shop_color_all). Dev-only. No input, no sound.

const SHEET_TAN := Color(0.76, 0.66, 0.53)
const CELL_PX := 120.0
const PICTURE_PX := 104.0

var _bg: ColorRect


func _ready() -> void:
	_bg = ColorRect.new()
	_bg.color = SHEET_TAN
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	var content := Content.shared()
	var rows: Array = []
	for id in content.item_ids():
		if not (content.item(id).get("colors", []) as Array).is_empty():
			rows.append(id)
	var left := (1920.0 - CELL_PX * Content.COLORS.size()) * 0.5
	var top := (1080.0 - CELL_PX * rows.size()) * 0.5
	for r in rows.size():
		for k in Content.COLORS.size():
			var spr := Sprite2D.new()
			var tex := AssetLibrary.texture(content.variant_sprite(rows[r], Content.COLORS[k]))
			if tex != null:
				spr.texture = tex
				var s := PICTURE_PX / float(maxi(tex.get_width(), tex.get_height()))
				spr.scale = Vector2(s, s)
			spr.position = Vector2(left + CELL_PX * (k + 0.5), top + CELL_PX * (r + 0.5))
			add_child(spr)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var visible := get_viewport().get_visible_rect().size
	position = ScreenFit.stage_in_canvas(visible).position
	_bg.position = -position
	_bg.size = visible
