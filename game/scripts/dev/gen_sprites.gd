extends SceneTree

## Dev tool, not part of the game (docs/specs/M2-4a.md): paints SpriteArt's
## drawings to the PNGs the game loads by slug. Needs a real renderer; run it
## with tools/gen_sprites.sh, not --headless.
##
##   --only=a,b,c   just these items
##   --force        overwrite files that exist (without it they are skipped and
##                  listed, so art Brian has dropped in is safe)
##   --out=DIR      default res://assets/sprites
##   --sheet=PATH   also save one contact sheet of every item asked for
##   --customers    paint the customers instead (docs/specs/M2-5.md):
##                  customer_<id>.png, 300x420; --only takes ids (--only=3,7)
##                  and --sheet lays them out five to a row
##   --backgrounds  paint the shop backgrounds instead (docs/specs/M2-4b.md):
##                  each theme's `background` in its colour and its
##                  `closing_background` at sunset, to res://assets/backgrounds
##                  unless --out is given
##   --extras       paint the coin (coin.png, 96x96) and the shopkeeper
##                  (shopkeeper.png, 300x420) instead (docs/specs/M1-4b.md);
##                  --only=coin or --only=shopkeeper picks one; --sheet is ignored
##   --variants     paint the colour variants instead (docs/specs/M3-3.md): every
##                  item_<id>_<color>.png that Content names (a thing's own colour
##                  is its base picture, never touched); --only takes item ids
##   --shapes       paint the six wooden shape pieces, shape_<shape>.png;
##                  --only takes shape names
##   --props        paint the props instead (docs/specs/M3-4.md): an activity's
##                  places, its crate, its invitation card and the ten paint
##                  swatches, <slug>.png for every SpriteArt.prop_slugs();
##                  --only takes slugs
##   --icon         paint the launcher icon instead (docs/specs/M5-2b.md):
##                  icon_192.png, icon_fg_432.png and icon_bg_432.png, to
##                  res://assets/icon unless --out is given
##
## Prints SPRITES wrote=N skipped=M, or SPRITES fail ... and exit 1.

const Art := preload("res://scripts/dev/bakeoff/bakeoff_art.gd")
const SpriteArtCls := preload("res://scripts/dev/sprite_art.gd")
const DRAW_PX := 512
const SHEET_TAN := Color(0.76, 0.66, 0.53)
const SHEET_COLUMNS := 10
const CUSTOMER_CANVAS := Vector2i(600, 840)
const CUSTOMER_UNIT_PX := 320.0
const CUSTOMER_FEET := Vector2(300, 820)
const CUSTOMER_SHEET_COLUMNS := 5
## The coin is saved at 96 px, not 256, so its outline is drawn wider to come out
## about as thick on screen as its neighbours' (docs/STYLE_GUIDE.md §3).
const COIN_OUTLINE_PX := 18.0
const EXTRAS := ["coin", "shopkeeper"]
## The launcher icon (docs/specs/M5-2b.md): an apple 180 px tall centred on
## (216, 240) under a striped awning, inside the middle 264 px circle of 432.
const ICON_PX := 432
const ICON_SMALL_PX := 192
const ICON_CORNER_PX := 40
const ICON_APPLE_SCALE := 99.45
const ICON_APPLE_ORIGIN := Vector2(216, 242.5)
const ICON_OUTLINE_PX := 4.5
const ICON_FILES := ["icon_192.png", "icon_fg_432.png", "icon_bg_432.png"]


class BackgroundPainter extends Node2D:
	var color := Color.WHITE
	var sunset := false
	var lift := 0.0

	func _draw() -> void:
		SpriteArtCls.paint_background(self, color, sunset, lift)


class CustomerPainter extends Node2D:
	var parts: Array = []

	func _draw() -> void:
		Art.paint(self, parts, Transform2D(0.0, Vector2(CUSTOMER_UNIT_PX, CUSTOMER_UNIT_PX), 0.0, CUSTOMER_FEET), Art.Mode.SHADED, Style.OUTLINE_PX_AT_512)


class IconPainter extends Node2D:
	func _draw() -> void:
		var apple := SpriteArtCls.item_parts("apple")
		var s := ICON_APPLE_SCALE
		Art.paint(self, apple, Transform2D(0.0, Vector2(s, s), 0.0, ICON_APPLE_ORIGIN), Art.Mode.SHADED, ICON_OUTLINE_PX)
		Art.paint(self, SpriteArtCls.icon_awning_parts(), Transform2D.IDENTITY, Art.Mode.SHADED, ICON_OUTLINE_PX)


class Painter extends Node2D:
	var parts: Array = []
	var fill := Style.ITEM_FILL
	var outline := Style.OUTLINE_PX_AT_512

	func _draw() -> void:
		var s := DRAW_PX * 0.5 * fill
		Art.paint(self, parts, Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ONE * DRAW_PX * 0.5), Art.Mode.SHADED, outline)


static func parse(args: PackedStringArray) -> Dictionary:
	var o := {"only": PackedStringArray(), "force": false, "out": "", "sheet": "", "backgrounds": false, "customers": false, "extras": false, "icon": false, "variants": false, "shapes": false, "props": false}
	for a in args:
		if a.begins_with("--only="):
			o["only"] = a.substr(7).split(",", false)
		elif a == "--force":
			o["force"] = true
		elif a.begins_with("--out="):
			o["out"] = a.substr(6)
		elif a.begins_with("--sheet="):
			o["sheet"] = a.substr(8)
		elif a == "--backgrounds":
			o["backgrounds"] = true
		elif a == "--customers":
			o["customers"] = true
		elif a == "--extras":
			o["extras"] = true
		elif a == "--icon":
			o["icon"] = true
		elif a == "--variants":
			o["variants"] = true
		elif a == "--shapes":
			o["shapes"] = true
		elif a == "--props":
			o["props"] = true
	if o["out"] == "":
		if o["icon"]:
			o["out"] = "res://assets/icon"
		else:
			o["out"] = "res://assets/backgrounds" if o["backgrounds"] else "res://assets/sprites"
	return o


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := parse(OS.get_cmdline_user_args())
	if o["backgrounds"]:
		await _run_backgrounds(o)
		return
	if o["customers"]:
		await _run_customers(o)
		return
	if o["extras"]:
		await _run_extras(o)
		return
	if o["icon"]:
		await _run_icon(o)
		return
	if o["props"]:
		await _run_props(o)
		return
	if o["variants"] or o["shapes"]:
		await _run_pieces(o)
		return
	var ids: PackedStringArray = SpriteArtCls.item_ids()
	if not o["only"].is_empty():
		for id in o["only"]:
			if not ids.has(id):
				return _fail("unknown item '%s'" % id)
		ids = o["only"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(o["out"]))
	var wrote := 0
	var skipped := PackedStringArray()
	var pictures := []
	for id in ids:
		var path := str(o["out"]).path_join("item_%s.png" % id)
		var keep: bool = FileAccess.file_exists(path) and not o["force"]
		if keep:
			skipped.append(id)
			if o["sheet"] == "":
				continue
		var img := await _paint(SpriteArtCls.item_parts(id))
		pictures.append(img)
		if keep:
			continue
		if img.save_png(path) != OK:
			return _fail("could not save %s" % path)
		wrote += 1
	if o["sheet"] != "":
		if _sheet(pictures).save_png(o["sheet"]) != OK:
			return _fail("could not save %s" % o["sheet"])
	if not skipped.is_empty():
		print("SPRITES kept (use --force to redraw): %s" % ", ".join(skipped))
	print("SPRITES wrote=%d skipped=%d" % [wrote, skipped.size()])
	quit(0)


## { slug: [item id or shape, colour or ""] } for --variants or --shapes, in data order.
static func piece_jobs(content, variants: bool, only: PackedStringArray) -> Dictionary:
	var jobs := {}
	if variants:
		for id in content.item_ids():
			if not only.is_empty() and not only.has(id):
				continue
			for c in content.item(id).get("colors", []):
				var slug: String = content.variant_sprite(id, c)
				if slug != "item_" + id:
					jobs[slug] = [id, c]
	else:
		for sh in SpriteArtCls.SHAPE_IDS:
			if only.is_empty() or only.has(sh):
				jobs["shape_" + sh] = [sh, ""]
	return jobs


func _run_pieces(o: Dictionary) -> void:
	var variants: bool = o["variants"]
	var content := Content.from_dir(Content.DIR)
	for x in o["only"]:
		if variants and (content.item(x).get("colors", []) as Array).is_empty():
			return _fail("'%s' does not come in colours" % x)
		if not variants and not SpriteArtCls.SHAPE_IDS.has(x):
			return _fail("unknown shape '%s'" % x)
	var jobs := piece_jobs(content, variants, o["only"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(o["out"]))
	var wrote := 0
	var skipped := PackedStringArray()
	var pictures := []
	for slug in jobs:
		var path := str(o["out"]).path_join("%s.png" % slug)
		var keep: bool = FileAccess.file_exists(path) and not o["force"]
		if keep:
			skipped.append(slug)
			if o["sheet"] == "":
				continue
		var job: Array = jobs[slug]
		var parts: Array = SpriteArtCls.variant_parts(job[0], job[1]) if variants else SpriteArtCls.shape_parts(job[0])
		var img := await _paint(parts)
		pictures.append(img)
		if keep:
			continue
		if img.save_png(path) != OK:
			return _fail("could not save %s" % path)
		wrote += 1
	if o["sheet"] != "" and not pictures.is_empty():
		if _sheet(pictures).save_png(o["sheet"]) != OK:
			return _fail("could not save %s" % o["sheet"])
	if not skipped.is_empty():
		print("SPRITES kept (use --force to redraw): %s" % ", ".join(skipped))
	print("SPRITES wrote=%d skipped=%d" % [wrote, skipped.size()])
	quit(0)


func _run_props(o: Dictionary) -> void:
	var slugs: PackedStringArray = SpriteArtCls.prop_slugs()
	if not o["only"].is_empty():
		for x in o["only"]:
			if not slugs.has(x):
				return _fail("unknown prop '%s'" % x)
		slugs = o["only"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(o["out"]))
	var wrote := 0
	var skipped := PackedStringArray()
	var pictures := []
	for slug in slugs:
		var path := str(o["out"]).path_join("%s.png" % slug)
		var keep: bool = FileAccess.file_exists(path) and not o["force"]
		if keep:
			skipped.append(slug)
			if o["sheet"] == "":
				continue
		var img := await _paint(SpriteArtCls.prop_parts(slug), int(SpriteArtCls.PROP_PX.get(slug, Style.ITEM_PX)))
		if keep:
			continue
		if img.save_png(path) != OK:
			return _fail("could not save %s" % path)
		wrote += 1
		pictures.append(img)
	if o["sheet"] != "":
		# The sheet is laid out in 256 px cells.
		var cells := []
		for slug in slugs:
			cells.append(await _paint(SpriteArtCls.prop_parts(slug)))
		if _sheet(cells).save_png(o["sheet"]) != OK:
			return _fail("could not save %s" % o["sheet"])
	if not skipped.is_empty():
		print("SPRITES kept (use --force to redraw): %s" % ", ".join(skipped))
	print("SPRITES wrote=%d skipped=%d" % [wrote, skipped.size()])
	quit(0)
## Every background the themes name: { slug: [colour, sunset, wall lift] }, first theme
## wins a shared slug, so "shop" and "shop_sunset" take the corner shop's colour.
static func background_jobs(content) -> Dictionary:
	var jobs := {}
	for tid in content.theme_ids():
		var th: Dictionary = content.theme(tid)
		var col := Color.from_string(str(th.get("color", "#C98B4A")), Color("#C98B4A"))
		var bg := str(th.get("background", ""))
		var closing := str(th.get("closing_background", ""))
		if bg != "" and not jobs.has(bg):
			jobs[bg] = [col, false, float(SpriteArtCls.WALL_LIFT.get(tid, 0.0))]
		if closing != "" and not jobs.has(closing):
			jobs[closing] = [col, true, 0.0]
	return jobs


func _run_backgrounds(o: Dictionary) -> void:
	var jobs := background_jobs(Content.from_dir(Content.DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(o["out"]))
	var wrote := 0
	var skipped := PackedStringArray()
	for slug in jobs:
		var path := str(o["out"]).path_join("%s.png" % slug)
		if FileAccess.file_exists(path) and not o["force"]:
			skipped.append(slug)
			continue
		var vp := SubViewport.new()
		vp.size = Style.BACKGROUND_PX
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var painter := BackgroundPainter.new()
		painter.color = jobs[slug][0]
		painter.sunset = jobs[slug][1]
		painter.lift = jobs[slug][2]
		vp.add_child(painter)
		root.add_child(vp)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		vp.queue_free()
		if img.save_png(path) != OK:
			return _fail("could not save %s" % path)
		wrote += 1
	if not skipped.is_empty():
		print("SPRITES kept (use --force to redraw): %s" % ", ".join(skipped))
	print("SPRITES wrote=%d skipped=%d" % [wrote, skipped.size()])
	quit(0)


func _run_customers(o: Dictionary) -> void:
	var ids: PackedInt32Array = SpriteArtCls.customer_ids()
	if not o["only"].is_empty():
		var picked := PackedInt32Array()
		for s in o["only"]:
			if not s.is_valid_int() or not ids.has(int(s)):
				return _fail("unknown customer '%s'" % s)
			picked.append(int(s))
		ids = picked
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(o["out"]))
	var wrote := 0
	var skipped := PackedStringArray()
	var pictures := []
	for id in ids:
		var path := str(o["out"]).path_join("customer_%d.png" % id)
		var keep: bool = FileAccess.file_exists(path) and not o["force"]
		if keep:
			skipped.append(str(id))
			if o["sheet"] == "":
				continue
		var img := await _paint_customer(SpriteArtCls.customer_parts(id))
		pictures.append(img)
		if keep:
			continue
		if img.save_png(path) != OK:
			return _fail("could not save %s" % path)
		wrote += 1
	if o["sheet"] != "":
		var px := Style.CUSTOMER_PX
		var cols := mini(CUSTOMER_SHEET_COLUMNS, pictures.size())
		var rows := ceili(float(pictures.size()) / CUSTOMER_SHEET_COLUMNS)
		var sheet := Image.create(px.x * cols, px.y * rows, false, Image.FORMAT_RGBA8)
		sheet.fill(SHEET_TAN)
		for i in pictures.size():
			sheet.blend_rect(pictures[i], Rect2i(Vector2i.ZERO, px), Vector2i(i % CUSTOMER_SHEET_COLUMNS * px.x, i / CUSTOMER_SHEET_COLUMNS * px.y))
		if sheet.save_png(o["sheet"]) != OK:
			return _fail("could not save %s" % o["sheet"])
	if not skipped.is_empty():
		print("SPRITES kept (use --force to redraw): %s" % ", ".join(skipped))
	print("SPRITES wrote=%d skipped=%d" % [wrote, skipped.size()])
	quit(0)


func _run_extras(o: Dictionary) -> void:
	var slugs: PackedStringArray = PackedStringArray(EXTRAS)
	if not o["only"].is_empty():
		for s in o["only"]:
			if not EXTRAS.has(s):
				return _fail("unknown extra '%s'" % s)
		slugs = o["only"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(o["out"]))
	var wrote := 0
	var skipped := PackedStringArray()
	for slug in slugs:
		var path := str(o["out"]).path_join("%s.png" % slug)
		if FileAccess.file_exists(path) and not o["force"]:
			skipped.append(slug)
			continue
		var img: Image
		if slug == "coin":
			img = await _paint(SpriteArtCls.coin_parts(), Style.COIN_PX, Style.ITEM_FILL, COIN_OUTLINE_PX)
		else:
			img = await _paint_customer(SpriteArtCls.shopkeeper_parts())
		if img.save_png(path) != OK:
			return _fail("could not save %s" % path)
		wrote += 1
	if not skipped.is_empty():
		print("SPRITES kept (use --force to redraw): %s" % ", ".join(skipped))
	print("SPRITES wrote=%d skipped=%d" % [wrote, skipped.size()])
	quit(0)


func _run_icon(o: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(o["out"]))
	var skipped := PackedStringArray()
	for n in ICON_FILES:
		if FileAccess.file_exists(str(o["out"]).path_join(n)) and not o["force"]:
			skipped.append(n)
	if skipped.size() == ICON_FILES.size():
		print("SPRITES kept (use --force to redraw): %s" % ", ".join(skipped))
		print("SPRITES wrote=0 skipped=%d" % skipped.size())
		quit(0)
		return
	var fg := await _paint_icon_fg()
	var theme: Dictionary = Content.from_dir(Content.DIR).theme("corner_shop")
	var wall: Color = SpriteArtCls.wall_colours(Color(theme["color"]))[0]
	wall.a = 1.0
	var bg := Image.create(ICON_PX, ICON_PX, false, Image.FORMAT_RGBA8)
	bg.fill(wall)
	var small := bg.duplicate() as Image
	small.blend_rect(fg, Rect2i(0, 0, ICON_PX, ICON_PX), Vector2i.ZERO)
	small.resize(ICON_SMALL_PX, ICON_SMALL_PX, Image.INTERPOLATE_LANCZOS)
	_round_corners(small, ICON_CORNER_PX)
	var images := {"icon_192.png": small, "icon_fg_432.png": fg, "icon_bg_432.png": bg}
	var wrote := 0
	for n in ICON_FILES:
		if skipped.has(n):
			continue
		var path := str(o["out"]).path_join(n)
		if (images[n] as Image).save_png(path) != OK:
			return _fail("could not save %s" % path)
		wrote += 1
	if not skipped.is_empty():
		print("SPRITES kept (use --force to redraw): %s" % ", ".join(skipped))
	print("SPRITES wrote=%d skipped=%d" % [wrote, skipped.size()])
	quit(0)


func _paint_icon_fg() -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(ICON_PX, ICON_PX)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(IconPainter.new())
	root.add_child(vp)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	vp.queue_free()
	return img


## Every pixel outside a quarter circle of radius r in each corner is cleared.
static func _round_corners(img: Image, r: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in r:
		for x in r:
			var d := Vector2(r - x - 0.5, r - y - 0.5).length()
			if d <= r:
				continue
			for p in [Vector2i(x, y), Vector2i(w - 1 - x, y), Vector2i(x, h - 1 - y), Vector2i(w - 1 - x, h - 1 - y)]:
				img.set_pixelv(p, Color(0, 0, 0, 0))


func _fail(why: String) -> void:
	print("SPRITES fail %s" % why)
	quit(1)


func _paint(parts: Array, out_px := Style.ITEM_PX, fill := Style.ITEM_FILL, outline := Style.OUTLINE_PX_AT_512) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(DRAW_PX, DRAW_PX)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var painter := Painter.new()
	painter.parts = parts
	painter.fill = fill
	painter.outline = outline
	vp.add_child(painter)
	root.add_child(vp)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(out_px, out_px, Image.INTERPOLATE_LANCZOS)
	vp.queue_free()
	return img


## One drawing in customer unit space on the customer canvas, saved at CUSTOMER_PX
## (the customers and the shopkeeper).
func _paint_customer(parts: Array) -> Image:
	var vp := SubViewport.new()
	vp.size = CUSTOMER_CANVAS
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var painter := CustomerPainter.new()
	painter.parts = parts
	vp.add_child(painter)
	root.add_child(vp)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(Style.CUSTOMER_PX.x, Style.CUSTOMER_PX.y, Image.INTERPOLATE_LANCZOS)
	vp.queue_free()
	return img


func _sheet(pictures: Array) -> Image:
	var px := Style.ITEM_PX
	var rows := ceili(float(pictures.size()) / SHEET_COLUMNS)
	var out := Image.create(px * mini(SHEET_COLUMNS, pictures.size()), px * rows, false, Image.FORMAT_RGBA8)
	out.fill(SHEET_TAN)
	for i in pictures.size():
		out.blend_rect(pictures[i], Rect2i(0, 0, px, px), Vector2i(i % SHEET_COLUMNS, i / SHEET_COLUMNS) * px)
	return out
