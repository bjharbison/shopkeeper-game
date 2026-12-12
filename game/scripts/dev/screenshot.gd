class_name ScreenshotRun
extends Node

## Renders one named fixture to a PNG and quits (docs/specs/M0-5.md). Dev-only.
## boot.gd adds one of these under the tree root when `--screenshot=PATH` is
## given. Needs a real renderer: run it under xvfb-run, not --headless
## (tools/screenshot.sh does).
##
## Prints exactly one result line:
##   SCREENSHOT ok <path> <w>x<h> <fixture>          exit 0
##   SCREENSHOT fail unknown fixture '<name>'; known: a, b, c    exit 1
##   SCREENSHOT fail save <err>                      exit 1
##   SCREENSHOT fail timeout                         exit 2

const WATCHDOG_SECONDS := 10.0

var _args: Dictionary = {}
var _done := false


func setup(args: Dictionary) -> ScreenshotRun:
	_args = args
	return self


func _ready() -> void:
	# Real time, whatever the time scale: a stuck render must still end the run.
	get_tree().create_timer(WATCHDOG_SECONDS, true, false, true).timeout.connect(_on_watchdog)
	_run()


func _run() -> void:
	var path := str(_args.get("screenshot", ""))
	var fixture := str(_args.get("fixture", DevArgs.DEFAULT_FIXTURE))
	var frames := int(_args.get("frames", DevArgs.DEFAULT_FRAMES))

	ViewClock.freeze(0.0)
	var scene := Fixtures.instantiate(fixture)
	if scene == null:
		_finish("SCREENSHOT fail unknown fixture '%s'; known: %s" % [fixture, ", ".join(Fixtures.names())], 1)
		return
	get_tree().root.add_child(scene)
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if _done:
		return

	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	if err != OK:
		_finish("SCREENSHOT fail save %d" % err, 1)
		return
	_finish("SCREENSHOT ok %s %dx%d %s" % [path, img.get_width(), img.get_height(), fixture], 0)


func _on_watchdog() -> void:
	_finish("SCREENSHOT fail timeout", 2)


func _finish(line: String, code: int) -> void:
	if _done:
		return
	_done = true
	print(line)
	get_tree().quit(code)
