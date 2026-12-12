extends Node

## The main scene. It draws nothing: it looks at the developer flags and either
## opens the title (normal play) or hands over to a dev mode.
##
##   (no dev flags)        → the title
##   --screenshot=PATH     → ScreenshotRun renders a fixture to a PNG and quits
##   --fixtures            → print the fixture names and quit
##   --bot                 → the title for now; the bot is wired here in M0-6

const TITLE_SCENE := "res://scenes/title.tscn"


## Pure: which way a set of parsed dev args goes.
static func route(args: Dictionary) -> String:
	if args.has("screenshot"):
		return "screenshot"
	if args.get("fixtures", false):
		return "fixtures"
	return "title"


func _ready() -> void:
	var args := DevArgs.current()
	match route(args):
		"screenshot":
			get_tree().root.add_child.call_deferred(ScreenshotRun.new().setup(args))
		"fixtures":
			print("FIXTURES %s" % " ".join(Fixtures.names()))
			get_tree().quit(0)
		_:
			get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)
