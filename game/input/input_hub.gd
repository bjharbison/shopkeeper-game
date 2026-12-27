class_name InputHub
extends Node

## The one place in the game that receives InputEvent (CLAUDE.md boundary 3).
##
## It owns the active InputProvider and outlives scene changes, because it is a
## child of the tree root, not of a scene. Title, shop and closing all read the
## same stream through it, so a replay, a recording or the bot covers a whole
## session, title to closing (docs/ARCHITECTURE.md §2.1, docs/specs/M0-8.md).
##
## The hub does not poll on its own: the active scene calls drain() once per
## frame, so exactly one consumer sees each sample.
##
## Provider flags, read once when the hub is first created:
##   --provider=touch|replay   (default: project setting shopkeeper/input/provider)
##   --replay=PATH             recording to play back at real speed
##   --record[=PATH]           opt-in: wrap the provider in a Recorder (privacy)
## Tests and the bot replace the provider with install().

const NODE_NAME := "InputHub"
const DEFAULT_RECORD_PATH := "user://tuning_session.jsonl"

## The window, as the game hears it (docs/specs/M5-2a.md §2).
signal back_pressed            ## Android Back (button or edge swipe)
signal went_away               ## the app left the screen: Home, recents, screen off
signal came_back               ## it is in front again

static var _instance: InputHub = null

var _away := false
var _awake: AwakeClock = null
var _keep_on := true                       ## what the screen was last told
var _screen_keeper: Callable = Callable()  ## tests put a recorder here
var _force_mobile := false                 ## tests: act as on a tablet

var _provider: InputProvider = null
var _last: InputProvider.Pointer = InputProvider.Pointer.new(0.0, 0.0, 0.0, false, true)
var _pressed := false


## The live hub, created on first call with a provider built from the CLI flags.
static func ensure(tree: SceneTree) -> InputHub:
	if _instance != null and is_instance_valid(_instance):
		return _instance
	var hub := _create(tree)
	hub._set_provider(_provider_from_flags(ScreenFit.stage_in_canvas(tree.root.get_visible_rect().size)))
	return hub


## Replace the provider (the old one is stopped, the new one started).
static func install(tree: SceneTree, provider: InputProvider) -> InputHub:
	var hub: InputHub = _instance
	if hub == null or not is_instance_valid(hub):
		hub = _create(tree)
	hub._set_provider(provider)
	return hub


## Stop the provider (a recording is flushed) and free the hub.
static func shutdown() -> void:
	var hub: InputHub = _instance
	_instance = null
	if hub == null or not is_instance_valid(hub):
		return
	if hub.is_inside_tree():
		hub.get_parent().remove_child(hub)   # _exit_tree stops the provider
	else:
		hub._stop_provider()
	hub.free()   # out of the tree already, so nothing is mid-callback on it


static func _create(tree: SceneTree) -> InputHub:
	var hub := InputHub.new()
	hub.name = NODE_NAME
	hub._awake = AwakeClock.new(GameConfig.new().load_from("res://config.cfg").screen_awake_seconds)
	# Scenes call this from _ready, while the root may still be setting up its
	# children, so the hub joins the tree at the end of the frame. drain() and
	# last() work before then; only live touch events need it in the tree.
	hub._attach.call_deferred(tree.root)
	_instance = hub
	return hub


func _attach(root: Node) -> void:
	if not is_inside_tree() and is_instance_valid(root):
		root.add_child(self)


static func _provider_from_flags(stage: Rect2) -> InputProvider:
	var kind := str(ProjectSettings.get_setting("shopkeeper/input/provider", "touch"))
	var replay_path := ""
	var record_path := ""
	var want_record := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--provider="):
			kind = arg.get_slice("=", 1)
		elif arg.begins_with("--replay="):
			replay_path = arg.get_slice("=", 1)
		elif arg == "--record":
			want_record = true
		elif arg.begins_with("--record="):
			want_record = true
			record_path = arg.get_slice("=", 1)

	var base: InputProvider
	if kind == "replay" and not replay_path.is_empty():
		base = ReplayProvider.new(replay_path, true)
	else:
		var tp := TouchProvider.new()
		tp.set_stage(stage)
		base = tp

	if want_record:
		if record_path.is_empty():
			record_path = DEFAULT_RECORD_PATH
		print("Shopkeeper: recording this session to %s" % record_path)
		return Recorder.new(base, record_path)
	return base


# ------------------------------------------------------------------ instance
func provider() -> InputProvider:
	return _provider


## Every Pointer since the previous drain, oldest first; [] when none.
func drain() -> Array:
	var out: Array = []
	_pressed = false
	if _provider == null:
		return out
	var was_down := _last.down
	var p: InputProvider.Pointer = _provider.poll()
	while p != null:
		out.append(p)
		if p.down and _awake != null:
			_awake.touched()
			_tell_screen()
		if p.down and not was_down:
			_pressed = true
		was_down = p.down
		_last = p
		p = _provider.poll()
	return out


## The latest sample ever seen; a default Pointer (0, 0, up, present) before any.
func last() -> InputProvider.Pointer:
	return _last


## True when the most recent drain held an up→down edge.
func pressed_this_frame() -> bool:
	return _pressed


func _ready() -> void:
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()


func _process(delta: float) -> void:
	if _awake != null:
		_awake.tick(delta)
		_tell_screen()


## Tell the screen only when keep_on() changes, and only on a tablet.
func _tell_screen() -> void:
	var want := _awake.keep_on()
	if want == _keep_on:
		return
	_keep_on = want
	if not (_force_mobile or OS.has_feature("mobile")):
		return
	if _screen_keeper.is_valid():
		_screen_keeper.call(want)
	else:
		DisplayServer.screen_set_keep_on(want)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back_pressed.emit()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_leave()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_return()


func is_away() -> bool:
	return _away


## Tests have no window.
func notify_for_test(what: int) -> void:
	_notification(what)


func _leave() -> void:
	if _away:
		return
	_away = true
	var tp := _touch_provider()
	if tp != null:
		tp.release_all()
	went_away.emit()


func _return() -> void:
	if not _away:
		return
	_away = false
	if _awake != null:
		_awake.touched()   # the first frame back carries the time away as its delta
		_tell_screen()
	came_back.emit()


func _input(event: InputEvent) -> void:
	var tp := _touch_provider()
	if tp != null:
		tp.feed_event(event)


func _exit_tree() -> void:
	_stop_provider()


func _set_provider(p: InputProvider) -> void:
	_stop_provider()
	_provider = p
	_last = InputProvider.Pointer.new(0.0, 0.0, 0.0, false, true)
	_pressed = false
	if _provider != null:
		_provider.start()
		if is_inside_tree():
			_on_viewport_resized()


func _stop_provider() -> void:
	if _provider != null:
		_provider.stop()


func _touch_provider() -> TouchProvider:
	if _provider is TouchProvider:
		return _provider as TouchProvider
	if _provider is Recorder and (_provider as Recorder).inner() is TouchProvider:
		return (_provider as Recorder).inner() as TouchProvider
	return null


## Tell the touch provider where the stage is. InputEvent positions reach _input
## in canvas units (the canvas_items / expand stretch is already applied: a
## 1280x800 window reports touches across 1920x1200), so the stage is given in
## canvas units too, not window pixels (docs/specs/M0-9.md, "Corrections").
func _on_viewport_resized() -> void:
	var tp := _touch_provider()
	if tp != null and is_inside_tree():
		tp.set_stage(ScreenFit.stage_in_canvas(get_viewport().get_visible_rect().size))
