extends Node2D

## Title screen. Shows the shop name (the one bit of on-screen text v1 allows) and
## a big, obvious START target a 4-year-old can't miss — a pulsing circle with a
## play triangle, centred low. A tap anywhere opens the shop (forgiving), but the
## target is where the eye goes. Builds its view in code so there are no scene
## node-path dependencies.
##
## The hidden parent-exit gesture (hold the top-right corner ~3s) also works here,
## so a grown-up can quit from the title without entering a round.
##
## TODO(Phase 3): real painted title art + a spoken "Let's play shop!" line.

const DESIGN := Vector2(1920, 1080)
const SHOP_SCENE := "res://scenes/shop.tscn"

const TARGET_CENTER := Vector2(DESIGN.x * 0.5, DESIGN.y * 0.64)
const TARGET_RADIUS := 190.0

var _started := false
var _corner: CornerHold
var _fill: ColorRect
var _bg: Sprite2D

var _hub: InputHub
var _config: GameConfig
var _config_override: GameConfig = null
var _provider_override: InputProvider = null
## Tests: the scene that would have been opened, and a flag to skip the real change.
var requested_scene := ""
var _no_scene_change := false


func _ready() -> void:
	# Children draw over _draw(); the backdrop sits behind it so the big target
	# stays visible. It covers the whole screen, not just the stage.
	var backdrop := StageBackdrop.build(self, AssetLibrary.background("shop"), true)
	_fill = backdrop[0]
	_bg = backdrop[1]

	var title := Label.new()
	title.text = "Shopkeeper"
	title.add_theme_font_size_override("font_size", 160)
	title.add_theme_color_override("font_color", Color(0.25, 0.18, 0.12))
	title.size = DESIGN
	title.position = Vector2(0, DESIGN.y * 0.16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	_config = _config_override if _config_override != null else GameConfig.new().load_from("res://config.cfg")
	_corner = CornerHold.new(_config.parent_exit_hold_seconds)

	# All input arrives through the hub (CLAUDE.md boundary 3). A test override
	# installs a fresh provider; otherwise the live hub carries over from the
	# previous scene, and whatever it gathered there is dropped so a press that
	# began on that scene cannot act here.
	if _provider_override != null:
		_hub = InputHub.install(get_tree(), _provider_override)
	else:
		_hub = InputHub.ensure(get_tree())
		_hub.drain()

	get_viewport().size_changed.connect(_on_screen_resized)
	_on_screen_resized()


func _process(delta: float) -> void:
	queue_redraw()   # keep the target pulsing
	_hub.drain()
	var p := _hub.last()
	if _corner != null and _corner.update(p.x, p.y, p.down, delta):
		get_tree().quit()
		return
	# Only a fresh up→down edge acts, and a press in the parent-exit corner must
	# not also start the game: let the hold resolve.
	if _hub.pressed_this_frame() and not _started and not _in_exit_corner(p.x, p.y):
		_started = true
		_pick_shop()
		_go(SHOP_SCENE)


func _draw() -> void:
	# A big pulsing start target: an outer ring, a filled disc, and a play triangle.
	var t := ViewClock.now()
	var pulse := 1.0 + sin(t * 2.4) * 0.05
	var r := TARGET_RADIUS * pulse
	draw_circle(TARGET_CENTER, r + 16.0, Color(1.0, 1.0, 1.0, 0.35))
	draw_circle(TARGET_CENTER, r, Color(0.33, 0.78, 0.42, 0.95))
	# Play triangle, nudged right so it looks centred.
	var s := r * 0.5
	var c := TARGET_CENTER + Vector2(s * 0.18, 0)
	var tri := PackedVector2Array([
		c + Vector2(-s * 0.5, -s * 0.7),
		c + Vector2(-s * 0.5, s * 0.7),
		c + Vector2(s * 0.75, 0),
	])
	draw_colored_polygon(tri, Color(1, 1, 1, 0.98))


## Center the 16:9 stage in whatever the screen shows and stretch the
## background over all of it (docs/specs/M0-9.md). Tests call it directly.
func fit_to(visible: Vector2) -> void:
	var stage := ScreenFit.stage_in_canvas(visible)
	position = stage.position
	StageBackdrop.fit(_fill, _bg, visible, stage.position)


func _on_screen_resized() -> void:
	if is_inside_tree():
		fit_to(get_viewport().get_visible_rect().size)


## Tests: use this provider instead of the live one (call before add_child).
func set_provider_override(p: InputProvider) -> void:
	_provider_override = p


## Tests: use this config instead of config.cfg (call before add_child).
func set_config_override(c: GameConfig) -> void:
	_config_override = c


## Which shop opens today (docs/specs/M2-4a.md): the one asked for, else any
## listed one but the last.
func _pick_shop() -> void:
	var dev := DevArgs.current()
	var rng := RandomNumberGenerator.new()
	if dev.get("bot", false):
		rng.seed = int(dev.get("bot_seed", 1))   # a bot session is repeatable
	else:
		rng.randomize()
	var content := Content.shared()
	SessionState.theme_id = ThemePick.next(content.theme_ids(true), content.theme_ids(),
		str(dev.get("theme", _config.theme)), SessionState.theme_id, rng)


func _go(scene: String) -> void:
	requested_scene = scene
	if not _no_scene_change:
		get_tree().change_scene_to_file(scene)


func _in_exit_corner(x: float, y: float) -> bool:
	return _corner != null and x >= _corner.corner_x_min and y <= _corner.corner_y_max


## What the bot player can see here (docs/specs/M0-6.md): where the start target is, 0..1.
func bot_observe() -> Dictionary:
	return {"screen": "title", "start_at": TARGET_CENTER / DESIGN}
