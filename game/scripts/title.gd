extends Node2D

## The start screen (docs/specs/M2-4b.md). One big picture button per shop; she
## touches one, a friendly voice names it, the card pops and that shop opens.
## No reading, no second step, no wrong choice. The word "Shopkeeper" is
## decoration only.
##
## With the `theme` knob at "any" there are no shop buttons: the old single
## pulsing start target opens a different shop each time (docs/specs/M2-4a.md).
##
## The hidden parent-exit gesture (hold the top-right corner ~3s) also works here,
## so a grown-up can quit from the title without entering a round.
##
## Input comes only from the InputHub (CLAUDE.md boundary 3); speech only through
## ShopAudio (boundary 4). Builds its view in code, so there are no scene
## node-path dependencies.

const DESIGN := Vector2(1920, 1080)
const SHOP_SCENE := "res://scenes/shop.tscn"

## The single start target, shown when the knob says "any".
const TARGET_CENTER := Vector2(DESIGN.x * 0.5, DESIGN.y * 0.64)
const TARGET_RADIUS := 190.0

const HELPER := 0                 ## speaker 0: the shopkeeper's helper voice, pitch 1.0
const CHOSEN_SCALE := 1.15
const OTHERS_FADE := 0.4
const MIN_WAIT := 0.6             ## seconds from the touch before the shop may open
const MAX_WAIT := 4.0             ## ... and at the latest
const HOP_PX := 24.0
const HOP_SECONDS := 0.25
const HOP_STAGGER := 0.15
const BOB_PX := 6.0
const BOB_SPEED := 2.2            ## radians per second


## One shop's button: a rounded card in the shop's colour, a white panel, and
## either the shop's own picture or three of its things. View only.
class ThemeButton extends Node2D:
	var size := Vector2.ZERO
	var color := Color.WHITE
	var hop := 0.0                ## tweened: how far up it is hopping now
	var body: Node2D

	func setup(p_size: Vector2, p_color: Color, picture: Texture2D, icons: Array) -> void:
		size = p_size
		color = p_color
		body = Node2D.new()
		add_child(body)
		var card := ThemeCard.new()
		card.size = size
		card.color = color
		body.add_child(card)
		var panel := Rect2(-size * 0.5 + Vector2(18, 18), size - Vector2(36, 36))
		if picture != null:
			var spr := Sprite2D.new()
			spr.texture = picture
			var room := panel.size - Vector2(40, 40)
			var s := minf(room.x / picture.get_width(), room.y / picture.get_height())
			spr.scale = Vector2(s, s)
			body.add_child(spr)
			return
		# The two side things first, so the middle one stands in front.
		var spots := [[1, -0.30, 150.0, 0.0], [2, 0.30, 150.0, 0.0], [0, 0.0, 170.0, 16.0]]
		for spot in spots:
			var i: int = spot[0]
			if i >= icons.size():
				continue
			var tex: Texture2D = icons[i]
			var spr := Sprite2D.new()
			spr.texture = tex
			var h: float = spot[2]
			var k := h / maxf(1.0, tex.get_height())
			spr.scale = Vector2(k, k)
			spr.position = Vector2(panel.size.x * float(spot[1]), float(spot[3]))
			body.add_child(spr)

	func set_bob(y: float) -> void:
		if body != null:
			body.position.y = y - hop



## The card behind a shop button: its colour, a soft shadow, a white panel.
class ThemeCard extends Node2D:
	var size := Vector2.ZERO
	var color := Color.WHITE

	func _draw() -> void:
		var outer := StyleBoxFlat.new()
		outer.bg_color = color
		outer.set_corner_radius_all(48)
		outer.set_border_width_all(4)
		outer.border_color = Style.OUTLINE
		outer.shadow_color = Color(Style.SHADOW.r, Style.SHADOW.g, Style.SHADOW.b, 0.30)
		outer.shadow_size = 22
		outer.shadow_offset = Vector2(8, 14)
		outer.anti_aliasing = true
		draw_style_box(outer, Rect2(-size * 0.5, size))
		var inner := StyleBoxFlat.new()
		inner.bg_color = Color(1, 1, 1, 0.92)
		inner.set_corner_radius_all(34)
		inner.anti_aliasing = true
		draw_style_box(inner, Rect2(-size * 0.5 + Vector2(18, 18), size - Vector2(36, 36)))


var _started := false
var _skip_delta := false
var _invite_held := false   ## the first invitation waits for the device voice (M5-2a §4.4)
var _corner: CornerHold
var _fill: ColorRect
var _bg: Sprite2D

var _hub: InputHub
var _config: GameConfig
var _config_override: GameConfig = null
var _provider_override: InputProvider = null
var _speech_override: ShopAudio.SpeechBackend = null
var _fixture_state: Dictionary = {}
var _audio: ShopAudio
var _content: Content

var _shown := PackedStringArray()     ## theme ids with a button, in order
var _rects: Array = []                ## their rects, 0..1 stage units
var _buttons: Array = []              ## ThemeButton, same order
var _chosen := -1
var _since_choice := 0.0
var _quiet := 0.0                     ## seconds with no touch
var _frozen := false                  ## a fixture holds the picture still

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
	title.text = "Shopkeeper"   # decoration: nothing here needs reading
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(0.25, 0.18, 0.12))
	title.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.88))
	title.add_theme_constant_override("outline_size", 18)
	title.size = Vector2(DESIGN.x, 120)
	title.position = Vector2(0, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	_config = _config_override if _config_override != null else GameConfig.new().load_from("res://config.cfg")
	_corner = CornerHold.new(_config.parent_exit_hold_seconds)
	_content = Content.shared()

	var dev := DevArgs.current()
	var wanted := str(dev.get("theme", _config.theme))
	_shown = ThemePick.shown_themes(_content.theme_ids(true), wanted, _content.theme_ids())
	if not _shown.is_empty():
		_rects = ThemePick.button_rects(_shown.size())
		_build_buttons()

	_audio = ShopAudio.new()
	add_child(_audio)
	_audio.config(_config)
	if _speech_override != null:
		_audio.set_speech_backend(_speech_override)

	# All input arrives through the hub (CLAUDE.md boundary 3). A test override
	# installs a fresh provider; otherwise the live hub carries over from the
	# previous scene, and whatever it gathered there is dropped so a press that
	# began on that scene cannot act here.
	if _provider_override != null:
		_hub = InputHub.install(get_tree(), _provider_override)
	else:
		_hub = InputHub.ensure(get_tree())
		_hub.drain()
	_hub.went_away.connect(_on_went_away)

	get_viewport().size_changed.connect(_on_screen_resized)
	_on_screen_resized()

	if not _fixture_state.is_empty():
		apply_fixture(_fixture_state)
	elif _audio.speech_warming():
		# On a tablet the speech engine wakes in the background: asked now, the
		# line would be silent. The buttons are live meanwhile (at most 4 s).
		_invite_held = true
	else:
		_invite()


func _exit_tree() -> void:
	if _hub != null and is_instance_valid(_hub) and _hub.went_away.is_connected(_on_went_away):
		_hub.went_away.disconnect(_on_went_away)


## The app left the screen (docs/specs/M5-2a.md): nothing goes on talking. A
## finger still down starts nothing later: only a fresh press edge acts here.
func _on_went_away() -> void:
	_audio.stop_speech()


func _process(delta: float) -> void:
	queue_redraw()   # keep the single target pulsing
	_animate_idle()
	if _hub.is_away():
		_hub.drain()   # no clocks while away: no invitation said to an empty room
		_skip_delta = true
		return
	if _skip_delta:
		_skip_delta = false
		delta = 0.0
	if _invite_held and not _audio.speech_warming():
		_invite_held = false
		_quiet = 0.0
		_invite()
	var press := _first_press(_hub.last().down, _hub.drain())
	var p := _hub.last()
	if _corner != null and _corner.update(p.x, p.y, p.down, delta):
		get_tree().quit()
		return
	if _frozen:
		return
	if _chosen >= 0:
		_since_choice += delta
		if (_since_choice >= MIN_WAIT and not _audio.is_speaking()) or _since_choice >= MAX_WAIT:
			_go(SHOP_SCENE)
		return
	if _started:
		return
	# Only a fresh up→down edge acts, and a press in the parent-exit corner must
	# not also start the game: let the hold resolve.
	if press != null and not _in_exit_corner(press.x, press.y):
		_quiet = 0.0
		_on_press(Vector2(press.x, press.y))
		return
	if p.down:
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet >= _config.idle_repeat_seconds:
		_quiet = 0.0
		_invite(true)


func _draw() -> void:
	if not _shown.is_empty():
		return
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


## The first up→down edge among this frame's samples, or null. Where she
## pressed, not where the finger is now: a press, a lift and a second press can
## all arrive between two frames, and the first one counts.
static func _first_press(was_down: bool, samples: Array) -> InputProvider.Pointer:
	for s in samples:
		var p: InputProvider.Pointer = s
		if p.down and not was_down:
			return p
		was_down = p.down
	return null


# ------------------------------------------------------------------ choosing
func _on_press(at: Vector2) -> void:
	if _shown.is_empty():
		# The single start target: a tap anywhere opens a shop (forgiving).
		_started = true
		_pick_shop()
		_go(SHOP_SCENE)
		return
	var i := ThemePick.button_at(_rects, at)
	if i < 0:
		# Not on a shop: everything hops to show where to touch. Nothing is
		# chosen and nothing is said.
		_audio.play("pop")
		_hop_all()
		return
	_choose(i)


func _choose(i: int) -> void:
	_invite_held = false   # she has already chosen
	_chosen = i
	_since_choice = 0.0
	SessionState.theme_id = _shown[i]
	_show_chosen(i, true)
	_audio.play("pop")
	# Queued: if the invitation is still being said it finishes first.
	_audio.say("theme_" + _shown[i], HELPER)


func _show_chosen(i: int, animated: bool) -> void:
	for k in _buttons.size():
		var b: ThemeButton = _buttons[k]
		var scale_to := Vector2.ONE * (CHOSEN_SCALE if k == i else 1.0)
		var alpha := 1.0 if k == i else OTHERS_FADE
		if k == i:
			b.z_index = 1
		if animated and is_inside_tree():
			var t := create_tween().set_parallel(true)
			t.tween_property(b, "scale", scale_to, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(b, "modulate:a", alpha, 0.18)
		else:
			b.scale = scale_to
			b.modulate.a = alpha


## "Let's open a shop!" and the buttons hop one after another. Said again after
## every quiet spell, never stacked.
func _invite(again: bool = false) -> void:
	if again:
		_audio.say_once("title_pick", HELPER)
	else:
		_audio.say("title_pick", HELPER)
	_hop_all()


func _hop_all() -> void:
	if not is_inside_tree():
		return
	for k in _buttons.size():
		var b: ThemeButton = _buttons[k]
		var t := create_tween()
		t.tween_interval(HOP_STAGGER * k)
		t.tween_property(b, "hop", HOP_PX, HOP_SECONDS * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(b, "hop", 0.0, HOP_SECONDS * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _animate_idle() -> void:
	var t := ViewClock.now()
	for k in _buttons.size():
		var b: ThemeButton = _buttons[k]
		b.set_bob(sin(t * BOB_SPEED + PI * 0.5 * k) * BOB_PX)


func _build_buttons() -> void:
	for k in _shown.size():
		var id := _shown[k]
		var r: Rect2 = _rects[k]
		var b := ThemeButton.new()
		b.name = "Theme_" + id
		b.position = r.get_center() * DESIGN
		var th := _content.theme(id)
		var col := Color.from_string(str(th.get("color", "#C98B4A")), Color("#C98B4A"))
		var picture: Texture2D = null
		if AssetLibrary.has_sprite("theme_" + id):
			picture = AssetLibrary.texture("theme_" + id)
		var icons: Array = []
		for item_id in _content.theme_icons(id):
			icons.append(AssetLibrary.texture("item_" + item_id))
		b.setup(r.size * DESIGN, col, picture, icons)
		add_child(b)
		_buttons.append(b)


# ------------------------------------------------------------------- fixtures
## Fixture keys (any state holds the picture still; nothing is said and no
## scene opens): "still": true — the screen as it arrives; "chosen": int — that
## button shown chosen, the others faded.
func apply_fixture(state: Dictionary) -> void:
	_frozen = true
	if state.has("chosen") and not _buttons.is_empty():
		var i := clampi(int(state["chosen"]), 0, _buttons.size() - 1)
		_show_chosen(i, false)


func set_fixture_state(state: Dictionary) -> void:
	_fixture_state = state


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


## Tests: use this voice instead of the device's (call before add_child).
func set_speech_override(b: ShopAudio.SpeechBackend) -> void:
	_speech_override = b


func audio() -> ShopAudio:
	return _audio


## The theme ids that have a button, in order (empty with the single target).
func shown_themes() -> PackedStringArray:
	return _shown


func button_rects() -> Array:
	return _rects


func buttons() -> Array:
	return _buttons


## Which shop opens with the single start target (docs/specs/M2-4a.md): the
## one asked for, else any listed one but the last.
func _pick_shop() -> void:
	var dev := DevArgs.current()
	var rng := RandomNumberGenerator.new()
	if dev.get("bot", false):
		rng.seed = int(dev.get("bot_seed", 1))   # a bot session is repeatable
	else:
		rng.randomize()
	SessionState.theme_id = ThemePick.next(_content.theme_ids(true), _content.theme_ids(),
		str(dev.get("theme", _config.theme)), SessionState.theme_id, rng)


func _go(scene: String) -> void:
	if requested_scene != "":
		return
	_started = true
	requested_scene = scene
	if not _no_scene_change:
		get_tree().change_scene_to_file(scene)


func _in_exit_corner(x: float, y: float) -> bool:
	return _corner != null and x >= _corner.corner_x_min and y <= _corner.corner_y_max


## What the bot player can see here (docs/specs/M0-6.md): where to touch, 0..1.
func bot_observe() -> Dictionary:
	var themes: Array = []
	for k in _shown.size():
		themes.append({"id": _shown[k], "at": (_rects[k] as Rect2).get_center()})
	var start: Vector2 = themes[0]["at"] if not themes.is_empty() else TARGET_CENTER / DESIGN
	return {"screen": "title", "start_at": start, "themes": themes}
