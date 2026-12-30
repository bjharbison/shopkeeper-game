class_name BotRun
extends Node

## Plays one whole session headless, title to closing, and prints one result
## line (docs/specs/M0-6.md). boot.gd adds one under the tree root when `--bot`
## is given. Its finger is a BotProvider installed in the InputHub, the same
## door a real finger uses; its choices come from BotBrain, which sees only
## what the current scene's bot_observe() reports (what is on screen).
##
##   BOT ok theme=... seed=... mode=... rounds=10/10 wrong=2 actions=14 game_seconds=41.3 max_idle=3.2   exit 0
##   BOT fail reason=stall|timeout ...                                                                 exit 1
##   BOT fail reason=hang ...                                                                          exit 2

const TITLE_SCENE := "res://scenes/title.tscn"
const STALL_SECONDS := 60.0
const WATCHDOG_SECONDS := 120.0

var _args: Dictionary = {}
var _provider: BotProvider
var _brain: BotBrain
var _pace := 1.0
var _max_seconds := 600.0
var _seed := 1

var game_seconds := 0.0
var actions := 0
var max_idle := 0.0
var _last_action_at := -INF
var _waiting_since := -1.0     ## game time the first unanswered action finished
var _acting := false           ## an action is still being played out
var _last_progress_at := 0.0   ## last till, step or scene change (a visit that earns no coin still makes steps)
var _last_scene: Node = null
var _till := 0
var _turns_done := 0           ## turns finished (the till when the shop does not say)
var _steps := 0                ## things handed over: a slow count is not a stall
var _rounds_total := 0
var _wrong_total := 0
var _mode := "drag"
var _started_ms := 0
var _finished := false
## --bot-log-speech: every slug the shop was asked to say, in order.
var _speech: PackedStringArray = []
var _speech_scene: Node = null
var _speech_seen := 0


func setup(args: Dictionary) -> BotRun:
	_args = args
	return self


func _ready() -> void:
	name = "BotRun"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_seed = int(_args.get("bot_seed", 1))
	_pace = maxf(0.05, float(_args.get("bot_pace", 1.0)))
	_max_seconds = float(_args.get("bot_max_seconds", 600.0))
	_mode = str(_args.get("mode", GameConfig.new().load_from("res://config.cfg").interaction_mode))
	_brain = BotBrain.new(_seed, float(_args.get("bot_mistakes", 0.2)))
	_provider = BotProvider.new()
	InputHub.install(get_tree(), _provider)
	Engine.time_scale = float(_args.get("bot_speed", 8.0))
	_started_ms = Time.get_ticks_msec()
	get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)


func _process(delta: float) -> void:
	if _finished:
		return
	game_seconds += delta
	if float(Time.get_ticks_msec() - _started_ms) / 1000.0 > WATCHDOG_SECONDS:
		_finish(false, "hang", 2)
		return

	var scene := get_tree().current_scene
	if scene != _last_scene:
		_last_scene = scene
		_progress()
	if _acting and _provider.is_idle():
		_acting = false
		if _waiting_since < 0.0:
			_waiting_since = game_seconds

	var obs := {}
	if scene != null and scene.has_method("bot_observe"):
		obs = scene.bot_observe()
	if obs.get("screen", "") == "shop":
		if _args.get("bot_log_speech", false):
			_copy_speech(scene)
		_mode = str(obs.get("mode", _mode))
		_rounds_total = int(obs.get("rounds_total", _rounds_total))
		_wrong_total = int(obs.get("wrong_total", _wrong_total))
		var till := int(obs.get("till", _till))
		_turns_done = int(obs.get("turns_done", till))
		if till != _till:
			_till = till
			_progress()
		var steps := int(obs.get("steps", _steps))
		if steps != _steps:
			_steps = steps
			_progress()

	if game_seconds - _last_progress_at > STALL_SECONDS:
		_finish(false, "stall", 1)
		return
	if game_seconds > _max_seconds:
		_finish(false, "timeout", 1)
		return

	if obs.is_empty() or not _provider.is_idle() or game_seconds - _last_action_at < _pace:
		return
	var a := _brain.next_action(obs)
	match str(a.get("kind", "wait")):
		"done":
			_finish(true, "", 0)
		"tap":
			_provider.tap(a["at"])
			_acted()
		"drag":
			_provider.drag(a["from"], a["to"])
			_acted()


## New entries of the shop's spoken log (the shop is gone by the closing screen).
func _copy_speech(scene: Node) -> void:
	if scene != _speech_scene:
		_speech_scene = scene
		_speech_seen = 0
	if not scene.has_method("audio"):
		return
	var audio: Node = scene.audio()
	if audio == null:
		return
	var log: Array = audio.spoken_log()
	for k in range(_speech_seen, log.size()):
		_speech.append(str((log[k] as Dictionary).get("slug", "")))
	_speech_seen = log.size()


func _acted() -> void:
	actions += 1
	_acting = true
	_last_action_at = game_seconds


func _progress() -> void:
	_last_progress_at = game_seconds
	if _waiting_since >= 0.0:
		max_idle = maxf(max_idle, game_seconds - _waiting_since)
		_waiting_since = -1.0


func _finish(ok: bool, reason: String, code: int) -> void:
	_finished = true
	print(result_line({"ok": ok, "reason": reason, "theme": SessionState.theme_id, "seed": _seed, "mode": _mode,
		"rounds": _turns_done, "rounds_total": _rounds_total, "wrong": _wrong_total, "actions": actions,
		"game_seconds": game_seconds, "max_idle": max_idle}))
	if _args.get("bot_log_speech", false):
		print("SPEECH " + ",".join(_speech))
	Engine.time_scale = 1.0
	get_tree().quit(code)


## The one result line, fixed key order. Pure.
static func result_line(s: Dictionary) -> String:
	var head := "BOT ok" if s.get("ok", false) else "BOT fail reason=%s" % str(s.get("reason", "unknown"))
	return "%s theme=%s seed=%d mode=%s rounds=%d/%d wrong=%d actions=%d game_seconds=%.1f max_idle=%.1f" % [
		head, str(s.get("theme", "")), int(s.get("seed", 1)), str(s.get("mode", "drag")),
		int(s.get("rounds", 0)), int(s.get("rounds_total", 0)), int(s.get("wrong", 0)),
		int(s.get("actions", 0)), float(s.get("game_seconds", 0.0)), float(s.get("max_idle", 0.0))]
