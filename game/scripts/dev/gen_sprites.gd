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
##
## Prints SPRITES wrote=N skipped=M, or SPRITES fail ... and exit 1.

const Art := preload("res://scripts/dev/bakeoff/bakeoff_art.gd")
const SpriteArtCls := preload("res://scripts/dev/sprite_art.gd")
const DRAW_PX := 512
const SHEET_TAN := Color(0.76, 0.66, 0.53)
const SHEET_COLUMNS := 10


class Painter extends Node2D:
	var parts: Array = []

	func _draw() -> void:
		var s := DRAW_PX * 0.5 * Style.ITEM_FILL
		Art.paint(self, parts, Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ONE * DRAW_PX * 0.5), Art.Mode.SHADED, Style.OUTLINE_PX_AT_512)


static func parse(args: PackedStringArray) -> Dictionary:
	var o := {"only": PackedStringArray(), "force": false, "out": "res://assets/sprites", "sheet": ""}
	for a in args:
		if a.begins_with("--only="):
			o["only"] = a.substr(7).split(",", false)
		elif a == "--force":
			o["force"] = true
		elif a.begins_with("--out="):
			o["out"] = a.substr(6)
		elif a.begins_with("--sheet="):
			o["sheet"] = a.substr(8)
	return o


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := parse(OS.get_cmdline_user_args())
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


func _fail(why: String) -> void:
	print("SPRITES fail %s" % why)
	quit(1)


func _paint(parts: Array) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(DRAW_PX, DRAW_PX)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var painter := Painter.new()
	painter.parts = parts
	vp.add_child(painter)
	root.add_child(vp)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(Style.ITEM_PX, Style.ITEM_PX, Image.INTERPOLATE_LANCZOS)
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
