extends Node

## The main scene. It draws nothing: it looks at the developer flags and either
## opens the title (normal play) or hands over to a dev mode.
##
##   (no dev flags)        → the title
##   --screenshot=PATH     → ScreenshotRun renders a fixture to a PNG and quits
##   --fixtures            → print the fixture names and quit
##   --bot                 → BotRun plays one session and quits (docs/specs/M0-6.md)

const TITLE_SCENE := "res://scenes/title.tscn"


## Pure: which way a set of parsed dev args goes.
static func route(args: Dictionary) -> String:
	if args.has("screenshot"):
		return "screenshot"
	if args.get("fixtures", false):
		return "fixtures"
	if args.get("bot", false):
		return "bot"
	return "title"


func _ready() -> void:
	var args := DevArgs.current()
	match route(args):
		"screenshot":
			get_tree().root.add_child.call_deferred(ScreenshotRun.new().setup(args))
		"fixtures":
			print("FIXTURES %s" % " ".join(Fixtures.names()))
			get_tree().quit(0)
		"bot":
			get_tree().root.add_child.call_deferred(BotRun.new().setup(args))
		_:
			get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)
