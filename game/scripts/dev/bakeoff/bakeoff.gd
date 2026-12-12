extends Node

## Art bake-off runner (backlog M1-1). Dev-only; not on the game's scene path.
##
## Renders the same shop scene in one of three art styles, one PNG per motion
## frame, then quits. Run through tools/bakeoff.sh, which wraps:
##
##   xvfb-run -a -s "-screen 0 3840x2160x24" "$GODOT_BIN" --path game \
##       --rendering-driver opengl3 --resolution 3840x2160 \
##       res://scenes/bakeoff.tscn -- --style=a --out=/abs/dir [--frames=0-8] [--ss=2]
##
## --style  a = cel-shaded 3D, b = layered 2D / 2.5D, c = flat vector
## --out    directory; files are <style>_f<frame>.png
## --ss     the window is this many times larger than the picture wanted; the
##          image is scaled down by it (smooth edges without relying on MSAA,
##          which the cloud's software renderer does not offer for 2D)
##
## Without --out it just shows the style (frame 0) in a window, for looking at
## on a real machine.

const Data := preload("res://scripts/dev/bakeoff/bakeoff_data.gd")
const Art := preload("res://scripts/dev/bakeoff/bakeoff_art.gd")
const Style2D := preload("res://scripts/dev/bakeoff/style_2d.gd")
const StyleCel := preload("res://scripts/dev/bakeoff/style_cel.gd")

const DESIGN := Vector2(1920, 1080)


## Pure: turn the user args into options. Unknown flags are ignored.
static func parse_args(args: PackedStringArray) -> Dictionary:
	var o := {"style": "c", "out": "", "first": 0, "last": Data.FRAME_COUNT - 1, "ss": 1}
	for a in args:
		if a.begins_with("--style="):
			var s := a.substr(8).to_lower()
			if s in ["a", "b", "c"]:
				o["style"] = s
		elif a.begins_with("--out="):
			o["out"] = a.substr(6)
		elif a.begins_with("--ss="):
			o["ss"] = clampi(int(a.substr(5)), 1, 4)
		elif a.begins_with("--frames="):
			var parts := a.substr(9).split("-")
			var first := clampi(int(parts[0]), 0, Data.FRAME_COUNT - 1)
			var last := first
			if parts.size() > 1:
				last = clampi(int(parts[1]), first, Data.FRAME_COUNT - 1)
			o["first"] = first
			o["last"] = last
	return o


## Build a style node for the shared data. Returns a node with set_pose(p) and
## slot_stage_pos(i).
static func make_style(style: String, data) -> Node:
	if style == "a":
		var cel := StyleCel.new()
		cel.setup(data)
		return cel
	var flat := Style2D.new()
	flat.setup(data, Art.Mode.SHADED if style == "b" else Art.Mode.FLAT)
	return flat


func _ready() -> void:
	var o := parse_args(OS.get_cmdline_user_args())
	var data = Data.new()
	var style := make_style(o["style"], data)
	add_child(style)
	# Centre the 16:9 stage on whatever screen this is (see docs/specs/M0-9.md).
	var origin := (get_viewport().get_visible_rect().size - DESIGN) * 0.5
	if style is Node2D:
		(style as Node2D).position = origin
	else:
		style.call("set_stage_origin", origin)

	if o["out"] == "":
		style.call("set_pose", data.pose(Data.HERO_FRAME))
		return

	DirAccess.make_dir_recursive_absolute(o["out"])
	for f in range(int(o["first"]), int(o["last"]) + 1):
		style.call("set_pose", data.pose(f))
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var ss: int = o["ss"]
		if ss > 1:
			img.resize(img.get_width() / ss, img.get_height() / ss, Image.INTERPOLATE_LANCZOS)
		var path := "%s/%s_f%d.png" % [o["out"], o["style"], f]
		var err := img.save_png(path)
		if err != OK:
			print("BAKEOFF fail save %s %d" % [path, err])
			get_tree().quit(1)
			return
		print("BAKEOFF ok %s %dx%d" % [path, img.get_width(), img.get_height()])
	get_tree().quit(0)
