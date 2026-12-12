class_name DevArgs
extends RefCounted

## The only parser of developer flags (everything after `--` on the command
## line that is for tooling, not for play). Pure: no nodes, no files.
##
##   --screenshot=PATH   render one fixture to a PNG and quit (docs/specs/M0-5.md)
##   --fixture=NAME      which named state; default "shop_order"
##   --frames=N          frames to let the scene settle before the picture, 1..120, default 4
##   --fixtures          print the fixture names and quit (used by tools/screenshot.sh --all)
##   --bot, --bot-seed=N, --bot-pace=F   read here, wired up in M0-6
##
## Provider flags (--provider, --replay, --record) are parsed where the provider
## is made and are ignored here, as is anything unknown.

const DEFAULT_FIXTURE := "shop_order"
const DEFAULT_FRAMES := 4
const MAX_FRAMES := 120


## Only the flags that were given appear as keys, with one exception: when
## "screenshot" is present, "fixture" and "frames" are always filled in.
static func parse(args: PackedStringArray) -> Dictionary:
	var o := {}
	var fixture := DEFAULT_FIXTURE
	var frames := DEFAULT_FRAMES
	for a in args:
		if a.begins_with("--screenshot="):
			var path := a.substr(13)
			if path != "":
				o["screenshot"] = path
		elif a.begins_with("--fixture="):
			var name := a.substr(10)
			if name != "":
				fixture = name
		elif a.begins_with("--frames="):
			frames = clampi(int(a.substr(9)), 1, MAX_FRAMES)
		elif a == "--fixtures":
			o["fixtures"] = true
		elif a == "--bot":
			o["bot"] = true
		elif a.begins_with("--bot-seed="):
			o["bot_seed"] = int(a.substr(11))
		elif a.begins_with("--bot-pace="):
			o["bot_pace"] = float(a.substr(11))
	if o.has("screenshot"):
		o["fixture"] = fixture
		o["frames"] = frames
	return o


static func current() -> Dictionary:
	return parse(OS.get_cmdline_user_args())
