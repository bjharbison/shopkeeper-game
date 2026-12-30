class_name AssetCheck
extends RefCounted

## Counts what the game can find, as one line. `-- --asset-check` prints it and
## quits; tools/pack_check.sh runs it in the project and again from a packed
## build and wants the same line twice.
##
## Why it exists (2026-12-21): an exported build holds pictures and sounds only
## in their imported form. The asset library asked "is the PNG file there?",
## the answer in a build was always no, and every picture came out as an empty
## placeholder while the tests and the bot stayed green. This is the check that
## would have caught it, and it also catches a preset that leaves the data
## files (data/*.json, config.cfg) out of a build.
##
##   ASSETS data=files themes=5 sprites=146/146 backgrounds=6/6 sfx=6/6 voice=0/705 config=yes
##
## "wanted" is what the tables name; a clip or a background that does not exist
## yet is fine (the game has a fallback for each). The line must simply be the
## same in a build as in the project.

const CONFIG_PATH := "res://config.cfg"
## The shopkeeper, the coin, and the props of the activities (docs/specs/M3-4.md).
const EXTRA_SPRITES := ["shopkeeper", "coin", "bin_shelf", "crate", "card_restock",
	"swatch_red", "swatch_blue", "swatch_yellow", "swatch_green", "swatch_orange", "swatch_purple", "swatch_pink",
	"swatch_brown", "swatch_black", "swatch_white"]


static func report(content: Content) -> Dictionary:
	var sprites: Array = []
	for id in content.item_ids():
		sprites.append("item_%s" % id)
	for cid in content.customer_ids():
		sprites.append(str(content.customer(cid).get("slug", "customer_%d" % cid)))
	sprites.append_array(EXTRA_SPRITES)
	# The colour variants and the shape pieces (docs/specs/M3-3.md).
	for id in content.item_ids():
		for c in content.item(id).get("colors", []):
			var v := content.variant_sprite(id, c)
			if v != "item_" + id:
				sprites.append(v)
	for sh in Content.SHAPES:
		sprites.append("shape_" + sh)

	var backgrounds: Array = []
	for tid in content.theme_ids():
		var theme: Dictionary = content.theme(tid)
		for key in ["background", "closing_background"]:
			var slug := str(theme.get(key, ""))
			if slug != "" and not backgrounds.has(slug):
				backgrounds.append(slug)

	var sfx: Array = ShopAudio.cue_slugs()
	var voice: Array = Lines.slugs()

	return {
		"data": "files" if content.source() == "files" else "builtin",
		"themes": content.theme_ids().size(),
		"sprites_wanted": sprites.size(),
		"sprites_found": _count(sprites, func(s: String) -> bool: return AssetLibrary.sprite_path(s) != ""),
		"backgrounds_wanted": backgrounds.size(),
		"backgrounds_found": _count(backgrounds, func(s: String) -> bool:
			return AssetLibrary.resolve(AssetLibrary.BACKGROUNDS_DIR, s, AssetLibrary.BACKGROUND_EXTS) != ""),
		"sfx_wanted": sfx.size(),
		"sfx_found": _count(sfx, func(s: String) -> bool:
			return AssetLibrary.resolve(AssetLibrary.SFX_DIR, s, AssetLibrary.AUDIO_EXTS) != ""),
		"voice_wanted": voice.size(),
		"voice_found": _count(voice, func(s: String) -> bool:
			return AssetLibrary.resolve(AssetLibrary.VOICE_DIR, s, AssetLibrary.AUDIO_EXTS) != ""),
		"config": FileAccess.file_exists(CONFIG_PATH),
	}


static func line(r: Dictionary) -> String:
	return "ASSETS data=%s themes=%d sprites=%d/%d backgrounds=%d/%d sfx=%d/%d voice=%d/%d config=%s" % [
		r.get("data", "?"), r.get("themes", 0),
		r.get("sprites_found", 0), r.get("sprites_wanted", 0),
		r.get("backgrounds_found", 0), r.get("backgrounds_wanted", 0),
		r.get("sfx_found", 0), r.get("sfx_wanted", 0),
		r.get("voice_found", 0), r.get("voice_wanted", 0),
		"yes" if r.get("config", false) else "no",
	]


static func _count(slugs: Array, found: Callable) -> int:
	var n := 0
	for s in slugs:
		if found.call(str(s)):
			n += 1
	return n
