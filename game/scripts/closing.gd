extends Node2D

## "Closing time" screen: the only ending. A sunset, a thank-you, the number of
## coins earned, and a big REPLAY target to go back to the title and play again.
## No win/lose — just a warm wrap-up after the fixed number of rounds (see
## docs/DESIGN.md: no fail state). The hidden parent-exit corner-hold works here
## too, so a grown-up can quit instead of replaying.
##
## TODO(Phase 3): painted sunset, all the customers waving, a spoken thank-you.

const DESIGN := Vector2(1920, 1080)
const TITLE_SCENE := "res://scenes/title.tscn"

const TARGET_CENTER := Vector2(DESIGN.x * 0.5, DESIGN.y * 0.80)
const TARGET_RADIUS := 130.0

var _done := false
var _corner: CornerHold
var _fill: ColorRect
var _bg: Sprite2D

var _hub: InputHub
var _provider_override: InputProvider = null
## Tests: the scene that would have been opened, and a flag to skip the real change.
var requested_scene := ""
var _no_scene_change := false


func _ready() -> void:
	# Children draw over _draw(); the backdrop sits behind it so the big target
	# stays visible. It covers the whole screen, not just the stage.
	var backdrop := StageBackdrop.build(self, AssetLibrary.background("shop_sunset"), true)
	_fill = backdrop[0]
	_bg = backdrop[1]

	_big_label("Closing time!", 150, 0.20, Color(0.3, 0.17, 0.12))
	_big_label("Thanks for helping at the shop!", 70, 0.40, Color(0.33, 0.22, 0.17))
	_big_label("%d coins earned" % SessionState.last_till, 80, 0.55, Color(0.5, 0.36, 0.1))

	var cfg := GameConfig.new().load_from("res://config.cfg")
	_corner = CornerHold.new(cfg.parent_exit_hold_seconds)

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
	queue_redraw()
	_hub.drain()
	if _hub.is_away():
		return
	var p := _hub.last()
	if _corner != null and _corner.update(p.x, p.y, p.down, delta):
		get_tree().quit()
		return
	# Only a fresh up→down edge acts, and a press in the parent-exit corner must
	# not also replay: let the hold resolve.
	if _hub.pressed_this_frame() and not _done and not _in_exit_corner(p.x, p.y):
		_done = true
		_go(TITLE_SCENE)


func _draw() -> void:
	# A big pulsing REPLAY target: a disc with two circling arrows (a loop glyph).
	var t := ViewClock.now()
	var pulse := 1.0 + sin(t * 2.4) * 0.05
	var r := TARGET_RADIUS * pulse
	draw_circle(TARGET_CENTER, r + 14.0, Color(1.0, 1.0, 1.0, 0.35))
	draw_circle(TARGET_CENTER, r, Color(0.95, 0.6, 0.25, 0.95))
	# A replay loop: an arc most of the way round, with an arrowhead.
	draw_arc(TARGET_CENTER, r * 0.55, deg_to_rad(-40), deg_to_rad(250), 40, Color(1, 1, 1, 0.98), r * 0.14)
	var head := TARGET_CENTER + Vector2(r * 0.55, 0).rotated(deg_to_rad(-40))
	var head_tri := PackedVector2Array([
		head + Vector2(-r * 0.16, -r * 0.02),
		head + Vector2(r * 0.08, -r * 0.22),
		head + Vector2(r * 0.14, r * 0.06),
	])
	draw_colored_polygon(head_tri, Color(1, 1, 1, 0.98))


func _big_label(text: String, font_size: int, y_frac: float, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.size = DESIGN
	l.position = Vector2(0, DESIGN.y * y_frac)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)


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


func _go(scene: String) -> void:
	requested_scene = scene
	if not _no_scene_change:
		get_tree().change_scene_to_file(scene)


func _in_exit_corner(x: float, y: float) -> bool:
	return _corner != null and x >= _corner.corner_x_min and y <= _corner.corner_y_max


## What the bot player can see here (docs/specs/M0-6.md): where the replay target is, 0..1.
func bot_observe() -> Dictionary:
	return {"screen": "closing", "again_at": TARGET_CENTER / DESIGN}
