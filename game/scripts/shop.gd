extends Node2D

## The playable shop: the view and wiring over the pure pieces. It owns a
## Session (the rules: a plan of activities, each answering "carry this to
## there"; serving customers is the first, docs/specs/M2-3.md), a Zones (the geometry), a Select (the gesture state
## machine), an InputProvider (the finger/replay), an Attract (the idle pause)
## and a CornerHold (the parent-exit gesture), and turns their events into
## sprites, tweens, confetti and sound. All the actual GAME logic lives in those
## pieces so it can be tested headless; this file is deliberately just "draw what
## the model says and animate the transitions".
##
## Everything variable comes from config.cfg via GameConfig — interaction mode,
## hit-box size, drop-zone size, rounds, items on shelf, hints, voice speed,
## attract idle timeout, parent-exit hold — nothing here is a hard-coded number.
##
## Assets are fetched BY SLUG through AssetLibrary, so Phase 3's real art/voice
## is a drop-in (see docs/DESIGN.md "Asset naming contract").
##
## Input comes from the InputHub (game/input/input_hub.gd), which owns the
## provider and its CLI flags and outlives scene changes. Tests inject a
## provider/config/seed directly before the node enters the tree.

const DESIGN := Vector2(1920, 1080)
const CLOSING_SCENE := "res://scenes/closing.tscn"
const ITEM_TEX_SIZE := 256.0
const ITEM_DISPLAY_PX := 180.0

# The order bubble (docs/specs/M0-4.md), in design pixels.
const BUBBLE_SIZE := Vector2(440, 300)
const BUBBLE_TOP := 60.0
const BUBBLE_FULL_STRIP := 480.0     ## on a narrower strip the body is the strip less the margin
const BUBBLE_STRIP_MARGIN := 40.0
const BUBBLE_Z := 5                  ## above the customer, below a held item (10)
const CUSTOMER_HEAD_UP := 200.0      ## the tail points this far above the customer's middle
const HOP_PX := 24.0
const COINS_IN_ROW := 10
const TILL_PLATE := Vector2(164, 84)     ## coin picture and count, right end of the counter
const TILL_MARGIN := 16.0                ## from the counter's end, and from the coin row
const TILL_ICON_PX := 60.0

# Customers coming and going (docs/specs/M2-5.md). M4-2a moves these to Pace.
const SLIDE_OFF_X := -300.0          ## where a served customer slides out to
const SLIDE_OUT := 0.3
const SLIDE_IN := 0.35
const GIGGLE_SECONDS := 0.4

# --- injected-before-_ready hooks (tests set these; live play leaves them null) ---
var _provider_override: InputProvider = null
var _config_override: GameConfig = null
var _model_seed: int = 0
var _theme_override := ""
var _fixture_state: Dictionary = {}
## A plan given by a test or a fixture; [] = none (docs/specs/M3-4.md).
var _plan_override: Array = []
## Tests set this so reaching closing time does not change the real scene.
var _no_scene_change := false
## The last thank-you is never cut off by the closing screen (docs/LEARNING.md
## §5 rule 8): the shop waits for the line, this long at most. M4-2b moves the
## number to Pace and puts the shutter after the wait.
const CLOSE_SPEECH_LIMIT := 3.0
var _close_wait := -1.0      # 0 or more while the shop waits to close
var _close_asked := false

var _config: GameConfig
var _zones: Zones
var _session: Session
var _activity_index := 0    ## which plan entry the view was built for
var _select: Select
var _hub: InputHub
## A finger still down from the previous scene is ignored until it lifts.
var _ignore_until_up := false
var _skip_delta := false     ## the next frame's delta is the time away: do not count it

var _attract: Attract
var _corner: CornerHold
## Help inside a turn (docs/specs/M2-6.md): the quiet clock, and the look worked
## out by _update_hints() and drawn every frame by _animate_idle().
var _help: TurnHelp
var _press_down := false               ## the last present sample's `down`, for press edges
var _look: Dictionary = {}             ## TurnHelp.shown(...) as applied
var _look_source := -1                 ## the right thing's slot for that look
var _look_dest := -1                   ## the right place, while the help is on the places (M3-4)
var _back := 0.0                       ## 0 on the shelf .. 1 stepped back (the others, at full help)
var _back_tween: Tween = null

var _audio: ShopAudio
var _content: Content
var _bg: Sprite2D
var _fill: ColorRect
var _boards: ShelfBoards
var _customer: Sprite2D
var _bubble: OrderBubble
var _prompt: Prompt = Prompt.new()   ## what the customer at the counter is asking for
var _customer_tween: Tween = null   ## the one customer motion running: hop, move, giggle or slide
var _customer_base := Vector2.ONE   ## the customer's scale at rest
var _till_label: Label
var _till_plate: Panel
var _till_icon: Sprite2D
var _coins_root: Node2D
var _confetti: CPUParticles2D
var _shelf_sprites: Array[Sprite2D] = []

# Depth and motion (docs/specs/M1-4a.md, docs/STYLE_GUIDE.md §5, §7, §8).
var _shadows: Array[Sprite2D] = []      ## one per shelf sprite, same index
var _shadow_fade: Array[float] = []     ## 1.0, or fading during a hand-over
var _customer_shadow: Sprite2D
var _glow: Sprite2D                     ## the pool of light behind the customer
var _glow_base := Vector2.ONE
var _glow_level := 0                    ## 0 rest, 1 near, 2 over
var _glow_tween: Tween = null
var _carry := CarryPose.new()
var _carry_slot := -1                   ## the thing the pose is driving
var _carry_frozen := false              ## fixtures hold a pose still
var _delivered_slot := -1               ## the thing flying to the customer
var _return_tween: Tween = null
var _return_slot := -1                  ## the thing floating home

# Counting orders (docs/specs/M3-2.md). What the shelf shows is remembered here,
# so nothing drawn per frame asks the activity, which may already describe the
# next turn while this one is being celebrated.
var _halos: Array[Sprite2D] = []        ## the hint's halo, one per place, behind the things
var _drawn: PackedStringArray = []      ## the slug drawn at each place; "" = empty
var _drawn_scale: Array[float] = []     ## the source's scale drawn at each place
var _drawn_turn := false                ## this shelf's turn has a Turn
var _refreshed_once := false
var _pop_mul: Array[float] = []         ## 0.6 .. 1.0 while a place pops in
var _pop_tweens: Array = []
var _look_also := PackedInt32Array()    ## other sources just as right (the rest of a pile)
var _more_wait := false                 ## after a "more": input back once the count catches up
var _leaving_slot := -1                 ## after a counted last one: leave once nothing waits
var _stay := false                      ## this hand-over's customer waits for the count
# An activity's places (docs/specs/M3-4.md): one BinView per destination that has
# a rect, and the delivery crate, in one layer right above the pool of light.
var _places_root: Node2D
var _bins: Array = []                   ## BinView, by dest index; empty on serving
var _crate: Sprite2D
var _blocked_dests := PackedInt32Array()   ## places the help has stepped back
var _places_built := false
var _places_tween: Tween = null
const CRATE_PX := 260.0
const PLACE_INSET := 0.015              ## the picture inside its column, each side
const PLACE_TOP := 0.12
const PLACE_BOTTOM := 0.54
const PLACES_FADE := 0.25
const POP_OUT_SECONDS := 0.25

# Attract-mode overlay (dim + a waving shopkeeper); hidden during play.
var _attract_overlay: Node2D
var _attract_dim: ColorRect
var _attract_keeper: Sprite2D
var _keeper_home: Vector2 = Vector2.ZERO

var _held_slot := -1
var _busy := false          ## true during the success celebration (ignores input)
var _coins_placed := 0
var _customer_no := 1       ## which customer is at the counter (an id from data/customers.json)

# Latest known pointer, kept so the parent-exit hold can accumulate across frames
# where a perfectly still finger emits no new events.
var _last_x := 0.0
var _last_y := 0.0
var _last_down := false


# ---- test injection (call before add_child) ----
func set_provider_override(p: InputProvider) -> void: _provider_override = p
func set_config_override(c: GameConfig) -> void: _config_override = c
func set_model_seed(s: int) -> void: _model_seed = s
## Which shop this is, whatever the title picked (tests, fixtures).
func set_theme_override(id: String) -> void: _theme_override = id
## A named state to build once ready (dev fixtures; see apply_fixture below).
func set_fixture_state(state: Dictionary) -> void: _fixture_state = state
## The plan to play, whatever the knobs say (tests, fixtures); [] = none. Call
## before add_child, like set_config_override.
func set_plan_override(plan: Array) -> void: _plan_override = plan.duplicate(true)
## The scene's sound service (tests inject a fake voice and read the spoken log).
func audio() -> ShopAudio: return _audio
## Read-only looks for tests and dev tools.
## The serving rules, when the current activity is serving (else null).
func model() -> ShopModel:
	var act := _session.current() if _session != null else null
	return (act as ServeActivity).model() if act is ServeActivity else null
func session() -> Session: return _session
func shelf_sprite(slot: int) -> Sprite2D: return _shelf_sprites[slot]
func bubble() -> OrderBubble: return _bubble
func shelf_shadow(slot: int) -> Sprite2D: return _shadows[slot]
func shelf_halo(slot: int) -> Sprite2D: return _halos[slot]
func shelf_boards() -> ShelfBoards: return _boards
func customer_shadow() -> Sprite2D: return _customer_shadow
func glow() -> Sprite2D: return _glow
func carry_pose() -> CarryPose: return _carry
## The BinViews of the current activity, by dest index; [] on serving.
func bins() -> Array: return _bins
## Hidden when the current activity has no crate.
func crate() -> Sprite2D: return _crate


func _ready() -> void:
	var dev := DevArgs.current()
	_config = _config_override if _config_override != null else GameConfig.new().load_from("res://config.cfg")
	if _config_override == null and dev.has("mode"):
		_config.set_overrides({"interaction_mode": dev["mode"]})
	if _config_override == null and dev.has("skills"):
		_config.set_overrides({"order_skills": dev["skills"]})
	if _config_override == null and dev.has("activities"):
		_config.set_overrides({"activities": dev["activities"]})
	if _model_seed == 0 and dev.get("bot", false):
		_model_seed = int(dev.get("bot_seed", 1))   # a bot session is repeatable
	_zones = Zones.new(_config.items_on_shelf, _config.hit_box_size, _config.drop_zone_size)
	_content = Content.shared()
	ShopAudio.set_pitches(_content.pitches())
	# Which skill comes first follows the sessions played since launch; tests and
	# fixtures always start at 0 (docs/specs/M3-2.md).
	var offset := 0
	if _config_override == null and _fixture_state.is_empty():
		offset = SessionState.sessions_started
		SessionState.sessions_started += 1
	_session = Session.new(_plan_for(dev, offset), _content, _config, _model_seed, _wanted_theme())
	_session.start()
	_activity_index = _session.activity_index()
	_layout_for(_session.current())

	_select = Select.new(_zones, _config.interaction_mode)
	_select.item_grabbed.connect(_on_item_grabbed)
	_select.item_moved.connect(_on_item_moved)
	_select.item_released.connect(_on_item_released)
	_select.customer_tapped.connect(_on_customer_tapped)

	# The attract pause never comes before the wiggle (docs/specs/M2-6.md).
	_attract = Attract.new(maxf(_config.attract_idle_seconds, 2.5 * _config.idle_repeat_seconds))
	_help = TurnHelp.new(_config.idle_repeat_seconds)
	_corner = CornerHold.new(_config.parent_exit_hold_seconds)

	_audio = ShopAudio.new()
	add_child(_audio)
	_audio.config(_config)

	_build_view()
	_present_turn()

	if _provider_override != null:
		_hub = InputHub.install(get_tree(), _provider_override)
	else:
		# The live hub carries over from the title: drop what it gathered there,
		# and a finger still down from the start tap must lift before it plays.
		_hub = InputHub.ensure(get_tree())
		_hub.drain()
		_ignore_until_up = _hub.last().down
	_hub.went_away.connect(_on_went_away)
	_hub.came_back.connect(_on_came_back)
	get_viewport().size_changed.connect(_on_screen_resized)
	_on_screen_resized()
	if not _fixture_state.is_empty():
		apply_fixture(_fixture_state)


## The plan, until M3-9 plans whole sessions (docs/specs/M3-4.md): a plan given
## by a test or a fixture; else --plan; else serving with one visit in the middle
## to an activity the knob allows and this shop can play; else serving alone.
func _plan_for(dev: Dictionary, offset: int) -> Array:
	if not _plan_override.is_empty():
		return _plan_override
	if _config_override == null and dev.get("plan") is Array and not (dev["plan"] as Array).is_empty():
		var plan: Array = (dev["plan"] as Array).duplicate(true)
		var serving := 0
		for e in plan:
			if e["activity"] == "serve":
				serving += int(e["turns"])
		# Its serving blocks take their skills from one SkillMix block, cut up in order.
		var mix := SkillMix.block(serving, _config.order_skills, offset)
		var at := 0
		for e in plan:
			if e["activity"] == "serve":
				e["skills"] = mix.slice(at, at + int(e["turns"]))
				at += int(e["turns"])
		return plan
	var theme := _wanted_theme()
	var eligible := PackedStringArray()
	for name in _config.activities:
		if Session.KINDS.has(name) and (Session.KINDS[name].new() as Activity).playable(_content, theme, _config):
			eligible.append(name)
	if eligible.is_empty():
		return Session.default_plan(_config, offset)
	var it := eligible[posmod(offset, eligible.size())]
	return Session.default_plan(_config, offset, {"activity": it, "turns": Session.turns_for(it, _content, maxi(1, _config.fixed_level))})
## The shop to open: an override, else what the title picked, else the corner shop.
func _wanted_theme() -> String:
	if _theme_override != "":
		return _theme_override
	return SessionState.theme_id if SessionState.theme_id != "" else ThemePick.FALLBACK


## The open shop's wall: its own picture when the file is there, else the
## corner shop's (and with neither, StageBackdrop's flat fill).
func _background_slug() -> String:
	var want := str(_content.theme(_session.theme_id()).get("background", ""))
	if want != "" and AssetLibrary.has_background(want):
		return want
	return "shop"


func _theme_color() -> Color:
	var hex := str(_content.theme(_session.theme_id()).get("color", "#C98B4A"))
	return Color.from_string(hex, Color("#C98B4A"))


## Center the 16:9 stage in whatever the screen shows and stretch the
## background over all of it (docs/specs/M0-9.md). Tests call it directly.
func fit_to(visible: Vector2) -> void:
	var stage := ScreenFit.stage_in_canvas(visible)
	position = stage.position
	StageBackdrop.fit(_fill, _bg, visible, stage.position)
	if _attract_dim != null:
		# The attract dim covers the whole screen too.
		_attract_dim.position = -stage.position
		_attract_dim.size = visible


func _on_screen_resized() -> void:
	if is_inside_tree():
		fit_to(get_viewport().get_visible_rect().size)


# ---------------------------------------------------------------- dev fixtures
## Put the shop into a named moment without playing up to it (the screenshot
## harness, docs/specs/M0-5.md). No tweens, no sound effects; rules still go
## through the model. Keys, all optional, applied in this order:
##   "activity": { "id", "level", "by", "done", "wrong" }   an activity that is not
##                          serving (docs/specs/M3-4.md; Fixtures.instantiate gives the
##                          plan): the first `done` things put in their right places,
##                          then `wrong` wrong tries on the thing now out. With it only
##                          "quiet_step" and "held" (its slot given: 0) are read as well
##   "turn": { "skill", "level", "item", "n", "got", "color", "size", "shape" }   made by
##                          TurnMaker (rng seeded with the shop's seed) and shown
##   "order_slot": int      the customer asks for the item in this slot
##   "rounds_done": int     that many correct deliveries already made; coins drawn
##   "wrong_attempts": int  that many wrong items already offered
##   "customer": int        that customer is at the counter, asking the same order
##   "move_t": float        the customer held at that point of their happy move
##   "quiet_step": int      the help's quiet step (2 = the right thing wiggles);
##                          then, key or no key, the help's look is put on at once
##   "held": { "slot": int, "at": [x, y], "tilt_deg": float }   an item shown
##                          lifted at a 0..1 position, leaning (frozen); slot -1
##                          means the item that was asked for
##   "attract": bool        the attract pause is on
##   "bubble_pulse": bool   the order bubble drawn at the top of its pulse
func apply_fixture(state: Dictionary) -> void:
	if state.has("activity"):
		_apply_activity_fixture(state)
		return
	var m := model()
	if m == null:
		return   # the fixtures picture serving
	if state.has("turn") and _session.current() is ServeActivity:
		var td: Dictionary = state["turn"]
		var rng := RandomNumberGenerator.new()
		rng.seed = _model_seed
		var t := TurnMaker.make(str(td.get("skill", "count")), int(td.get("level", 1)), _content, _session.theme_id(), rng, td)
		if t != null:
			(_session.current() as ServeActivity).force_turn(t)
			_audio.stop_speech()
			_show_turn()
	if state.has("order_slot"):
		m.new_customer(int(state["order_slot"]))
		_audio.stop_speech()   # the order spoken on _ready is no longer the order
		_present_turn()
	if state.has("rounds_done"):
		# Never play into closing time: that is the closing scene's picture.
		var n := clampi(int(state["rounds_done"]), 0, m.rounds_total - 1)
		for i in n:
			m.deliver(m.order_slot())
			_spawn_coin(false)
		_update_till()
		_refresh_shelf()
		_audio.stop_speech()
		_present_turn()
	if state.has("wrong_attempts") and m.items_on_shelf > 1:
		var wrong := (m.order_slot() + 1) % m.items_on_shelf
		for i in maxi(0, int(state["wrong_attempts"])):
			m.deliver(wrong)
	if state.has("customer"):
		m.set_customer(int(state["customer"]))
		_audio.stop_speech()
		_present_turn()
	if state.has("move_t"):
		var kind := str(_content.customer(m.customer_id()).get("move", "hop"))
		_pose_customer(CustomerMoves.pose(kind, float(state["move_t"])))
		_animate_depth(0.0)
	# After every block that calls _present_turn() (which sets the quiet clock back).
	if state.has("quiet_step"):
		_help.set_quiet_step(int(state["quiet_step"]))
	_update_hints(true)
	_animate_idle(0.0)
	if state.has("held"):
		_apply_held(state["held"], m.order_slot())
	if state.get("attract", false):
		_attract.notice_absent()
	if state.get("bubble_pulse", false):
		_bubble.hold_at_peak()


## The "activity" key of apply_fixture.
func _apply_activity_fixture(state: Dictionary) -> void:
	var ad: Dictionary = state["activity"]
	var act := _session.current()
	if not _has_places(act):
		return
	var done := clampi(int(ad.get("done", 0)), 0, maxi(0, act.progress().y - 1))   # never the last thing
	for i in done:
		_session.place(0, int(act.hint().get("dest", -1)))
	for i in maxi(0, int(ad.get("wrong", 0))):
		_session.place(0, (int(act.hint().get("dest", 0)) + 1) % act.dests().size())
	_audio.stop_speech()
	var ds := act.dests()
	for j in mini(ds.size(), _bins.size()):
		(_bins[j] as BinView).set_holds(ds[j].get("holds", []))
	_refresh_shelf()
	_present_turn()
	if state.has("quiet_step"):
		_help.set_quiet_step(int(state["quiet_step"]))
	_update_hints(true)
	_animate_idle(0.0)
	if state.has("held"):
		_apply_held(state["held"], 0)


## The "held" key of apply_fixture: a thing shown lifted, frozen.
func _apply_held(held: Dictionary, asked_slot: int) -> void:
	var slot := int(held.get("slot", -1))
	if slot < 0:
		slot = asked_slot
	var at: Array = held.get("at", [0.5, 0.5])
	if slot >= 0 and slot < _shelf_sprites.size() and at.size() >= 2:
		var pos := Vector2(float(at[0]), float(at[1]))
		_held_slot = slot
		_shelf_sprites[slot].z_index = 10
		_shelf_sprites[slot].position = pos * DESIGN
		_carry_slot = slot
		_carry.snap(true)
		_carry.tilt = deg_to_rad(float(held.get("tilt_deg", 0.0)))
		_carry_frozen = true
		_shadows[slot].z_index = 9
		_update_drop_highlight(pos)
		_animate_depth(0.0)


# ---------------------------------------------------------------- bot player
## What a child could see, for the bot player (docs/specs/M0-6.md). Positions
## are 0..1 stage coordinates. "prompt" is what the bubble shows and "sources"
## are the pictures on the shelf; which one is right is left to the bot.
func bot_observe() -> Dictionary:
	var act := _session.current()
	var sources: Array = []
	for src in act.sources():
		var i := int(src["slot"])
		sources.append({"slot": i, "sprite": src["sprite"], "at": _zones.slot_center(i), "blocked": _select.is_blocked(i),
			"scale": float(src.get("scale", 1.0))})
	var dests: Array = []
	for d in act.dests():
		var j := int(d["slot"])
		dests.append({"slot": j, "sprite": d["sprite"], "at": _zones.dest_rect(j).get_center(), "blocked": _blocked_dests.has(j)})
	# The place the growing help would show, when the hint is on a place (M3-4).
	var h := act.hint()
	var on_place := str(h.get("on", "source")) == "dest" and not sources.is_empty()
	return {
		"screen": "shop",
		"busy": _busy,
		"attracting": _attract.is_attracting(),
		"mode": _select.mode(),
		"held": _select.held_slot(),
		"prompt": _bubble.shown_sprites(),
		"wanted": _wanted_pictures(act.prompt()),
		"sources": sources,
		"dests": dests,
		"dest_at": _customer_pos() / DESIGN,
		"till": _session.till(),
		"turns_done": _session.turns_done(),
		"match": int(h.get("dest", -1)) if on_place else -1,
		"rounds_total": _session.turns_total(),
		"wrong_total": _session.wrong_total,
		"steps": _session.steps(),
	}


## The prompt's entries a child is still asked for (docs/specs/M3-3.md): not faded
## and not yet full. [{ "sprite", "scale" }]
func _wanted_pictures(p: Prompt) -> Array:
	var out: Array = []
	if p == null:
		return out
	for pic in p.pictures:
		var d := pic as Dictionary
		if bool(d.get("faded", false)) or int(d.get("got", 0)) >= int(d.get("count", 1)):
			continue
		out.append({"sprite": str(d.get("sprite", "")), "scale": float(d.get("scale", 1.0))})
	return out


func _exit_tree() -> void:
	if _hub != null and is_instance_valid(_hub):
		if _hub.went_away.is_connected(_on_went_away):
			_hub.went_away.disconnect(_on_went_away)
		if _hub.came_back.is_connected(_on_came_back):
			_hub.came_back.disconnect(_on_came_back)


# ------------------------------------------------- Home and back (docs/specs/M5-2a.md)
## The app left the screen: nothing goes on talking, and a carried thing goes
## home quietly, never delivered by the lift the system makes up.
func _on_went_away() -> void:
	_audio.stop_speech()
	var slot := _select.cancel()
	_select.reset()
	if slot >= 0:
		_set_drop_highlight(false, false)
		_held_slot = -1
		if slot < _shelf_sprites.size():
			_return_to_slot(slot, false)
	_hub.drain()   # the lift release_all() queued, and anything before it
	_ignore_until_up = _hub.last().down
	_press_down = _hub.last().down
	# Everything stands still while she is away: this node's tweens and its
	# children stop with it, so no hand-over in flight says a line or plays a
	# sound to an empty room (Android goes on drawing frames until onStop).
	process_mode = Node.PROCESS_MODE_DISABLED


func _on_came_back() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	_skip_delta = true
	# A lift that arrived while away was drained unseen: read the finger again.
	_hub.drain()
	_ignore_until_up = _hub.last().down
	_press_down = _hub.last().down
	# A counted hand-over was waiting for lines that went_away dropped.
	_pump_waits()
	# Coming back is a fresh start for the quiet clocks: the order is about to
	# be said, so the quiet repeat must not say it again a moment later.
	_help.reset()
	if not _attract.is_attracting():
		_attract.notice_activity()
	_welcome_back()


## The order once more, with the bubble's pulse: on coming back, and on waking
## from the attract pause. Nothing during a hand-over or the attract pause.
func _welcome_back() -> void:
	if _busy or _attract.is_attracting() or _prompt.is_empty():
		return
	_audio.say_once(_prompt.line_slug, _customer_no)
	_bubble.pulse()


# ---------------------------------------------------------------- per-frame pump
func _process(delta: float) -> void:
	if _hub.is_away():
		# Nothing runs while she is away: no clocks, no gestures. A thing sent
		# home still settles upright (a desktop that only lost focus).
		_hub.drain()
		_animate_depth(delta)
		return
	if _skip_delta:
		# The first frame after coming back carries the whole time away.
		_skip_delta = false
		delta = 0.0
	_pump_provider(delta)
	_pump_waits()
	_animate_idle(delta)
	_animate_depth(delta)
	_update_attract(delta)
	_update_help(delta)
	_update_close(delta)


## The two waits of a counted hand-over (docs/specs/M3-2.md). After a "more":
## input comes back once at most one line waits, so no number is dropped. After
## the last one: the customer leaves once the counted total has been said.
func _pump_waits() -> void:
	if _more_wait and _audio.waiting_count() <= 1:
		_more_wait = false
		_busy = false
	if _leaving_slot >= 0 and _audio.waiting_count() == 0:
		var slot := _leaving_slot
		_leaving_slot = -1
		_bubble.clear()
		_stay = false
		_add_leaving(_start_customer_tween(), slot)


## After the last customer's happy move: wait until nothing is being said, then
## open the closing screen. Counted in frames' delta, so it follows the game clock.
func _update_close(delta: float) -> void:
	if _close_wait < 0.0:
		return
	_close_wait += delta
	if _audio.is_speaking() and _close_wait < CLOSE_SPEECH_LIMIT:
		return
	_close_wait = -1.0
	_close_asked = true
	if not _no_scene_change:
		get_tree().change_scene_to_file(CLOSING_SCENE)


## True once the shop has asked for the closing screen (tests; the scene change
## itself is skipped under _no_scene_change).
func closing_asked() -> bool:
	return _close_asked


func _pump_provider(delta: float) -> void:
	for p: InputProvider.Pointer in _hub.drain():
		if _ignore_until_up:
			if p.down:
				continue
			_ignore_until_up = false
		if not p.present:
			_attract.notice_absent()           # camera: room empty → attract now
		else:
			# Any press edge sets the quiet clock back, whether or not the press
			# reaches the gesture machine (docs/specs/M2-6.md).
			if p.down and not _press_down:
				_help.reset()
				if not _busy:
					_update_hints()   # a wiggle that only quiet had started ends with the touch
			_press_down = p.down
			var resumed := _attract.notice_activity()
			# The touch that wakes the shop from the attract pause does nothing
			# else: the rest of that press is skipped until she lifts, so a
			# finger resting on a thing picks nothing up.
			if resumed:
				_ignore_until_up = p.down
				# Waking says the order once more, with the bubble's pulse.
				_welcome_back()
			# Feed the gesture machine only during live play: not while the
			# success celebration runs, not while attracting, and not on the
			# sample that just woke us from attract.
			if not _busy and not _attract.is_attracting() and not resumed:
				_select.feed(p)
	var last := _hub.last()
	_last_x = last.x
	_last_y = last.y
	_last_down = last.down

	# Parent-exit gesture: a sustained hold in the dead top-right corner. Checked
	# every frame off the last known pointer so a still finger still accumulates.
	# Works from attract mode too (a grown-up can quit the paused screen).
	if _corner.update(_last_x, _last_y, _last_down, delta):
		get_tree().quit()


const HINT_SOFT := Color(1.3, 1.25, 0.85)
const HINT_STRONG := Color(1.6, 1.45, 0.5)
const HELP_DIM := Color(0.62, 0.62, 0.66)
const WIGGLE_RAD := 0.12      ## about 7 degrees each way
const WIGGLE_HZ := 3.0
const BACK_RISE_PX := 30.0
const BACK_SCALE := 0.6
const BACK_ALPHA := 0.4
## The others under help on a turn that has a Turn: paler, never darker (M3-3).
const HELP_PALE_ALPHA := 0.55


func _animate_idle(_delta: float) -> void:
	# Gentle bob on shelf items that are sitting in their slots, and the help's
	# look (docs/specs/M2-6.md), drawn here every frame.
	var t := ViewClock.now()
	var glow := int(_look.get("glow", 0))
	var wiggle := bool(_look.get("wiggle", false))
	var dim := bool(_look.get("dim_others", false))
	var block := bool(_look.get("block_others", false))
	_animate_halos(glow)
	# The help is on the places (M3-4): each BinView is told its look, and the
	# thing itself keeps its plain look.
	var on_places := _look_dest >= 0
	for j in _bins.size():
		(_bins[j] as BinView).set_look(_look if on_places else {}, j == _look_dest, _back)
	for i in _shelf_sprites.size():
		# Not the thing in her hand, and not the one handed over: that one is
		# with the customer until the shelf is refreshed.
		if i == _held_slot or i == _delivered_slot:
			continue
		var spr := _shelf_sprites[i]
		var b := _b(i)
		spr.position.y = _rest_pos(i).y + sin(t * 2.0 + float(i)) * 6.0
		if on_places:
			spr.modulate = Color.WHITE
		elif i == _look_source:
			# On a turn that has a Turn the thing keeps its colour; its halo shows the hint.
			if _drawn_turn:
				spr.modulate = Color.WHITE
			else:
				spr.modulate = HINT_STRONG if glow >= 2 else (HINT_SOFT if glow == 1 else Color.WHITE)
		elif _look_also.has(i):
			spr.modulate = Color.WHITE
		elif block:
			# On a turn that has a Turn help never changes a colour (M3-3): paler, not darker.
			spr.modulate = Color(1, 1, 1, lerpf(1.0, BACK_ALPHA, b)) if _drawn_turn else Color(HELP_DIM, lerpf(1.0, BACK_ALPHA, b))
		elif dim:
			spr.modulate = Color(1, 1, 1, HELP_PALE_ALPHA) if _drawn_turn else HELP_DIM
		else:
			spr.modulate = Color.WHITE
		if i != _carry_slot:
			# The carry pose owns tilt and size until it settles.
			spr.rotation = WIGGLE_RAD * cos(TAU * WIGGLE_HZ * t) if (wiggle and i == _look_source and not on_places) else 0.0
			spr.scale = _rest_scale(i)


## The hint's halo: behind the right thing only, on a turn that has a Turn.
func _animate_halos(glow: int) -> void:
	for i in _halos.size():
		var halo := _halos[i]
		var on := _drawn_turn and glow >= 1 and i == _look_source and _look_dest < 0 and i < _shelf_sprites.size() \
			and _shelf_sprites[i].texture != null and i != _held_slot and i != _carry_slot and i != _delivered_slot
		halo.visible = on
		if on:
			var px := ITEM_DISPLAY_PX * _drawn_scale_at(i) * Style.HINT_HALO_SIZE
			SoftBlob.place(halo, _rest_pos(i), Vector2(px, px) * 0.5, 1.0)
			halo.modulate = Color(Style.HINT_HALO, Style.HINT_HALO_STRONG if glow >= 2 else Style.HINT_HALO_SOFT)


## Stepped back: the others, while the help has blocked them.
func _stepped_back(i: int) -> bool:
	return _look_dest < 0 and bool(_look.get("block_others", false)) and i != _look_source and not _look_also.has(i)


## How far slot i is stepped back right now (0 for anything she can lift).
func _b(i: int) -> float:
	return _back if _stepped_back(i) else 0.0


## Where a shelf thing rests; `settled` is where it will rest once a step back has finished.
func _rest_pos(i: int, settled := false) -> Vector2:
	var b := (1.0 if _stepped_back(i) else 0.0) if settled else _b(i)
	return _slot_home(i) - Vector2(0, BACK_RISE_PX * b)


## On a turn that has a Turn a stepped-back thing is not shrunk: size may be
## the thing asked about (M3-3).
func _rest_scale(i: int) -> Vector2:
	var shrink := 1.0 if _drawn_turn else lerpf(1.0, BACK_SCALE, _b(i))
	var pop: float = _pop_mul[i] if i >= 0 and i < _pop_mul.size() else 1.0
	return _scale_of(i) * shrink * pop


## A place's resting size: the item scale times the scale its source was drawn at.
func _scale_of(i: int) -> Vector2:
	return _item_scale() * _drawn_scale_at(i)


func _drawn_scale_at(i: int) -> float:
	return _drawn_scale[i] if i >= 0 and i < _drawn_scale.size() else 1.0


## Shadows, the carried thing's pose and the customer's shadow
## (docs/specs/M1-4a.md). Only sets properties: nothing is made per frame.
func _animate_depth(delta: float) -> void:
	if not _carry_frozen:
		_carry.step(delta, _held_slot >= 0, _last_x)
	var returning := _return_tween != null and _return_tween.is_valid() and _return_tween.is_running()
	if _carry_slot >= 0 and _held_slot < 0 and _carry.lift < 0.01 and not returning:
		# It has settled: hand the sprite back to the shelf.
		_settle(_carry_slot)
	for i in _shadows.size():
		if i >= _shelf_sprites.size():
			break
		var spr := _shelf_sprites[i]
		if i == _carry_slot:
			spr.scale = _rest_scale(i) * _carry.scale_mul()
			spr.rotation = _carry.tilt
			# A small thing casts a small shadow in the hand (M3-3).
			var held_px := ITEM_DISPLAY_PX * _drawn_scale_at(i)
			SoftBlob.place(_shadows[i], spr.position + _carry.shadow_offset(held_px), _carry.shadow_half(held_px), _carry.shadow_strength() * _shadow_fade[i])
		elif i == _delivered_slot:
			# Flying to the customer: the shadow goes with it and fades.
			var fly_px := ITEM_DISPLAY_PX * _drawn_scale_at(i)
			SoftBlob.place(_shadows[i], spr.position + Style.SHADOW_REST_OFFSET * fly_px, Style.SHADOW_REST_HALF * fly_px, Style.SHADOW_REST_STRENGTH * _shadow_fade[i])
		else:
			# On the shelf the shadow stays still while the thing bobs.
			# A stepped-back thing takes a smaller, fainter shadow with it.
			var there := 1.0 if spr.texture != null else 0.0
			var b := _b(i)
			var drawn := ITEM_DISPLAY_PX * _drawn_scale_at(i)
			SoftBlob.place(_shadows[i], _rest_pos(i) + Style.SHADOW_REST_OFFSET * drawn,
				Style.SHADOW_REST_HALF * drawn * (1.0 if _drawn_turn else lerpf(1.0, BACK_SCALE, b)),
				Style.SHADOW_REST_STRENGTH * _shadow_fade[i] * there * lerpf(1.0, BACK_ALPHA, b))
	if _customer_shadow != null:
		# The customer's shadow stays on the floor and shrinks under a hop.
		# It follows her when she slides, and fades with her.
		var h := Style.CUSTOMER_DISPLAY_PX
		var stand := _stand_pos()
		var up := maxf(0.0, stand.y - _customer.position.y)
		SoftBlob.place(_customer_shadow, Vector2(_customer.position.x, stand.y + 6.0),
			Style.CUSTOMER_SHADOW_HALF * h * clampf(1.0 - up / Style.HOP_SHADOW_PX, 0.0, 1.0),
			(Style.SHADOW_REST_STRENGTH if _customer.texture != null else 0.0) * _customer.modulate.a)


## The pose lets go of a sprite: upright, shelf size, shadow on the shelf layer.
func _settle(slot: int) -> void:
	if slot >= 0 and slot < _shelf_sprites.size():
		_shelf_sprites[slot].rotation = 0.0
		_shelf_sprites[slot].scale = _rest_scale(slot)
	if slot >= 0 and slot < _shadows.size():
		_shadows[slot].z_index = 0
	_carry.snap(false)
	_carry_slot = -1


## Stop a thing floating home. A killed tween never runs its callback, so a
## different slot is put home at once; the same slot is about to be held.
func _stop_return(for_slot: int) -> void:
	if _return_tween != null and _return_tween.is_valid():
		_return_tween.kill()
		if _return_slot >= 0 and _return_slot != for_slot and _return_slot < _shelf_sprites.size():
			_shelf_sprites[_return_slot].position = _rest_pos(_return_slot)
			_shelf_sprites[_return_slot].z_index = 0
	_return_tween = null
	_return_slot = -1


func _update_attract(delta: float) -> void:
	# Only quiet seconds count: not the hand-over, not a line being spoken.
	var attracting := _attract.tick(0.0 if _busy or _audio.is_speaking() else delta)
	if _attract_overlay == null:
		return
	_attract_overlay.visible = attracting
	if attracting:
		# Shopkeeper waves: a gentle bob plus a rocking rotation.
		var t := ViewClock.now()
		if _attract_keeper != null:
			_attract_keeper.position.y = _keeper_home.y + sin(t * 2.0) * 16.0
			_attract_keeper.rotation = sin(t * 3.2) * 0.22


# ---------------------------------------------------------------- view building
func _build_view() -> void:
	# The backdrop covers the whole screen, not just the stage (M0-9).
	var backdrop := StageBackdrop.build(self, AssetLibrary.background(_background_slug()), false)
	_fill = backdrop[0]
	_bg = backdrop[1]

	# Each shop's own boards and counter, in its colour, where the rows are
	# (docs/specs/M2-4b.md). Above the wall, below everything else.
	_boards = ShelfBoards.new()
	_boards.name = "ShelfBoards"
	_boards.setup(_zones, _theme_color(), DESIGN)
	add_child(_boards)

	# The layers follow docs/STYLE_GUIDE.md §7. The customer's strip is shown by
	# a warm pool of light behind her that brightens as a thing comes near.
	var dz := _zones.customer_zone()
	_glow = Sprite2D.new()
	_glow.texture = SoftBlob.glow_texture()
	_glow.position = Vector2(_customer_pos().x, DESIGN.y * 0.55)
	var gs := Style.GLOW_PX / float(_glow.texture.get_width())
	_glow_base = Vector2(gs, gs)
	_glow.scale = _glow_base
	_glow.modulate = Color(1, 1, 1, Style.GLOW_REST)
	add_child(_glow)
	# An activity's places and its crate (docs/STYLE_GUIDE.md §7, layer 2b): above
	# the boards and the pool of light, below the shadows of shelf things.
	_places_root = Node2D.new()
	_places_root.name = "Places"
	add_child(_places_root)
	_crate = Sprite2D.new()
	_crate.texture = AssetLibrary.texture("crate")
	_crate.scale = _fit_scale(_crate.texture, CRATE_PX)
	_crate.position = ActivityLayout.CRATE * DESIGN
	_crate.visible = false
	_places_root.add_child(_crate)
	_build_places()

	# Every shelf shadow before any shelf sprite, so none covers a neighbour;
	# then the hint's halos (docs/STYLE_GUIDE.md §7, layer 3b).
	var places := _places()
	for i in places:
		_add_shelf_shadow()
	for i in places:
		_add_halo()

	# Shelf item sprites (one per place), textured from the activity.
	for i in places:
		var spr := Sprite2D.new()
		spr.position = _slot_home(i)
		spr.scale = _item_scale()
		add_child(spr)
		_shelf_sprites.append(spr)
	_size_place_arrays(places)

	_customer_shadow = SoftBlob.make_shadow()
	add_child(_customer_shadow)
	_customer = Sprite2D.new()
	_customer.position = _stand_pos()   # she turns and stretches about her feet
	add_child(_customer)

	_coins_root = Node2D.new()
	add_child(_coins_root)

	_confetti = CPUParticles2D.new()
	_confetti.one_shot = true
	_confetti.emitting = false
	_confetti.amount = 48
	_confetti.lifetime = 1.1
	_confetti.explosiveness = 0.9
	_confetti.direction = Vector2(0, -1)
	_confetti.spread = 180.0
	_confetti.gravity = Vector2(0, 600)
	_confetti.initial_velocity_min = 250.0
	_confetti.initial_velocity_max = 520.0
	_confetti.scale_amount_min = 3.0
	_confetti.scale_amount_max = 6.0
	_confetti.position = _customer_pos()
	add_child(_confetti)
	_refresh_shelf()

	# The order, as a picture in a speech bubble over the customer. Not a touch
	# target by itself: the whole strip is.
	var strip_px := dz.size.x * DESIGN.x
	var body := BUBBLE_SIZE
	if strip_px < BUBBLE_FULL_STRIP:
		body.x = maxf(120.0, strip_px - BUBBLE_STRIP_MARGIN)
	_bubble = OrderBubble.new()
	_bubble.position = Vector2(_customer_pos().x, BUBBLE_TOP + body.y * 0.5)
	_bubble.z_index = BUBBLE_Z
	_bubble.setup(body, _customer_pos() - Vector2(0, CUSTOMER_HEAD_UP) - _bubble.position)
	_bubble.visible = false
	add_child(_bubble)

	_build_till()
	_update_till()

	_build_attract_overlay()


func _add_halo() -> void:
	var h := Sprite2D.new()
	h.centered = true
	h.texture = SoftBlob.halo_texture()
	h.visible = false
	add_child(h)
	_halos.append(h)


## How many shelf places the current turn uses (docs/specs/M3-2.md).
func _places() -> int:
	return _places_of(_session.current())


func _places_of(act: Activity) -> int:
	var n := act.slot_count()
	return n if n > 0 else act.sources().size()


func _size_place_arrays(n: int) -> void:
	_kill_pop_tweens()
	_drawn.resize(n)
	_drawn_scale.resize(n)
	_pop_mul.resize(n)
	for i in n:
		_drawn_scale[i] = 1.0 if _drawn_scale[i] == 0.0 else _drawn_scale[i]
		_pop_mul[i] = 1.0


func _add_shelf_shadow() -> void:
	var sh := SoftBlob.make_shadow()
	sh.modulate = Color(1, 1, 1, 0)
	add_child(sh)
	_shadows.append(sh)
	_shadow_fade.append(1.0)


func _build_attract_overlay() -> void:
	_attract_overlay = Node2D.new()
	_attract_overlay.z_index = 100
	_attract_overlay.visible = false
	add_child(_attract_overlay)

	# Soft dim over the whole shop (no text — the waving shopkeeper is the invite,
	# keeping DESIGN's "no on-screen text" rule).
	_attract_dim = ColorRect.new()
	_attract_dim.position = Vector2.ZERO
	_attract_dim.size = DESIGN
	_attract_dim.color = Color(0.0, 0.0, 0.0, 0.32)
	_attract_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_attract_overlay.add_child(_attract_dim)

	_attract_keeper = Sprite2D.new()
	var keeper_tex := AssetLibrary.texture("shopkeeper")
	if keeper_tex != null:
		_attract_keeper.texture = keeper_tex
		_attract_keeper.scale = _fit_scale(keeper_tex, 520.0)
	_keeper_home = Vector2(DESIGN.x * 0.5, DESIGN.y * 0.62)
	_attract_keeper.position = _keeper_home
	_attract_overlay.add_child(_attract_keeper)


# ---------------------------------------------------------------- select signals
func _on_item_grabbed(slot: int) -> void:
	_stop_return(slot)
	if _carry_slot >= 0 and _carry_slot != slot:
		_settle(_carry_slot)   # another thing was still settling: hand it back first
	_carry_frozen = false
	_held_slot = slot
	_carry_slot = slot
	var spr := _shelf_sprites[slot]
	spr.z_index = 10
	_shadows[slot].z_index = 9
	# The lift is the pop now: most of it happens in the first tenth of a second.
	_audio.play("pop")


func _on_item_moved(pos: Vector2) -> void:
	if _held_slot < 0:
		return
	_shelf_sprites[_held_slot].position = pos * DESIGN
	_update_drop_highlight(pos)


func _on_item_released(slot: int, dest: int) -> void:
	_set_drop_highlight(false, false)
	if slot < 0 or slot >= _shelf_sprites.size():
		_held_slot = -1
		return
	# A place the help has stepped back is the same as nothing (M3-4).
	if dest >= 0 and _blocked_dests.has(dest):
		dest = -1
	if dest < 0:
		_return_to_slot(slot, true)   # released on nothing: boing home
	else:
		var act := _session.current()   # the activity this turn belongs to
		var filling := _bubble.fills()
		# With places the thing flies to the place it was put in, and rests there.
		var to_place := _has_places(act) and dest < _bins.size()
		var to := (_bins[dest] as BinView).hold_pos(_drawn_scale_at(slot)) if to_place else _customer_pos()
		var size := BinView.HELD_PX / ITEM_DISPLAY_PX if to_place else 0.6
		match _session.place(slot, dest):
			"correct":
				_busy = true
				var holds: Array = act.dests()[dest].get("holds", []) if to_place else []
				if to_place and str(act.manners().get("celebrate", "full")) == "light" and not act.is_done():
					# Put away, with more to come: no cheer, no line, the host stays.
					_fly_to_customer(slot, _on_put_away.bind(slot, dest, holds), to, size)
				else:
					_stay = filling
					_celebrate(slot, act.step_line(), act.thanks_line(), to, size, dest if to_place else -1, holds)
			"more":
				# One of several: it flies to the customer and is gone; no cheer.
				_busy = true
				_fly_to_customer(slot, _on_one_landed.bind(slot), to, size)
			_:
				_reject(slot, act.again_lines(slot), bool(act.manners().get("say_after_again", true)))   # kind: giggle, return, brighten hint
	_held_slot = -1


# ---------------------------------------------------------------- transitions
func _celebrate(slot: int, step: String, thanks: String, to: Vector2 = _customer_pos(), size: float = 0.6,
		place: int = -1, holds: Array = []) -> void:
	_audio.play("cheer")
	if not step.is_empty():
		_audio.say(step, _customer_no, true)   # "Three! Three apples!" is never dropped
	if not thanks.is_empty():
		_audio.say(thanks, _customer_no)
	# Over the places when the thing went to one (M3-4), else over the customer.
	_confetti.position = ActivityLayout.BINS.get_center() * DESIGN if place >= 0 else _customer_pos()
	_confetti.restart()
	_confetti.emitting = true
	_fly_to_customer(slot, _on_delivered_landed.bind(slot, place, holds), to, size)


## The thing flies into the customer's hands (or to `to`, a place: M3-4), ending
## at `size` times its shelf size, then `then` runs.
func _fly_to_customer(slot: int, then: Callable, to: Vector2 = _customer_pos(), size: float = 0.6) -> void:
	var spr := _shelf_sprites[slot]
	spr.z_index = 10
	if _carry_slot == slot:
		# The view takes the thing over: no leftover lean or lift.
		_carry.snap(false)
		_carry_slot = -1
		_shadows[slot].z_index = 0
	_delivered_slot = slot
	var t := create_tween()
	t.tween_property(spr, "position", to, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(spr, "scale", _scale_of(slot) * size, 0.35)
	t.parallel().tween_property(spr, "rotation", 0.0, 0.15)
	t.parallel().tween_method(_set_shadow_fade.bind(slot), _shadow_fade[slot], 0.0, 0.35)
	t.tween_callback(then)


## One of several has landed: it is gone, its picture in the bubble turns full,
## the customer counts it, and the shelf goes on (docs/specs/M3-2.md).
func _on_one_landed(slot: int) -> void:
	_audio.play("pop")
	var act := _session.current()
	var line := act.step_line()
	if not line.is_empty():
		_audio.say(line, _customer_no, true)
	_prompt = act.prompt()
	_bubble.update_prompt(_prompt)
	_refresh_shelf(slot)
	_pay_coins()
	_help.reset()
	_more_wait = true


func _set_shadow_fade(v: float, slot: int) -> void:
	if slot >= 0 and slot < _shadow_fade.size():
		_shadow_fade[slot] = v


func _on_delivered_landed(slot: int, place: int = -1, holds: Array = []) -> void:
	if place >= 0 and place < _bins.size():
		# It rests on its shelf: the small picture there is what is left of it.
		(_bins[place] as BinView).set_holds(holds)
		if slot < _shelf_sprites.size():
			_shelf_sprites[slot].visible = false
	if _stay:
		_bubble.fill_all()   # the last picture turns full; the bubble stays for the count
	else:
		_bubble.clear()      # that order is done; the next one pops in with its customer
	_pay_coins()
	# The customer makes their own happy move (docs/specs/M2-5.md).
	var t := _start_customer_tween()
	var kind := str(_content.customer(_customer_no).get("move", "hop"))
	t.tween_method(func(v: float) -> void: _pose_customer(CustomerMoves.pose(kind, v)), 0.0, 1.0, CustomerMoves.SECONDS)
	if _session.is_closing():
		# The last one stays at the counter; the shop closes after the move.
		SessionState.last_till = _session.till()
		t.tween_callback(func() -> void: _close_wait = 0.0)
		return
	if _stay:
		# A counted order: she waits until the total has been said (_pump_waits).
		t.tween_callback(func() -> void: _leaving_slot = slot)
		return
	_add_leaving(t, slot)


## Coins owed for what has landed (docs/specs/M3-4.md): one per coin the session
## counts and the counter does not show yet. A serving turn earns one; a restock
## earns none and shows none.
func _pay_coins() -> void:
	var any := false
	while _coins_placed < _session.till():
		_spawn_coin()
		any = true
	if any:
		_audio.play("coin")
		_audio.play("till")
	_update_till()


## A thing put away with more to come (docs/specs/M3-4.md): it is on its shelf
## and the next one comes out. No cheer, no line; the host and the bubble stay.
func _on_put_away(slot: int, dest: int, holds: Array) -> void:
	_audio.play("pop")
	if dest >= 0 and dest < _bins.size():
		(_bins[dest] as BinView).set_holds(holds)
		(_bins[dest] as BinView).hop()
	_help.reset()
	_refresh_shelf()   # a new thing is a new turn for the help
	_pop_out(slot)
	_pay_coins()
	_animate_idle(0.0)   # drawn now, from a tween after this frame's _process
	_busy = false


## A thing comes out of the crate to its slot (or just pops in when there is no crate).
func _pop_out(slot: int) -> void:
	if slot < 0 or slot >= _shelf_sprites.size() or _drawn[slot] == "":
		return
	_pop_in(slot)
	if ViewClock.is_frozen() or _crate == null or not _crate.visible:
		return
	_stop_return(slot)
	var spr := _shelf_sprites[slot]
	spr.position = _crate.position
	var t := create_tween()
	t.tween_property(spr, "position", _rest_pos(slot, true), POP_OUT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: spr.z_index = 0)
	_return_tween = t
	_return_slot = slot


## Slides out to the left and fades, taking the thing she gave; the next one
## (already named by the rules) slides in. One chain, so it stops with the scene
## and follows Engine.time_scale. Input stays ignored throughout.
func _add_leaving(t: Tween, slot: int) -> void:
	var spr := _shelf_sprites[slot]
	t.tween_property(_customer, "position:x", SLIDE_OFF_X, SLIDE_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_customer, "modulate:a", 0.0, SLIDE_OUT)
	t.parallel().tween_property(spr, "modulate:a", 0.0, SLIDE_OUT)
	if not _bins.is_empty() and _session.activity_index() != _activity_index:
		# The activity is over: its places and the crate go with its host (M3-4).
		_kill_places_tween()
		t.parallel().tween_property(_places_root, "modulate:a", 0.0, SLIDE_OUT)
	t.tween_callback(func() -> void: _show_customer())
	t.tween_property(_customer, "position:x", _stand_pos().x, SLIDE_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_customer, "modulate:a", 1.0, SLIDE_IN)
	t.tween_callback(_on_next_customer_in.bind(slot))


func _on_next_customer_in(slot: int) -> void:
	if slot < _shelf_sprites.size():
		_shelf_sprites[slot].z_index = 0
	_show_turn()
	_busy = false


## Put a new turn on screen: the shelf sized and drawn for it, then its order.
func _show_turn() -> void:
	if _session.activity_index() != _activity_index or _places() != _shelf_sprites.size():
		_rebuild_for_activity()
	_refresh_shelf()
	# The first thing of a visit comes out of the crate (M3-4).
	var act := _session.current()
	if not act.slot_centers().is_empty() and not act.sources().is_empty():
		_pop_out(0)
	_present_turn()


func _reject(slot: int, lines: PackedStringArray, say_prompt := true) -> void:
	# Kind, never "wrong": a giggle, the customer names what she gave, then asks
	# again in the same words. The lines queue, so neither cuts the other off.
	_audio.play("giggle")
	_giggle_customer()
	for line in lines:
		_audio.say(line, _customer_no)
	if say_prompt:
		_audio.say(_prompt.line_slug, _customer_no)
	_bubble.pulse()   # the eye goes back to the picture of what was asked for
	# The help grows first, so the float home aims at where the thing will rest.
	_update_hints()
	_return_to_slot(slot, false)


func _return_to_slot(slot: int, play_boing: bool) -> void:
	_stop_return(slot)
	var spr := _shelf_sprites[slot]
	# Position only: the carry pose owns scale and rotation until it settles.
	var t := create_tween()
	t.tween_property(spr, "position", _rest_pos(slot, true), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: spr.z_index = 0)
	_return_tween = t
	_return_slot = slot
	if play_boing:
		_audio.play("boing")


# ---------------------------------------------------------------- customer / shelf
func _present_turn() -> void:
	_help.reset()
	_show_customer()
	var act := _session.current()
	var p := act.prompt()
	# The order is said and shown: one Prompt feeds the voice and the bubble.
	_prompt = p
	if act.host() != "":
		_customer_no = p.speaker   # 0 is the helper voice (M3-4)
	elif p.speaker > 0:
		_customer_no = p.speaker
	_bubble.show_prompt(_prompt)
	# A quiet activity says its invitation once, on its first turn.
	if not _prompt.is_empty() and (bool(act.manners().get("say_each_turn", true)) or act.turn() == 0):
		_audio.say(_prompt.line_slug, _customer_no)
	_update_hints()


## The session moved on to another activity: lay out its sources and
## destinations the way _ready does for the first one.
func _rebuild_for_activity() -> void:
	_activity_index = _session.activity_index()
	_layout_for(_session.current())
	var n := _places()
	_more_wait = false
	_leaving_slot = -1
	while _shelf_sprites.size() > n:
		var spr: Sprite2D = _shelf_sprites.pop_back()
		remove_child(spr)
		spr.queue_free()
	while _shelf_sprites.size() < n:
		var spr := Sprite2D.new()
		spr.scale = _item_scale()
		var after := _shelf_sprites[-1].get_index() + 1 if not _shelf_sprites.is_empty() else -1
		add_child(spr)
		if after >= 0:
			move_child(spr, after)
		_shelf_sprites.append(spr)
	_size_place_arrays(n)
	# One shadow per sprite again, all behind the first shelf sprite.
	_stop_return(-1)
	_delivered_slot = -1
	_carry.snap(false)
	_carry_slot = -1
	for sh in _shadows:
		remove_child(sh)
		sh.queue_free()
	_shadows.clear()
	_shadow_fade.clear()
	for i in n:
		_add_shelf_shadow()
		if not _shelf_sprites.is_empty():
			move_child(_shadows[i], _shelf_sprites[0].get_index())
	# The halos again, after the shadows and before the first shelf thing.
	for h in _halos:
		remove_child(h)
		h.queue_free()
	_halos.clear()
	for i in n:
		_add_halo()
		if not _shelf_sprites.is_empty():
			move_child(_halos[i], _shelf_sprites[0].get_index())
	_build_places()


## Zones follows the activity: one slot per source, and its own destinations
## when every destination carries a rect (else the customer strip).
func _layout_for(act: Activity) -> void:
	_zones.configure(_places_of(act), _config.hit_box_size, _config.drop_zone_size)
	_zones.set_slot_centers(act.slot_centers())
	var rects: Array = []
	for d in act.dests():
		if (d as Dictionary).has("rect"):
			rects.append(d["rect"])
	_zones.set_dests(rects if not rects.is_empty() and rects.size() == act.dests().size() else [])
	if _boards != null:
		_boards.queue_redraw()   # the rows may have moved


## Every destination of the activity has a rect: it has places of its own.
func _has_places(act: Activity) -> bool:
	var ds := act.dests()
	if ds.is_empty():
		return false
	for d in ds:
		if not (d as Dictionary).has("rect"):
			return false
	return true


## The current activity's places (docs/specs/M3-4.md): one BinView per destination
## that has a rect, and the crate while its host is the shopkeeper. Called once
## the pool of light exists, and again whenever the activity changes.
func _build_places() -> void:
	for b in _bins:
		_places_root.remove_child(b)
		(b as Node).queue_free()
	_bins.clear()
	_blocked_dests = PackedInt32Array()
	var act := _session.current()
	var has := _has_places(act)
	if has:
		for d in act.dests():
			var col: Rect2 = d["rect"]
			var pic := Rect2((col.position.x + PLACE_INSET) * DESIGN.x, PLACE_TOP * DESIGN.y,
				(col.size.x - 2.0 * PLACE_INSET) * DESIGN.x, (PLACE_BOTTOM - PLACE_TOP) * DESIGN.y)
			var bv := BinView.new()
			_places_root.add_child(bv)
			bv.setup(pic, String(d["sprite"]), d.get("label", []))
			bv.set_holds(d.get("holds", []))
			_bins.append(bv)
	_crate.visible = has and act.host() == "shopkeeper"
	_kill_places_tween()
	_places_root.modulate.a = 1.0
	if has and _places_built and not ViewClock.is_frozen():
		_places_root.modulate.a = 0.0
		_places_tween = create_tween()
		_places_tween.tween_property(_places_root, "modulate:a", 1.0, PLACES_FADE)
	_places_built = true


func _kill_places_tween() -> void:
	if _places_tween != null and _places_tween.is_valid():
		_places_tween.kill()
	_places_tween = null


## A tap on the customer with empty hands: she says it again, the bubble pulses,
## she hops. Changes nothing in the game.
func _on_customer_tapped() -> void:
	if _ask_again():
		_audio.play("pop")


## The order once more: said, the bubble pulses, the customer hops. The tap on
## the customer and the quiet repeat (docs/specs/M2-6.md) both come here.
func _ask_again() -> bool:
	if _busy or _attract.is_attracting() or _prompt.is_empty():
		return false
	_audio.say_once(_prompt.line_slug, _customer_no)
	_bubble.pulse()
	_hop_customer()
	return true


## The quiet clock: counts only while she could act. Called last in _process,
## after the attract clock, so both count the same frames.
func _update_help(delta: float) -> void:
	var counting := not _busy and not _attract.is_attracting() and not _audio.is_speaking() and _select.held_slot() < 0
	for ev in _help.tick(delta, counting):
		if ev == "repeat":
			_ask_again()
		elif ev == "wiggle":
			_update_hints()


## The help as it is drawn (tests): the look, the right thing's slot, and which
## sources cannot be picked up.
func help_look() -> Dictionary:
	var out := _look.duplicate()
	out["source"] = _look_source
	var blocked := PackedInt32Array()
	for i in _shelf_sprites.size():
		if _select.is_blocked(i):
			blocked.append(i)
	out["blocked"] = blocked
	return out


func _hop_customer() -> void:
	if _busy:
		return   # never cut the hand-over chain short
	var home := _stand_pos()
	var t := _start_customer_tween()
	t.tween_property(_customer, "position:y", home.y - HOP_PX, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_customer, "position:y", home.y, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## A wrong thing: the same small shake for everyone.
func _giggle_customer() -> void:
	if _busy:
		return
	var t := _start_customer_tween()
	t.tween_method(func(v: float) -> void: _pose_customer(CustomerMoves.giggle(v)), 0.0, 1.0, GIGGLE_SECONDS)


## Show who is at the counter: the turn's customer, or the picture given
## (tests). She stands on the bottom edge of her picture, whatever its size.
func _show_customer(tex: Texture2D = null) -> void:
	if tex == null:
		var slug := _session.current().host()
		if slug == "":
			var ds := _session.current().dests()
			if ds.is_empty():
				return
			slug = String(ds[0]["sprite"])
		tex = AssetLibrary.texture(slug)
		if tex == null:
			return
	_customer.texture = tex
	_customer_base = _fit_scale(tex, Style.CUSTOMER_DISPLAY_PX)
	_customer.scale = _customer_base
	_customer.offset = Vector2(0, -tex.get_height() * 0.5)


## One customer motion at a time: kill the last and start from rest.
func _start_customer_tween() -> Tween:
	if _customer_tween != null and _customer_tween.is_valid():
		_customer_tween.kill()
	_customer_at_rest()
	_customer_tween = create_tween()
	return _customer_tween


func _customer_at_rest() -> void:
	_customer.position = _stand_pos()
	_customer.rotation = 0.0
	_customer.scale = _customer_base
	_customer.modulate.a = 1.0


func _pose_customer(pose: Dictionary) -> void:
	_customer.position = _stand_pos() + (pose.get("offset", Vector2.ZERO) as Vector2)
	_customer.rotation = float(pose.get("rotation", 0.0))
	_customer.scale = _customer_base * (pose.get("scale", Vector2.ONE) as Vector2)


## With no argument: the start of a turn. With `given`: the same turn goes on
## after the thing in that place was handed over (docs/specs/M3-2.md); only that
## place is put back, and the help's look carries on.
func _refresh_shelf(given := -1) -> void:
	_kill_pop_tweens()
	var by_slot := {}
	for src in _session.current().sources():
		by_slot[int(src["slot"])] = src
	var before := _drawn.duplicate()
	var before_turn := _drawn_turn
	if given < 0:
		_drawn_turn = _turn_now() != null
	for i in _shelf_sprites.size():
		var spr := _shelf_sprites[i]
		var src: Dictionary = by_slot.get(i, {})
		if src.is_empty():
			spr.texture = null
			spr.visible = false
			_drawn[i] = ""
			_drawn_scale[i] = 1.0
		else:
			var tex := AssetLibrary.texture(String(src["sprite"]))
			if tex != null:
				spr.texture = tex
			spr.visible = true
			_drawn[i] = String(src["sprite"])
			_drawn_scale[i] = float(src.get("scale", 1.0))
		if given < 0 or i == given:
			spr.position = _slot_home(i)
			spr.scale = _scale_of(i)
			spr.rotation = 0.0
			spr.z_index = 0
			spr.modulate = Color.WHITE
			if i < _shadow_fade.size():
				_shadow_fade[i] = 1.0
	_delivered_slot = -1
	if given < 0:
		# Whatever the help had stepped back comes back for the new turn.
		_kill_back_tween()
		_back = 0.0
		if _refreshed_once:
			for i in _shelf_sprites.size():
				if _drawn[i] != "" and (i >= before.size() or _drawn[i] != before[i]) and (_drawn_turn or before_turn):
					_pop_in(i)
		_refreshed_once = true
	elif given < _shelf_sprites.size() and _drawn[given] != "":
		_pop_in(given)   # filled again from the pile
	_update_hints()
	if given >= 0:
		# Drawn now, from a tween after this frame's _process: no frame of the
		# stepped-back things at home and full colour.
		_animate_idle(0.0)


## The current turn's Turn, when it has one (asked only when the shelf is drawn).
func _turn_now() -> Turn:
	var act := _session.current()
	return (act as ServeActivity).current_turn() if act is ServeActivity else null


## A thing pops in from 0.6 of its size (docs/STYLE_GUIDE.md §8).
func _pop_in(slot: int) -> void:
	if ViewClock.is_frozen() or slot < 0 or slot >= _pop_mul.size():
		return
	_pop_mul[slot] = 0.6
	var t := create_tween()
	t.tween_method(_set_pop.bind(slot), 0.6, 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tweens.append(t)


func _set_pop(v: float, slot: int) -> void:
	if slot < 0 or slot >= _pop_mul.size():
		return
	_pop_mul[slot] = v
	if slot != _held_slot and slot != _carry_slot and slot != _delivered_slot and slot < _shelf_sprites.size():
		_shelf_sprites[slot].scale = _rest_scale(slot)


func _kill_pop_tweens() -> void:
	for t in _pop_tweens:
		if t != null and (t as Tween).is_valid():
			(t as Tween).kill()
	_pop_tweens.clear()
	for i in _pop_mul.size():
		_pop_mul[i] = 1.0


func _kill_back_tween() -> void:
	if _back_tween != null and _back_tween.is_valid():
		_back_tween.kill()
	_back_tween = null


## Work out the help's look for this turn and tell Select what cannot be picked
## up (docs/specs/M2-6.md). Safe to call any number of times; the look is drawn
## every frame by _animate_idle. `at_once` puts a step back on with no tween.
func _update_hints(at_once := false) -> void:
	var h := _session.current().hint()
	_look = TurnHelp.shown(int(h.get("strength", 0)), _help.quiet_step())
	_blocked_dests = PackedInt32Array()
	if str(h.get("on", "source")) == "dest":
		# The look is for the places (M3-4); the thing keeps its plain look.
		_look_dest = int(h.get("dest", -1))
		_look_source = -1
		_look_also = PackedInt32Array()
		if _look_dest < 0 or _look_dest >= _bins.size():
			_look["block_others"] = false   # never block everything
		elif bool(_look["block_others"]):
			for j in _bins.size():
				if j != _look_dest:
					_blocked_dests.append(j)
	else:
		_look_dest = -1
		_look_source = int(h.get("source", -1))
		_look_also = PackedInt32Array(h.get("also", PackedInt32Array()))
		if _look_source < 0 or _look_source >= _shelf_sprites.size():
			_look["block_others"] = false   # never block everything
	_apply_blocked()
	if bool(_look["block_others"]):
		if at_once or ViewClock.is_frozen():
			_kill_back_tween()
			_back = 1.0
		elif _back < 1.0 and not (_back_tween != null and _back_tween.is_valid() and _back_tween.is_running()):
			_back_tween = create_tween()
			_back_tween.tween_property(self, "_back", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_kill_back_tween()
		_back = 0.0


## The one owner of Select's blocked list: every empty place, and at full help
## every source but the right one and the others just as right.
func _apply_blocked() -> void:
	var blocked := PackedInt32Array()
	# With the help on the places it is the places that step back, never the thing.
	var block := bool(_look.get("block_others", false)) and _look_dest < 0
	for i in _shelf_sprites.size():
		var empty := i >= _drawn.size() or _drawn[i] == ""
		if empty or (block and i != _look_source and not _look_also.has(i)):
			blocked.append(i)
	_select.set_blocked(blocked)


# ---------------------------------------------------------------- small helpers
## A small thing stands on its board (docs/specs/M3-3.md): lowered by half of what
## its picture is smaller than a full one, at the scale last drawn in that place.
func _slot_home(i: int) -> Vector2:
	return _zones.slot_center(i) * DESIGN + Vector2(0, (1.0 - _drawn_scale_at(i)) * 0.5 * ITEM_DISPLAY_PX)


func _customer_pos() -> Vector2:
	var dz := _zones.customer_zone()
	return Vector2((dz.position.x + dz.size.x * 0.5) * DESIGN.x, DESIGN.y * 0.55)


## Where the customer's feet stand: the bottom of the figure drawn around
## _customer_pos(). The node rests here (it is pivoted at the feet).
func _stand_pos() -> Vector2:
	return _customer_pos() + Vector2(0, Style.CUSTOMER_DISPLAY_PX * 0.5)


func _item_scale() -> Vector2:
	var s := ITEM_DISPLAY_PX / ITEM_TEX_SIZE
	return Vector2(s, s)


func _fit_scale(tex: Texture2D, target_h: float) -> Vector2:
	if tex == null or tex.get_height() == 0:
		return Vector2.ONE
	var s := target_h / float(tex.get_height())
	return Vector2(s, s)


## The till plate, stage pixels: at the right end of the counter.
func _till_rect() -> Rect2:
	var c := _zones.counter_rect()
	var right := c.end.x * DESIGN.x - TILL_MARGIN
	var mid := c.get_center().y * DESIGN.y
	return Rect2(Vector2(right - TILL_PLATE.x, mid - TILL_PLATE.y * 0.5), TILL_PLATE)


## Where coin n rests: a row of ten between the counter's left end and the
## plate, so no coin ever covers the count.
func _coin_pos(n: int) -> Vector2:
	var c := _zones.counter_rect()
	var first := c.position.x * DESIGN.x + Style.COIN_PX * 0.5
	var last := _till_rect().position.x - TILL_MARGIN - Style.COIN_PX * 0.5
	return Vector2(lerpf(first, last, float(n % COINS_IN_ROW) / float(COINS_IN_ROW - 1)), c.get_center().y * DESIGN.y)


## A cream plate with a coin picture and the count (the count is for the
## grown-up; the row of coins is hers). A picture, not a currency sign.
func _build_till() -> void:
	var r := _till_rect()
	_till_plate = Panel.new()
	_till_plate.position = r.position
	_till_plate.size = r.size
	_till_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Style.LIGHT_TINT
	box.border_color = Style.OUTLINE
	box.set_border_width_all(4)
	box.set_corner_radius_all(20)
	_till_plate.add_theme_stylebox_override("panel", box)
	add_child(_till_plate)

	_till_icon = Sprite2D.new()
	_till_icon.texture = AssetLibrary.texture("coin")
	if _till_icon.texture != null:
		_till_icon.scale = Vector2.ONE * (TILL_ICON_PX / maxf(1.0, float(_till_icon.texture.get_height())))
	_till_icon.position = Vector2(14.0 + TILL_ICON_PX * 0.5, r.size.y * 0.5)
	_till_plate.add_child(_till_icon)

	_till_label = Label.new()
	_till_label.add_theme_font_size_override("font_size", 52)
	_till_label.add_theme_color_override("font_color", Style.OUTLINE)
	_till_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_till_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_till_label.position = Vector2(14.0 + TILL_ICON_PX, 0.0)
	_till_label.size = Vector2(r.size.x - 20.0 - TILL_ICON_PX, r.size.y)
	_till_plate.add_child(_till_label)


func _spawn_coin(animated: bool = true) -> void:
	var coin := Sprite2D.new()
	var tex := AssetLibrary.texture("coin")
	if tex != null:
		coin.texture = tex
		coin.scale = _fit_scale(tex, float(Style.COIN_PX))   # a larger painted coin fits the row
	var rest := _coin_pos(_coins_placed)
	var cx := rest.x
	var cy := rest.y
	coin.position = Vector2(cx, cy - 220.0)
	_coins_root.add_child(coin)
	_coins_placed += 1
	if not animated:
		coin.position = Vector2(cx, cy)
		return
	var t := create_tween()
	t.tween_property(coin, "position", Vector2(cx, cy), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _update_till() -> void:
	if _till_label != null:
		_till_label.text = str(_session.till())


func _update_drop_highlight(pos: Vector2) -> void:
	if not _bins.is_empty():
		# The strip is not a place during an activity with places (M3-4): the pool of
		# light stays at rest, and the place under the thing grows a touch. It shows
		# where the thing will go and tells nothing about the answer.
		_set_drop_highlight(false, false)
		var over := _zones.dest_at(pos)
		for j in _bins.size():
			(_bins[j] as BinView).set_over(j == over and not _blocked_dests.has(j))
		return
	var over_strip := pos.x <= _config.drop_zone_size
	var near := pos.x <= _config.drop_zone_size + 0.12
	_set_drop_highlight(over_strip, near)


## The pool of light: brightest with a thing over the strip, brighter near it.
## Runs on every pointer sample, so it only starts a tween when the level changes.
func _set_drop_highlight(over: bool, near: bool) -> void:
	if not over and not near:
		for b in _bins:
			(b as BinView).set_over(false)
	if _glow == null:
		return
	var level := 2 if over else (1 if near else 0)
	if level == _glow_level:
		return
	_glow_level = level
	if _glow_tween != null and _glow_tween.is_valid():
		_glow_tween.kill()
	var alpha: float = [Style.GLOW_REST, Style.GLOW_NEAR, Style.GLOW_OVER][level]
	var sc := _glow_base * (1.06 if level == 2 else 1.0)
	if ViewClock.is_frozen():
		_glow.modulate.a = alpha
		_glow.scale = sc
		return
	_glow_tween = create_tween()
	_glow_tween.tween_property(_glow, "modulate:a", alpha, 0.12)
	_glow_tween.parallel().tween_property(_glow, "scale", sc, 0.12)
