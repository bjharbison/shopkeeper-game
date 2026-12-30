extends SceneTree

## Dev tool, not part of the game (docs/specs/M2-2.md): appends to the two
## manifests Brian's Mac tools read (tools/assets.csv, tools/voice_lines.csv)
## the rows the data in res://data/ needs and they do not have yet. It never
## edits or removes a row. Run it with tools/sync_manifests.sh, which then
## regenerates data/lines.json. A test fails when anything is missing.

const ContentCls := preload("res://scripts/content.gd")
const LinesCls := preload("res://scripts/lines.gd")

const VOICE := "af_heart"
const SPEED := "0.95"
## The start screen's helper voice (M2-4b): not a customer.
const HELPER_VOICE := "af_bella"
const HELPER_SPEED := "1.0"


## { "assets": PackedStringArray, "voice": PackedStringArray } — CSV lines to
## append, in data order. A row counts as present when its slug is.
static func missing_rows(content, assets_csv: String, voice_csv: String) -> Dictionary:
	var have_assets := _slugs(assets_csv)
	var have_voice := _slugs(voice_csv)
	var assets := PackedStringArray()
	var voice := PackedStringArray()
	var add_asset := func(slug: String, dir: String, subject: String) -> void:
		if not have_assets.has(slug):
			have_assets[slug] = true
			assets.append('%s,%s,"%s"' % [slug, dir, _q(subject)])
	var add_line := func(slug: String, text: String, who: String = VOICE, speed: String = SPEED) -> void:
		if not have_voice.has(slug):
			have_voice[slug] = true
			voice.append('%s,%s,%s,"%s"' % [slug, who, speed, _q(text)])
	for id in content.item_ids():
		var it: Dictionary = content.item(id)
		add_asset.call("item_" + id, "sprites", "%s, one object, isolated on a plain flat background" % it.get("subject", ""))
	for cid in content.customer_ids():
		var cu: Dictionary = content.customer(cid)
		add_asset.call(str(cu.get("slug", "customer_%d" % cid)), "sprites",
			"%s, full body, front view, standing, isolated on a plain flat background" % cu.get("subject", ""))
	for tid in content.theme_ids():
		var th: Dictionary = content.theme(tid)
		var bg_subject := "%s, soft painterly background, no characters" % th.get("background_subject", "")
		for key in ["background", "closing_background"]:
			var slug := str(th.get(key, ""))
			if slug != "":
				add_asset.call(slug, "backgrounds", bg_subject)
	# The colour variants and the wooden shape pieces (docs/specs/M3-3.md).
	for id in content.item_ids():
		var it: Dictionary = content.item(id)
		for c in it.get("colors", []):
			var vslug: String = content.variant_sprite(id, c)
			if vslug != "item_" + id:
				add_asset.call(vslug, "sprites", "%s, one object, isolated on a plain flat background" % str(it.get("variant_subject", "")).replace("{color}", c))
	for sh in Content.SHAPES:
		add_asset.call("shape_" + sh, "sprites", "a flat wooden toy %s shape piece, one object, isolated on a plain flat background" % sh)
	# The paint swatches on the tags of a colour sort (docs/specs/M3-4.md).
	for c in Content.COLORS:
		add_asset.call("swatch_" + c, "sprites", "a round splat of %s paint, one object, isolated on a plain flat background" % c)
	# Every line the data implies, in Content.all_lines() order (M3-2). The start
	# screen's theme_ lines keep the helper voice.
	var lines: Dictionary = content.all_lines()
	for slug in lines:
		if String(slug).begins_with("theme_"):
			add_line.call(slug, lines[slug], HELPER_VOICE, HELPER_SPEED)
		else:
			add_line.call(slug, lines[slug])
	return {"assets": assets, "voice": voice}


static func _slugs(csv: String) -> Dictionary:
	var out := {}
	for row in LinesCls.csv_rows(csv):
		var slug := str(row.get("slug", ""))
		if slug != "":
			out[slug] = true
	return out


static func _q(text: String) -> String:
	return text.replace('"', '""')


func _initialize() -> void:
	var tools := ProjectSettings.globalize_path("res://").path_join("../tools/").simplify_path()
	var assets_path := tools.path_join("assets.csv")
	var voice_path := tools.path_join("voice_lines.csv")
	for path in [assets_path, voice_path]:
		if not FileAccess.file_exists(path):
			printerr("sync_manifests: cannot find %s" % path)
			quit(1)
			return
	var content = ContentCls.from_dir(ContentCls.DIR)
	if content.source() != "files":
		printerr("sync_manifests: res://data/ did not load cleanly (see the warnings above); nothing written")
		quit(1)
		return
	var m := missing_rows(content, FileAccess.get_file_as_string(assets_path), FileAccess.get_file_as_string(voice_path))
	if not _append(assets_path, m["assets"]) or not _append(voice_path, m["voice"]):
		quit(1)
		return
	print("SYNC assets=+%d voice=+%d" % [m["assets"].size(), m["voice"].size()])
	quit(0)


static func _append(path: String, rows: PackedStringArray) -> bool:
	if rows.is_empty():
		return true
	var text := FileAccess.get_file_as_string(path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		printerr("sync_manifests: cannot write %s" % path)
		return false
	if text != "" and not text.ends_with("\n"):
		text += "\n"
	f.store_string(text + "\n".join(rows) + "\n")
	f.close()
	return true
