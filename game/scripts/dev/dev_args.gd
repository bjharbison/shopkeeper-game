class_name DevArgs
extends RefCounted

## The only parser of developer flags (everything after `--` on the command
## line that is for tooling, not for play). Pure: no nodes, no files.
##
##   --screenshot=PATH   render one fixture to a PNG and quit (docs/specs/M0-5.md)
##   --fixture=NAME      which named state; default "shop_order"
##   --frames=N          frames to let the scene settle before the picture, 1..120, default 4
##   --fixtures          print the fixture names and quit (used by tools/screenshot.sh --all)
##   --bot               play one session with the bot player and quit (docs/specs/M0-6.md)
##   --bot-seed=N        brain and model seed, default 1
##   --bot-pace=S        game-seconds between bot actions, default 1.0
##   --bot-mistakes=R    share of kind mistakes, clamped 0..0.5, default 0.2
##   --bot-speed=X       Engine.time_scale for the run, clamped 1..20, default 8
##   --bot-max-seconds=S game-time limit, default 600
##   --bot-log-speech    after the result line, print one SPEECH line: every slug the shop said
##   --theme=ID          open this shop, whatever the theme knob says (docs/specs/M2-4a.md)
##   --mode=drag|tap_tap overrides interaction_mode for this run
##   --skills=find,count overrides order_skills for this run (docs/specs/M3-2.md)
##   --activities=restock  overrides the activities knob for this run; nothing after
##                       the = means none (docs/specs/M3-4.md)
##   --plan=serve:2,restock:4,serve:1  play exactly these plan entries (activity:turns)
##   --asset-check       print what the game can find as one ASSETS line and quit
##                       (tools/pack_check.sh compares the project with a packed build)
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
		elif a == "--bot-log-speech":
			o["bot_log_speech"] = true
		elif a == "--asset-check":
			o["asset_check"] = true
		elif a.begins_with("--bot-seed="):
			o["bot_seed"] = int(a.substr(11))
		elif a.begins_with("--bot-pace="):
			o["bot_pace"] = float(a.substr(11))
		elif a.begins_with("--bot-mistakes="):
			o["bot_mistakes"] = clampf(float(a.substr(15)), 0.0, 0.5)
		elif a.begins_with("--bot-speed="):
			o["bot_speed"] = clampf(float(a.substr(12)), 1.0, 20.0)
		elif a.begins_with("--bot-max-seconds="):
			o["bot_max_seconds"] = maxf(1.0, float(a.substr(18)))
		elif a.begins_with("--theme="):
			var theme := a.substr(8)
			if theme != "":
				o["theme"] = theme
		elif a.begins_with("--skills="):
			var sk := a.substr(9)
			if sk != "":
				o["skills"] = sk
		elif a.begins_with("--activities="):
			o["activities"] = a.substr(13)
		elif a.begins_with("--plan="):
			var plan: Array = []
			for part in a.substr(7).split(",", false):
				var bits := part.split(":")
				if bits.size() == 2 and bits[0].strip_edges() != "" and bits[1].is_valid_int() and int(bits[1]) >= 1:
					plan.append({"activity": bits[0].strip_edges(), "turns": int(bits[1])})
			o["plan"] = plan
		elif a.begins_with("--mode="):
			var m := a.substr(7)
			if m == "drag" or m == "tap_tap":
				o["mode"] = m
	if o.has("screenshot"):
		o["fixture"] = fixture
		o["frames"] = frames
	return o


static func current() -> Dictionary:
	return parse(OS.get_cmdline_user_args())
