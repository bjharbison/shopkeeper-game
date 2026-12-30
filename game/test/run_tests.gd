extends SceneTree

## Minimal headless test runner for Phase 1.
##
## Run with:  godot --headless --path game --script res://test/run_tests.gd
## Exit code is 0 when every assertion passes, 1 otherwise, so CI can gate on it.
##
## Why not GUT: GUT is the intended framework (see README/DESIGN), but vendoring
## a specific GUT build couples the repo to one Godot/GUT version pair before the
## engine version is even pinned on the Spectre. This self-contained runner needs
## nothing but Godot 4 and exercises the same four behaviors GUT would. Swapping
## in GUT later is a drop-in: these tests map one-to-one onto GUT test methods.

const InputProviderCls := preload("res://input/input_provider.gd")
const TouchProviderCls := preload("res://input/touch_provider.gd")
const ReplayProviderCls := preload("res://input/replay_provider.gd")
const RecorderCls := preload("res://input/recorder.gd")

# Phase 2 game-loop pieces.
const GameConfigCls := preload("res://scripts/game_config.gd")
const ZonesCls := preload("res://scripts/zones.gd")
const SelectCls := preload("res://scripts/select.gd")
const ShopModelCls := preload("res://scripts/shop_model.gd")

# Phase 3 pieces.
const AssetLibraryCls := preload("res://scripts/assets.gd")
const AttractCls := preload("res://scripts/attract.gd")
const CornerHoldCls := preload("res://scripts/corner_hold.gd")

const LinesCls := preload("res://scripts/lines.gd")
const AssetCheckCls := preload("res://scripts/dev/asset_check.gd")
const ShopAudioCls := preload("res://scripts/audio.gd")

# M1-1 art bake-off (dev-only fixtures).
const BakeoffDataCls := preload("res://scripts/dev/bakeoff/bakeoff_data.gd")
const BakeoffArtCls := preload("res://scripts/dev/bakeoff/bakeoff_art.gd")
const BakeoffCls := preload("res://scripts/dev/bakeoff/bakeoff.gd")
const CelCameraCls := preload("res://scripts/dev/bakeoff/cel_camera.gd")

# M0-5 screenshot and fixture harness.
const DevArgsCls := preload("res://scripts/dev/dev_args.gd")
const FixturesCls := preload("res://scripts/dev/fixtures.gd")
const ViewClockCls := preload("res://scripts/view_clock.gd")
const BootCls := preload("res://scripts/boot.gd")

# M0-4 order picture bubble.
const PromptCls := preload("res://scripts/prompt.gd")
const BubbleLayoutCls := preload("res://scripts/bubble_layout.gd")
const OrderBubbleCls := preload("res://scripts/order_bubble.gd")

# M0-8 input hub.
const InputHubCls := preload("res://input/input_hub.gd")

# M0-9 screen fit.
const ScreenFitCls := preload("res://scripts/screen_fit.gd")

# M0-6 bot player (loaded by path so a missing file fails the tests, not the parse).
const BOT_PROVIDER_PATH := "res://input/bot_provider.gd"
const BOT_BRAIN_PATH := "res://scripts/dev/bot_brain.gd"
const BOT_RUN_PATH := "res://scripts/dev/bot_run.gd"

const FIXTURE_3PT := "res://test/fixtures/replay_3pt.jsonl"
const SEED := 20261025

var _pass := 0
var _fail := 0


func _initialize() -> void:
	print("== Shopkeeper Phase 1 tests ==")
	_test_replay_three_points()
	_test_recorder_round_trip()
	_test_first_finger_wins()
	_test_touch_keeps_every_edge()
	_test_coords_in_range()

	print("\n== Shopkeeper Phase 2 tests ==")
	_test_full_round_via_replay()
	_test_wrong_item_not_penalized()
	_test_release_outside_returns()
	_test_ten_round_playthrough()
	_test_config_interaction_mode()
	_test_config_hit_box_size()
	_test_config_file_parses()

	print("\n== Shopkeeper Phase 3 tests ==")
	_test_asset_present_and_fallback()
	_test_asset_format_priority()
	_test_attract_pause_and_resume()
	_test_corner_hold_exit()

	await _test_scenes_instantiate()   # needs a real frame for _ready to fire

	print("\n== M0-3 speech ==")
	_test_lines_csv_parsing()
	_test_lines_json_in_step_with_csv()
	_test_lines_follow_wording_rules()
	_test_speech_falls_back_to_device_voice()
	_test_speech_clip_wins()
	await _test_speech_no_voice_is_silent_and_safe()
	_test_speech_tts_knob_off()
	_test_speech_queue_and_cap()
	_test_speech_say_once()
	await _test_speech_unknown_slug()
	_test_speech_stop_clears_queue()
	_test_speech_lost_callback_does_not_stall()
	_test_speech_knobs()
	await _test_shop_speaks_order_and_kind_wrong_answer()
	_test_project_enables_text_to_speech()

	print("\n== M1-1 art bake-off ==")
	_test_bakeoff_shared_scene()
	_test_bakeoff_poses()
	_test_bakeoff_cel_camera_round_trip()
	_test_bakeoff_art_parts()
	_test_bakeoff_args()
	await _test_bakeoff_styles_put_slots_where_zones_says()

	print("\n== M0-5 screenshots ==")
	_test_dev_args()
	_test_view_clock()
	_test_fixture_table()
	await _test_fixtures_instantiate()
	await _test_fixture_states()
	await _test_fixture_determinism()
	await _test_boot_routes()
	_test_asset_check()

	print("\n== M0-10 start and replay targets ==")
	await _test_targets_not_hidden_by_background()

	print("\n== M0-4 bubble ==")
	_test_prompt_data()
	_test_model_current_prompt()
	_test_bubble_layout()
	_test_select_customer_tap_drag()
	_test_select_customer_tap_tap_tap()
	await _test_shop_bubble_and_tap_to_repeat()
	await _test_shop_wake_touch_grabs_nothing()
	await _test_shop_bubble_follows_the_next_order()
	await _test_bubble_fixtures()

	print("\n== M0-8 input hub ==")
	_test_hub_drain_and_last()
	_test_hub_pressed_edge()
	await _test_hub_ensure_and_shutdown()
	await _test_title_starts_through_hub()
	await _test_title_exit_corner_does_not_start()
	await _test_closing_replays_through_hub()
	await _test_title_ignores_carried_press()
	await _test_shop_ignores_carried_press()
	_test_no_input_events_above_input()
	await _test_recording_spans_scenes()   # changes the real scene

	print("\n== M0-9 screen fit ==")
	_test_fit_stage_in_window()
	_test_fit_stage_in_canvas()
	_test_fit_cover_scale()
	_test_fit_touch_stage()
	_test_fit_touch_old_behavior()
	_test_fit_drawn_slot_is_touched_slot()
	_test_fit_scenes_call_it()
	await _test_fit_scenes_cover_the_screen()

	print("\n== M0-6 bot ==")
	if _bot_scripts_exist():
		_test_bot_provider_samples()
		_test_bot_brain_screens()
		_test_bot_brain_shop_right_pick()
		_test_bot_brain_mistakes()
		_test_bot_brain_deterministic()
		_test_bot_brain_plays_the_rules()
		await _test_bot_observe_shop()
		_test_bot_dev_args()
		_test_bot_result_line()
		_test_bot_does_not_read_the_model()

	print("\n== M2-2 content ==")
	if _content_scripts_exist():
		_test_content_files_load()
		_test_content_builtin_matches_files()
		_test_content_falls_back()
		_test_content_problems()
		_test_content_phrases()
		_test_content_lines_in_step()
		_test_content_manifests_in_step()
		_test_content_golden_no_behavior_change()
		_test_content_customer_ids()
		_test_content_audio_pitches()
		_test_content_shop_source()

	print("\n== M2-3 activities ==")
	if _activity_scripts_exist():
		_test_activity_base_defaults()
		_test_serve_activity()
		_test_session_golden_no_behavior_change()
		_test_session_two_blocks()
		_test_session_plan_cleaning()
		_test_session_wrong_total()
		_test_zones_dests()
		_test_select_dests()
		await _test_shop_holds_a_session()
		_test_activities_stay_plain()

	print("\n== M1-3 style and carry pose ==")
	if _style_scripts_exist():
		_test_style_constants()
		_test_carry_pose_rest_and_lift()
		_test_carry_pose_tilt()
		_test_carry_pose_steady_hand()
		_test_carry_pose_release()
		_test_carry_pose_any_frame_rate()
		_test_carry_pose_shadow()
		_test_style_stays_plain()

	print("\n== M1-4a depth and motion ==")
	if _depth_scripts_exist():
		_test_soft_blob()
		await _test_depth_shelf_shadows()
		await _test_depth_customer_shadow_and_glow()
		await _test_depth_carry_and_return()
		await _test_depth_wrong_answer_and_regrab()
		await _test_depth_right_answer()
		await _test_depth_glow_levels()
		await _test_depth_tap_tap()
		await _test_depth_fixtures()

	print("\n== M2-4a themes and items ==")
	if _theme_scripts_exist():
		_test_themes_data()
		_test_themes_wording()
		_test_themes_manifests_and_pictures()
		_test_themes_drawings()
		_test_themes_colours_are_true()
		_test_theme_pick()
		_test_themes_shelf()
		await _test_themes_shop_scene()
		await _test_themes_title_to_shop()
		_test_themes_knobs_and_flags()
		await _test_themes_fixtures()

	print("\n== M2-4b chooser ==")
	_test_chooser_button_rects()
	_test_chooser_shown_themes()
	await _test_chooser_title_speaks_and_chooses()
	await _test_chooser_title_off_buttons()
	await _test_chooser_title_locks()
	await _test_chooser_title_quiet_repeats()
	await _test_chooser_title_any()
	_test_chooser_zones_rows()
	await _test_chooser_shelf_boards()
	_test_chooser_data_and_lines()
	await _test_chooser_backgrounds()
	_test_chooser_config()
	await _test_chooser_bot_observe()
	await _test_chooser_fixtures()

	print("\n== M2-5 customers ==")
	_test_customers_data()
	_test_customers_queue()
	_test_customers_model()
	_test_customers_moves()
	_test_customers_drawings()
	_test_customers_gen_args()
	_test_customers_pictures()
	await _test_customers_pitches_in_shop()
	await _test_customers_hand_over()
	await _test_customers_stand_on_the_floor()
	await _test_customers_last_one_stays()
	await _test_customers_giggle()
	await _test_customers_fixtures()

	if ResourceLoader.exists("res://scripts/turn_help.gd"):
		print("\n== M2-6 help ==")
		_test_help_strength_and_look()
		_test_help_quiet_clock()
		_test_help_select_blocked()
		_test_help_serve_activity()
		_test_help_config()
		await _test_help_shop_quiet()
		await _test_help_shop_not_counting()
		await _test_help_shop_three_wrong()
		await _test_help_shop_attract()
		_test_help_no_dead_end()
		await _test_help_follower()
		_test_help_bot()
		await _test_help_fixtures()
		await _test_till()
		await _test_m14b()
		await _test_close_waits_for_thanks()
		_test_export_presets()

	await _m32_run()
	await _m33_run()
	await _m34_run()
	await _m52a_run()
	_m52b_run()

	print("\n== %d passed, %d failed ==" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
		print("  PASS: %s" % msg)
	else:
		_fail += 1
		printerr("  FAIL: %s" % msg)
		print("  FAIL: %s" % msg)


# --- replay_provider: plays a known 3-point JSONL in order with right down/x/y -
func _test_replay_three_points() -> void:
	print("\n[replay_provider: 3-point JSONL in order]")
	var rp := ReplayProviderCls.new()
	var n := rp.load_file(FIXTURE_3PT)
	_check(n == 3, "loaded exactly 3 samples (got %d)" % n)
	rp.start()
	var expected := [
		{"x": 0.1, "y": 0.2, "down": false},
		{"x": 0.5, "y": 0.5, "down": true},
		{"x": 0.9, "y": 0.8, "down": true},
	]
	for i in expected.size():
		var p: Variant = rp.poll()
		_check(p != null, "sample %d present" % i)
		if p != null:
			_check(is_equal_approx(p.x, expected[i]["x"]), "sample %d x == %s" % [i, expected[i]["x"]])
			_check(is_equal_approx(p.y, expected[i]["y"]), "sample %d y == %s" % [i, expected[i]["y"]])
			_check(p.down == expected[i]["down"], "sample %d down == %s" % [i, expected[i]["down"]])
	_check(rp.poll() == null, "no 4th sample")


# --- recorder round-trip: record N, read back, assert equality -----------------
func _test_recorder_round_trip() -> void:
	print("\n[recorder: round-trips N pointers]")
	var path := "user://test_rec.jsonl"
	var rec := RecorderCls.new(null, path)
	rec.start()
	_check(rec.is_recording(), "recorder opened file for writing")
	var originals: Array = []
	for i in 5:
		var p := InputProviderCls.Pointer.new(float(i) * 0.1, float(i) / 4.0, 1.0 - float(i) / 4.0, i % 2 == 0, true)
		originals.append(p)
		rec.write_pointer(p)
	rec.stop()

	var rp := ReplayProviderCls.new()
	var n := rp.load_file(path)
	_check(n == originals.size(), "read back %d samples (got %d)" % [originals.size(), n])
	rp.start()
	for i in originals.size():
		var got: Variant = rp.poll()
		var o: Variant = originals[i]
		var ok: bool = got != null \
			and is_equal_approx(got.t, o.t) \
			and is_equal_approx(got.x, o.x) \
			and is_equal_approx(got.y, o.y) \
			and got.down == o.down \
			and got.present == o.present
		_check(ok, "sample %d round-trips (t/x/y/down/present)" % i)


# --- touch_provider: first finger wins -----------------------------------------
func _test_first_finger_wins() -> void:
	print("\n[touch_provider: first finger wins]")
	var tp := TouchProviderCls.new(Vector2(1000, 1000))
	tp.start()

	tp.feed_event(_touch(0, Vector2(100, 100), true))
	var p0: Variant = tp.poll()
	_check(p0 != null and p0.down and is_equal_approx(p0.x, 0.1), "first finger drives pointer")

	tp.feed_event(_touch(1, Vector2(900, 900), true))
	_check(tp.poll() == null, "second finger down is ignored")

	tp.feed_event(_drag(1, Vector2(800, 800)))
	_check(tp.poll() == null, "second finger drag is ignored")

	tp.feed_event(_drag(0, Vector2(500, 500)))
	var pd: Variant = tp.poll()
	_check(pd != null and is_equal_approx(pd.x, 0.5), "first finger drag is accepted")

	tp.feed_event(_touch(0, Vector2(500, 500), false))
	var pu: Variant = tp.poll()
	_check(pu != null and not pu.down, "first finger lift emits a release")

	tp.feed_event(_touch(1, Vector2(900, 900), true))
	var p1: Variant = tp.poll()
	_check(p1 != null and p1.down and is_equal_approx(p1.x, 0.9), "after release, the next finger wins")


# --- touch_provider: a tap shorter than a frame is still a tap -----------------
# Found 2026-12-21 (Design run, M5-1): the provider kept only its newest sample,
# so a press and its lift arriving between two polls reached the game as a lone
# "up". On a slow frame a child's quick tap did nothing at all.
func _test_touch_keeps_every_edge() -> void:
	print("\n[touch_provider: every press and lift reaches the game]")
	var tp := TouchProviderCls.new(Vector2(1000, 1000))
	tp.start()
	tp.feed_event(_touch(0, Vector2(200, 300), true))
	tp.feed_event(_touch(0, Vector2(200, 300), false))
	var a: Variant = tp.poll()
	var b: Variant = tp.poll()
	_check(a != null and a.down and is_equal_approx(a.x, 0.2), "a tap inside one frame: the press comes first")
	_check(b != null and not b.down, "then its lift")
	_check(tp.poll() == null, "then nothing")

	tp.feed_event(_touch(0, Vector2(100, 100), true))
	tp.feed_event(_drag(0, Vector2(300, 300)))
	tp.feed_event(_drag(0, Vector2(500, 500)))
	tp.feed_event(_drag(0, Vector2(700, 700)))
	tp.feed_event(_touch(0, Vector2(700, 700), false))
	var got: Array = []
	var p: Variant = tp.poll()
	while p != null:
		got.append(p)
		p = tp.poll()
	_check(got.size() == 3, "press, drags and lift inside one frame come out as press, newest drag, lift (got %d)" % got.size())
	if got.size() == 3:
		_check(got[0].down and is_equal_approx(got[0].x, 0.1), "the press keeps the place it happened (the grab is tried there)")
		_check(got[1].down and is_equal_approx(got[1].x, 0.7), "drags between two polls fold into the newest one")
		_check(not got[2].down and is_equal_approx(got[2].x, 0.7), "the lift is last")
		_check(got[0].t <= got[1].t and got[1].t <= got[2].t, "times never run backwards")

	# Two quick taps before one poll: four edges, in order.
	tp.feed_event(_touch(0, Vector2(100, 100), true))
	tp.feed_event(_touch(0, Vector2(100, 100), false))
	tp.feed_event(_touch(0, Vector2(900, 100), true))
	tp.feed_event(_touch(0, Vector2(900, 100), false))
	var downs := ""
	p = tp.poll()
	while p != null:
		downs += "d" if p.down else "u"
		p = tp.poll()
	_check(downs == "dudu", "two quick taps are two taps (got %s)" % downs)

	# stop() and start() forget anything not yet read.
	tp.feed_event(_touch(0, Vector2(100, 100), true))
	tp.stop()
	_check(tp.poll() == null, "stop() drops unread samples")
	tp.start()
	_check(tp.poll() == null, "start() begins empty")

	# The point of it: tap-then-tap picks a thing up from a tap that began and
	# ended between two frames.
	var zones = ZonesCls.new(6, 0.22, 0.33)
	var sel = SelectCls.new(zones, "tap_tap")
	var grabbed: Array = []
	sel.item_grabbed.connect(func(slot: int) -> void: grabbed.append(slot))
	var c: Vector2 = zones.slot_center(2)
	tp.feed_event(_touch(0, c * 1000.0, true))
	tp.feed_event(_touch(0, c * 1000.0, false))
	p = tp.poll()
	while p != null:
		sel.feed(p)
		p = tp.poll()
	_check(grabbed == [2], "a one-frame tap on a thing picks it up (got %s)" % str(grabbed))


# --- coordinates stay within 0..1 ----------------------------------------------
func _test_coords_in_range() -> void:
	print("\n[coordinates clamped to 0..1]")
	var tp := TouchProviderCls.new(Vector2(800, 600))
	tp.start()
	var cases := [Vector2(-50, -50), Vector2(1600, 1200), Vector2(400, 300)]
	for i in cases.size():
		tp.feed_event(_touch(0, cases[i], true))
		var p: Variant = tp.poll()
		var ok: bool = p != null and p.x >= 0.0 and p.x <= 1.0 and p.y >= 0.0 and p.y <= 1.0
		_check(ok, "touch case %d normalized into 0..1" % i)
		tp.feed_event(_touch(0, cases[i], false))
		tp.poll()

	var rp := ReplayProviderCls.new()
	rp.load_file(FIXTURE_3PT)
	rp.start()
	var s: Variant = rp.poll()
	var all_in_range := true
	while s != null:
		if s.x < 0.0 or s.x > 1.0 or s.y < 0.0 or s.y > 1.0:
			all_in_range = false
		s = rp.poll()
	_check(all_in_range, "all replay samples are within 0..1")


func _touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	return e


func _drag(index: int, pos: Vector2) -> InputEventScreenDrag:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	return e


# ======================= Phase 2: game loop ===================================
# These drive the real pieces (Zones, Select, ShopModel) exactly as the shop
# scene does, but with no window — gesture samples arrive through ReplayProvider,
# which is the point of the input seam. Pointer coordinates are computed from the
# live layout so the tests can't drift out of sync with Zones.

# Build a Select of the given mode over `zones`, replay `samples` through it (each
# sample is [x, y, down]) via ReplayProvider, and return what it emitted:
#   { "grabbed": [slot...], "released": [{slot, delivered}...], "moves": int }
func _run_gesture(zones, mode: String, samples: Array) -> Dictionary:
	var sel = SelectCls.new(zones, mode)
	var out := {"grabbed": [], "released": [], "moves": 0, "customer_taps": 0}
	sel.customer_tapped.connect(func(): out["customer_taps"] += 1)
	sel.item_grabbed.connect(func(i): out["grabbed"].append(i))
	sel.item_released.connect(func(i, d): out["released"].append({"slot": i, "dest": d, "delivered": d == 0}))
	sel.item_moved.connect(func(_p): out["moves"] += 1)

	var lines := PackedStringArray()
	var t := 0.0
	for s in samples:
		lines.append(JSON.stringify({"t": t, "x": s[0], "y": s[1], "down": s[2], "present": true}))
		t += 0.05
	var rp = ReplayProviderCls.new()
	rp.load_lines(lines)
	rp.start()
	var p = rp.poll()
	while p != null:
		sel.feed(p)
		p = rp.poll()
	return out


# A drag round: press the item, drag to the customer, release there.
func _drag_round_samples(item_center: Vector2, customer: Vector2) -> Array:
	var mid := item_center.lerp(customer, 0.5)
	return [
		[item_center.x, item_center.y, true],
		[mid.x, mid.y, true],
		[customer.x, customer.y, true],
		[customer.x, customer.y, false],
	]


func _customer_point(zones) -> Vector2:
	var dz = zones.customer_zone()
	return Vector2(dz.position.x + dz.size.x * 0.5, 0.5)


func _test_full_round_via_replay() -> void:
	print("\n[full round via replay: correct item delivered, till +1]")
	var cfg = GameConfigCls.new()   # defaults: drag mode
	var zones = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var model = ShopModelCls.new(cfg, SEED)
	model.start()
	zones.configure(model.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var order = model.order_slot()

	var res := _run_gesture(zones, "drag",
		_drag_round_samples(zones.slot_center(order), _customer_point(zones)))

	_check(res["grabbed"] == [order], "grabbed the order item (slot %d)" % order)
	_check(res["released"].size() == 1 and res["released"][0]["delivered"],
		"released over the customer (delivered)")
	_check(res["released"][0]["slot"] == order, "released the item that was grabbed")

	var result := model.deliver(order)
	_check(result == "correct", "model scores it correct")
	_check(model.till == 1, "till incremented to 1 (got %d)" % model.till)
	_check(model.round_index == 1, "advanced to next round")


func _test_wrong_item_not_penalized() -> void:
	print("\n[wrong item: not delivered to till, no penalty, customer repeats]")
	var cfg = GameConfigCls.new()
	var zones = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var model = ShopModelCls.new(cfg, SEED)
	model.start()
	zones.configure(model.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var order = model.order_slot()
	var wrong = (order + 1) % model.items_on_shelf

	var res := _run_gesture(zones, "drag",
		_drag_round_samples(zones.slot_center(wrong), _customer_point(zones)))
	_check(res["grabbed"] == [wrong], "grabbed a wrong item (slot %d)" % wrong)
	_check(res["released"][0]["delivered"], "was dropped on the customer")

	var result := model.deliver(wrong)
	_check(result == "wrong", "model scores it wrong")
	_check(model.till == 0, "till stays 0 (no penalty, got %d)" % model.till)
	_check(model.round_index == 0, "round does NOT advance")
	_check(model.order_slot() == order, "same customer keeps the same order")
	_check(model.wrong_attempts() == 1, "wrong attempt counted (drives brighter glow)")


func _test_release_outside_returns() -> void:
	print("\n[release outside any zone: item returns, nothing delivered]")
	var cfg = GameConfigCls.new()
	var zones = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var model = ShopModelCls.new(cfg, SEED)
	model.start()
	zones.configure(model.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var order = model.order_slot()
	var c = zones.slot_center(order)
	# Grab the item, then release back on the shelf (outside the customer zone).
	var samples := [
		[c.x, c.y, true],
		[c.x, c.y, true],
		[c.x, c.y, false],
	]
	var res := _run_gesture(zones, "drag", samples)
	_check(res["grabbed"] == [order], "grabbed the item")
	_check(res["released"].size() == 1 and not res["released"][0]["delivered"],
		"released outside customer zone (NOT delivered)")
	_check(not zones.in_customer_zone(c), "the release point is indeed outside the drop zone")


func _test_ten_round_playthrough() -> void:
	print("\n[ten-round replay: plays through to closing time]")
	var cfg = GameConfigCls.new()   # rounds_per_session = 10
	var zones = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var model = ShopModelCls.new(cfg, SEED)
	model.start()
	zones.configure(model.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)

	var safety := 0
	while not model.is_closing() and safety < 100:
		var order = model.order_slot()
		var res := _run_gesture(zones, "drag",
			_drag_round_samples(zones.slot_center(order), _customer_point(zones)))
		var ok: bool = res["released"].size() == 1 and res["released"][0]["delivered"] \
			and res["released"][0]["slot"] == order
		if not ok:
			break
		model.deliver(order)
		safety += 1

	_check(model.is_closing(), "reached closing time")
	_check(model.till == cfg.rounds_per_session, "till == %d after playthrough (got %d)"
		% [cfg.rounds_per_session, model.till])
	_check(safety == cfg.rounds_per_session, "took exactly %d rounds (got %d)"
		% [cfg.rounds_per_session, safety])


func _test_config_interaction_mode() -> void:
	print("\n[config: interaction_mode routes drag vs tap_tap differently]")
	var cfg = GameConfigCls.new()
	var zones = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var model = ShopModelCls.new(cfg, SEED)
	model.start()
	zones.configure(model.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var order = model.order_slot()
	var item_c = zones.slot_center(order)
	var cust = _customer_point(zones)

	# One continuous drag (press item, drag to customer, release) ...
	var drag_samples := _drag_round_samples(item_c, cust)

	# ... in DRAG mode: delivers in one gesture.
	var drag_res := _run_gesture(zones, "drag", drag_samples)
	_check(drag_res["released"].size() == 1 and drag_res["released"][0]["delivered"],
		"drag mode: one drag delivers")

	# ... in TAP_TAP mode: the same single gesture only PICKS UP (no delivery);
	# delivery needs a second, separate tap on the customer.
	var tap_res := _run_gesture(zones, "tap_tap", drag_samples)
	_check(tap_res["grabbed"] == [order], "tap_tap mode: first tap picks the item up")
	_check(tap_res["released"].size() == 0, "tap_tap mode: a drag does NOT deliver")

	var two_taps := [
		[item_c.x, item_c.y, true], [item_c.x, item_c.y, false],   # tap item
		[cust.x, cust.y, true], [cust.x, cust.y, false],           # tap customer
	]
	var tap_res2 := _run_gesture(zones, "tap_tap", two_taps)
	_check(tap_res2["released"].size() == 1 and tap_res2["released"][0]["delivered"],
		"tap_tap mode: item-tap then customer-tap delivers")


func _test_config_hit_box_size() -> void:
	print("\n[config: larger hit_box_size widens the pickable area]")
	# One slot, so there are no neighbors to muddy the test.
	var small = ZonesCls.new(1, 0.10, 0.33)
	var big = ZonesCls.new(1, 0.30, 0.33)
	var c = small.slot_center(0)
	var off: Vector2 = c + Vector2(0.08, 0.08)   # ~0.08 away on each axis
	_check(small.item_at(off) == -1, "small hit box: off-center point misses the item")
	_check(big.item_at(off) == 0, "large hit box: same point now hits the item")


func _test_config_file_parses() -> void:
	print("\n[config: res://config.cfg parses, and overrides are actually read]")
	# Regression guard: ConfigFile rejects bare string values, which silently
	# drops the WHOLE file back to defaults. Prove the shipped file parses.
	var cf := ConfigFile.new()
	_check(cf.load("res://config.cfg") == OK, "config.cfg parses cleanly (no bad values)")

	# Prove load_from genuinely reads a file rather than returning defaults: write
	# a config with non-default values to user:// and read them back.
	var tmp := "user://test_config.cfg"
	var w := ConfigFile.new()
	w.set_value("interaction", "interaction_mode", "tap_tap")
	w.set_value("interaction", "hit_box_size", 0.44)
	w.set_value("session", "rounds_per_session", 3)
	w.set_value("session", "hint_glow", "off")
	w.save(tmp)
	var cfg = GameConfigCls.new().load_from(tmp)
	_check(cfg.interaction_mode == "tap_tap", "read interaction_mode from file")
	_check(is_equal_approx(cfg.hit_box_size, 0.44), "read hit_box_size from file")
	_check(cfg.rounds_per_session == 3, "read rounds_per_session from file")
	_check(cfg.hint_glow == false, "read hint_glow=off as false")


# ======================= Phase 3: packaging / polish =========================

# --- asset-swap seam: present asset used; missing slug falls back, no crash ----
func _test_asset_present_and_fallback() -> void:
	print("\n[assets: present slug is used; missing slug falls back to a placeholder]")
	AssetLibraryCls.reset_cache()

	# A committed placeholder exists for this slug → it is resolved and loaded.
	_check(AssetLibraryCls.sprite_path("item_apple") == "res://assets/sprites/item_apple.png",
		"resolves item_apple to its real file")
	var tex = AssetLibraryCls.texture("item_apple")
	_check(tex != null and tex is Texture2D, "present sprite loads as a Texture2D")
	_check(not (tex is PlaceholderTexture2D), "present sprite is the real asset, not the placeholder")

	# A slug with no file resolves to "" and hands back a non-null placeholder,
	# so the view can always assign Sprite2D.texture without crashing.
	_check(AssetLibraryCls.sprite_path("no_such_slug_xyz") == "", "missing slug resolves to empty path")
	var fb = AssetLibraryCls.texture("no_such_slug_xyz")
	_check(fb != null and fb is PlaceholderTexture2D, "missing sprite falls back to a PlaceholderTexture2D (no crash)")

	# A present SFX placeholder (wav) is used; a missing one is silent (null).
	_check(AssetLibraryCls.sfx("pop") != null, "present SFX placeholder (pop.wav) loads")
	_check(AssetLibraryCls.voice("no_such_voice_xyz") == null, "missing voice is silent (null), not an error")


# --- format priority: a real .ogg wins over a placeholder .wav at the same slug -
func _test_asset_format_priority() -> void:
	print("\n[assets: .ogg (real) is preferred over .wav (placeholder) for the same slug]")
	var dir := "user://asset_prio_test/"
	DirAccess.make_dir_recursive_absolute(dir)
	_write_empty(dir + "x.wav")
	_write_empty(dir + "x.ogg")
	var both := AssetLibraryCls.resolve(dir, "x", AssetLibraryCls.AUDIO_EXTS)
	_check(both.ends_with("x.ogg"), "with both present, .ogg (the real format) is chosen")

	DirAccess.remove_absolute(dir + "x.ogg")
	var wav_only := AssetLibraryCls.resolve(dir, "x", AssetLibraryCls.AUDIO_EXTS)
	_check(wav_only.ends_with("x.wav"), "with the .ogg gone, it falls back to the .wav placeholder")

	_check(AssetLibraryCls.resolve(dir, "nope", AssetLibraryCls.AUDIO_EXTS) == "",
		"a slug with no file resolves to empty")
	# tidy up
	DirAccess.remove_absolute(dir + "x.wav")
	DirAccess.remove_absolute(dir)


func _write_empty(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string("x")
		f.close()


# --- attract pause: trips after the idle timeout, resumes on activity ----------
func _test_attract_pause_and_resume() -> void:
	print("\n[attract: idle for the timeout pauses; a touch resumes; absent trips instantly]")
	var a = AttractCls.new(1.0)   # 1 second idle timeout
	_check(not a.is_attracting(), "starts in active play")
	_check(not a.tick(0.5), "still playing after 0.5s idle")
	_check(a.tick(0.6), "attract trips once total idle crosses the timeout (1.1s)")
	_check(a.is_attracting(), "now attracting")

	var resumed: bool = a.notice_activity()
	_check(resumed, "a touch while attracting reports a resume (to swallow that sample)")
	_check(not a.is_attracting(), "resumed back to play")
	_check(not a.tick(0.5), "idle clock reset on resume (0.5s < 1.0s)")

	# present=false (camera: nobody there) attracts immediately, before any timeout.
	var b = AttractCls.new(20.0)
	b.notice_absent()
	_check(b.tick(0.0), "present=false trips attract immediately, regardless of timeout")


# --- parent-exit: fires only on a sustained corner hold, never on normal play --
func _test_corner_hold_exit() -> void:
	print("\n[parent-exit: a sustained top-right corner hold fires; normal play does not]")
	# Sustained hold in the extreme corner completes once it reaches the duration.
	var c = CornerHoldCls.new(1.0)
	_check(not c.update(0.97, 0.03, true, 0.5), "0.5s corner hold: not yet")
	_check(c.update(0.97, 0.03, true, 0.6), "crossing 1.0s of corner hold fires")

	# Normal play never reaches it: a long press in the middle of the screen...
	var c2 = CornerHoldCls.new(1.0)
	_check(not c2.update(0.5, 0.5, true, 2.0), "a 2s hold in mid-screen does NOT fire")
	# ...nor a long press on a shelf item (right side but below the corner wedge).
	_check(not c2.update(0.93, 0.30, true, 2.0), "a 2s hold on a shelf item does NOT fire")

	# Sliding out of the corner resets the timer (so a brush-past can't accumulate).
	var c3 = CornerHoldCls.new(1.0)
	_check(not c3.update(0.97, 0.03, true, 0.8), "0.8s in the corner")
	_check(not c3.update(0.5, 0.5, true, 0.8), "moved out: resets, does not fire")
	_check(not c3.update(0.97, 0.03, true, 0.3), "back in corner: only 0.3s accrued, not yet")
	_check(c3.update(0.97, 0.03, true, 0.8), "fires once the fresh hold reaches 1.0s")

	# Lifting the finger resets too.
	var c4 = CornerHoldCls.new(1.0)
	_check(not c4.update(0.97, 0.03, true, 0.9), "0.9s held")
	_check(not c4.update(0.97, 0.03, false, 0.9), "finger lifted: resets")
	_check(not c4.update(0.97, 0.03, true, 0.9), "fresh hold at 0.9s has not fired yet")


func _test_scenes_instantiate() -> void:
	print("\n[scenes: title/shop/closing build without script errors]")
	var insts := []
	for path in ["res://scenes/title.tscn", "res://scenes/shop.tscn", "res://scenes/closing.tscn"]:
		var ps := load(path)
		_check(ps != null, "%s loads as a PackedScene" % path)
		if ps == null:
			continue
		var inst = ps.instantiate()
		if path.ends_with("shop.tscn"):
			inst.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
		_check(inst != null, "%s instantiates" % path)
		get_root().add_child(inst)   # enters tree; _ready runs on the next frame
		insts.append({"path": path, "node": inst})

	# In a SceneTree script, _ready is deferred to the next processed frame.
	await process_frame

	for entry in insts:
		var inst = entry["node"]
		_check(inst.is_node_ready() and inst.get_child_count() > 0,
			"%s built its view on _ready (%d children)" % [entry["path"], inst.get_child_count()])
		get_root().remove_child(inst)
		inst.free()
	InputHubCls.shutdown()


# ============================ M0-3: customers talk ============================

## A device voice for tests: remembers what it was asked to say and holds each
## line "in the air" until the test calls finish().
class FakeSpeech extends ShopAudio.SpeechBackend:
	var utterances: Array = []      # [text, pitch, rate]
	var is_available := true
	var stopped := 0
	var auto := false               # M3-2: finish every line as soon as it starts
	var _pending: Callable = Callable()

	func available() -> bool:
		return is_available

	func speak(text: String, pitch: float, rate: float, on_done: Callable) -> void:
		utterances.append([text, pitch, rate])
		if auto:
			on_done.call()
			return
		_pending = on_done

	func stop() -> void:
		stopped += 1
		_pending = Callable()

	func finish() -> void:
		var cb := _pending
		_pending = Callable()
		if cb.is_valid():
			cb.call()


func _no_clips(_slug: String) -> bool:
	return false


## A ShopAudio outside the tree, with a fake voice and no recorded clips.
func _speech_audio(fake: FakeSpeech, overrides: Dictionary = {}) -> ShopAudio:
	var a = ShopAudioCls.new()
	a.config(GameConfigCls.new().set_overrides(overrides))
	a.set_clip_lookup(_no_clips)
	if fake != null:
		a.set_speech_backend(fake)
	return a


func _csv_path() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../tools/voice_lines.csv").simplify_path()


func _test_lines_csv_parsing() -> void:
	print("\n[lines: CSV rows parse with quotes, commas and escapes]")
	var f := LinesCls.parse_csv_line('a,b,0.9,"Can I have an apple, please?"')
	_check(f.size() == 4, "quoted comma stays in one field (got %d fields)" % f.size())
	_check(f.size() == 4 and f[3] == "Can I have an apple, please?", "last field is the whole sentence")
	var g := LinesCls.parse_csv_line('x,"say ""hi"""')
	_check(g.size() == 2 and g[1] == 'say "hi"', 'doubled quote becomes one quote')
	var t: Dictionary = LinesCls.table_from_csv_text(
		"# a comment\n\nslug,voice,speed,text\nhello,v,1.0,\"Hi, you!\"\n# another\nbye,v,1.0,Bye!\n")
	_check(t.size() == 2 and t.get("hello") == "Hi, you!" and t.get("bye") == "Bye!",
		"comments, blank lines and the header are skipped")
	_check(LinesCls.table_from_csv_text("a,b\n1,2\n").is_empty(), "a CSV without slug and text columns gives an empty table")


func _test_lines_json_in_step_with_csv() -> void:
	print("\n[lines: data/lines.json matches tools/voice_lines.csv]")
	_check(LinesCls.load_table() == 705, "lines.json holds 705 lines (89 + 370 counting lines, M3-2, + 244 colour, size and shape lines, M3-3, + 2 restock lines, M3-4) (got %d)" % LinesCls.load_table())
	_check(LinesCls.text("order_apple") == "Can I have an apple, please?", "order_apple text")
	_check(LinesCls.text("oops_bread") == "Hee hee, that's some bread!", "oops_bread text")
	_check(LinesCls.has("thanks") and not LinesCls.has("nope"), "has() knows real slugs only")
	_check(LinesCls.text("nope") == "", "unknown slug gives empty text")
	if not FileAccess.file_exists(_csv_path()):
		print("  (tools/voice_lines.csv not present; skipping the in-step check)")
		return
	var csv: Dictionary = LinesCls.table_from_csv_text(FileAccess.get_file_as_string(_csv_path()))
	_check(csv.size() == 705, "the real CSV has 705 slugs (got %d)" % csv.size())
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(LinesCls.PATH))
	_check(parsed is Dictionary and parsed == csv, "lines.json equals the CSV (if not: run tools/gen_lines.sh)")


func _test_lines_follow_wording_rules() -> void:
	print("\n[lines: wording rules from LEARNING section 5]")
	LinesCls.load_table()
	var order_re := RegEx.new()
	order_re.compile("^Can I have (a|an|some) [a-z]+, please\\?$")
	var counted_re := RegEx.new()
	counted_re.compile("^Can I have (one|two|three|four|five|six|seven|eight|nine|ten) [a-z]+, please\\?$")
	var counted_orders := 0
	# M3-3: colour, size and shape orders, each in its own frame.
	var color_slug := RegEx.create_from_string("^order_.+_(red|blue|yellow|green|orange|purple|pink|brown|black|white)$")
	var color_re := RegEx.create_from_string("^Can I have the (red|blue|yellow|green|orange|purple|pink|brown|black|white) [a-z]+, please\\?$")
	var size_slug := RegEx.create_from_string("^order_.+_(big|small)$")
	var size_re := RegEx.create_from_string("^Can I have the (big|small) [a-z]+, please\\?$")
	var shape_orders := 0
	var color_orders := 0
	var size_orders := 0
	var attr_ok := true
	var word_re := RegEx.new()
	word_re.compile("[A-Za-z']+")
	var banned := ["no", "wrong", "bad", "oops", "hurry", "quick", "time", "lose"]
	var orders_ok := true
	var words_ok := true
	var length_ok := true
	var orders := 0
	for slug in LinesCls.slugs():
		var text: String = LinesCls.text(slug)
		if slug.begins_with("order_") and RegEx.create_from_string("_x[0-9]+$").search(slug) != null:
			counted_orders += 1
			if counted_re.search(text) == null:
				orders_ok = false
				print("    bad counted order frame: %s = %s" % [slug, text])
		elif color_slug.search(slug) != null:
			color_orders += 1
			if color_re.search(text) == null:
				attr_ok = false
				print("    bad colour order frame: %s = %s" % [slug, text])
		elif size_slug.search(slug) != null:
			size_orders += 1
			if size_re.search(text) == null:
				attr_ok = false
				print("    bad size order frame: %s = %s" % [slug, text])
		elif slug.begins_with("order_shape_"):
			shape_orders += 1
			if order_re.search(text) == null:
				attr_ok = false
				print("    bad shape order frame: %s = %s" % [slug, text])
		elif slug.begins_with("order_"):
			orders += 1
			if order_re.search(text) == null:
				orders_ok = false
				print("    bad order frame: %s = %s" % [slug, text])
		var lower := text.to_lower()
		if lower.contains("try again") or lower.contains("last chance"):
			words_ok = false
		for sentence in text.replace("!", ".").replace("?", ".").replace("…", ".").split(".", false):
			var n := 0
			for m in word_re.search_all(sentence):
				n += 1
				if m.get_string().to_lower() in banned:
					words_ok = false
					print("    banned word in %s: %s" % [slug, m.get_string()])
			if n > 8:
				length_ok = false
				print("    too long: %s" % slug)
	_check(orders == 41 and counted_orders == 180 and orders_ok, "all 41 order lines are 'Can I have <a|an|some> <word>, please?' and all 180 counted ones 'Can I have <number> <word>, please?' (%d, %d)" % [orders, counted_orders])
	_check(shape_orders == 6 and color_orders == 80 and size_orders == 36 and attr_ok, "6 shape, 80 colour and 36 size orders, all in their frames (M3-3) (%d, %d, %d)" % [shape_orders, color_orders, size_orders])
	_check(words_ok, "no line uses a word the game never says")
	_check(length_ok, "every sentence is at most 8 words")


func _test_speech_falls_back_to_device_voice() -> void:
	print("\n[speech: no clip -> the device voice says the line]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake, {"voice_speed": 0.8})
	a.play_order("apple", 2)
	_check(fake.utterances.size() == 1, "one utterance reached the voice")
	if fake.utterances.size() == 1:
		_check(fake.utterances[0][0] == "Can I have an apple, please?", "the words are the order line")
		_check(is_equal_approx(fake.utterances[0][1], 0.95), "customer 2 speaks at pitch 0.95")
		_check(is_equal_approx(fake.utterances[0][2], 0.8), "rate is voice_speed")
	var log: Array = a.spoken_log()
	_check(log.size() == 1 and log[0]["backend"] == "tts" and log[0]["slug"] == "order_apple"
		and log[0]["customer"] == 2 and log[0]["text"] == "Can I have an apple, please?",
		"spoken log records slug, text, backend tts and customer")
	_check(a.is_speaking(), "is_speaking while the line is in the air")
	fake.finish()
	_check(not a.is_speaking(), "not speaking once the voice finished")
	_check(is_equal_approx(ShopAudioCls.tts_pitch_for(1), 1.25) and is_equal_approx(ShopAudioCls.tts_pitch_for(4), 0.80)
		and is_equal_approx(ShopAudioCls.tts_pitch_for(5), 1.35) and is_equal_approx(ShopAudioCls.tts_pitch_for(-1), 1.0)
		and is_equal_approx(ShopAudioCls.tts_pitch_for(99), 1.0), "each customer keeps one pitch; unknown is 1.0")
	a.play_thanks(3)
	a.play_oops("teddy", 3)
	_check(fake.utterances.size() == 2 and fake.utterances[1][0] == "Thank you!", "play_thanks says the thanks line")
	fake.finish()
	_check(fake.utterances.size() == 3 and fake.utterances[2][0] == "Hee hee, that's a teddy!", "play_oops names what she gave")
	a.clear_spoken_log()
	_check(a.spoken_log().is_empty(), "clear_spoken_log empties the log")
	a.free()


func _test_speech_clip_wins() -> void:
	print("\n[speech: a recorded clip wins over the device voice]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake)
	a.set_clip_lookup(func(s: String) -> bool: return s == "thanks_c2" or s == "thanks")
	var r: Dictionary = a._resolve("thanks", 2)
	_check(r["backend"] == "clip" and r["slug"] == "thanks_c2", "per-customer clip wins (got %s/%s)" % [r["backend"], r["slug"]])
	a.set_clip_lookup(func(s: String) -> bool: return s == "thanks")
	r = a._resolve("thanks", 2)
	_check(r["backend"] == "clip" and r["slug"] == "thanks", "shared clip is next (got %s/%s)" % [r["backend"], r["slug"]])
	a.set_clip_lookup(_no_clips)
	r = a._resolve("thanks", 2)
	_check(r["backend"] == "tts" and r["slug"] == "thanks", "no clip: device voice")
	a.free()


func _test_speech_no_voice_is_silent_and_safe() -> void:
	print("\n[speech: no voice on the device -> silent, queue still drains]")
	var fake := FakeSpeech.new()
	fake.is_available = false
	var a := _speech_audio(fake)
	a.play_order("apple", 1)
	a.play_thanks(1)
	_check(fake.utterances.is_empty(), "nothing was sent to a voice that is not there")
	await process_frame
	await process_frame
	var log: Array = a.spoken_log()
	_check(log.size() == 2 and log[0]["backend"] == "none" and log[1]["backend"] == "none", "both lines logged as none")
	_check(not a.is_speaking(), "queue drained")
	# The real device backend in this headless run has no voice either.
	var b = ShopAudioCls.new()
	b.config(GameConfigCls.new())
	b.set_clip_lookup(_no_clips)
	b.play_order("apple", 1)
	await process_frame
	_check(b.spoken_log().size() == 1 and b.spoken_log()[0]["backend"] == "none" and not b.is_speaking(),
		"default backend without a voice: none, no error")
	a.free()
	b.free()


func _test_speech_tts_knob_off() -> void:
	print("\n[speech: tts knob off -> device voice is not used]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake, {"tts": "off"})
	a.play_order("apple", 1)
	_check(fake.utterances.is_empty() and a.spoken_log()[0]["backend"] == "none", "tts=off gives none")
	a.free()


func _test_speech_queue_and_cap() -> void:
	print("\n[speech: lines wait their turn; the queue is capped]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake)
	a.say("thanks")
	a.say("order_apple")
	_check(fake.utterances.size() == 1, "second line waits while the first is spoken")
	fake.finish()
	_check(fake.utterances.size() == 2 and fake.utterances[0][0] == "Thank you!"
		and fake.utterances[1][0] == "Can I have an apple, please?", "lines are spoken in order")
	fake.finish()
	_check(not a.is_speaking(), "idle after both")

	fake.utterances.clear()
	for id in ["apple", "bread", "teddy", "fish", "hat"]:
		a.say("order_" + id)
	var said: Array = []
	for i in 10:
		if not a.is_speaking():
			break
		fake.finish()
	for u in fake.utterances:
		said.append(u[0])
	_check(said.size() == 4, "5 quick lines -> 1 speaking + 3 waiting (got %d)" % said.size())
	_check(said.size() == 4 and said[0] == "Can I have an apple, please?", "the line being spoken is never dropped")
	_check(said.size() == 4 and said[3] == "Can I have a hat, please?" and not said.has("Can I have some bread, please?"),
		"the newest is kept, the oldest waiting line is dropped")
	a.free()


func _test_speech_say_once() -> void:
	print("\n[speech: say_once does not stack the same line]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake)
	a.say_once("order_apple", 1)
	a.say_once("order_apple", 1)
	a.say_once("order_apple", 1)
	fake.finish()
	_check(fake.utterances.size() == 1 and not a.is_speaking(), "three say_once calls while speaking -> one utterance")
	a.say("thanks")
	a.say_once("order_apple")
	a.say_once("order_apple")
	fake.finish()
	fake.finish()
	_check(fake.utterances.size() == 3, "a queued line is not queued twice either")
	a.free()


func _test_speech_unknown_slug() -> void:
	print("\n[speech: unknown slug -> none, no error]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake)
	a.say("order_spaceship", 1)
	await process_frame
	_check(fake.utterances.is_empty() and a.spoken_log()[0]["backend"] == "none" and not a.is_speaking(),
		"unknown slug is silent and the queue moves on")
	a.free()


func _test_speech_stop_clears_queue() -> void:
	print("\n[speech: stop_speech clears everything]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake)
	a.say("thanks")
	a.say("order_apple")
	a.stop_speech()
	_check(not a.is_speaking() and fake.stopped >= 1, "stopped and idle")
	fake.finish()
	_check(fake.utterances.size() == 1, "the waiting line was dropped")
	a.say("order_hat")
	_check(fake.utterances.size() == 2, "speech works again after a stop")
	a.free()


func _test_speech_lost_callback_does_not_stall() -> void:
	print("\n[speech: a voice that never reports the end does not silence the game]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake)
	a.say("thanks")
	a.say("order_apple")
	a._process(5.0)
	_check(fake.utterances.size() == 1, "a slow line is given time")
	a._process(6.0)
	_check(fake.utterances.size() == 2 and fake.utterances[1][0] == "Can I have an apple, please?",
		"after the timeout the next line is spoken")
	a.free()


func _test_speech_knobs() -> void:
	print("\n[speech: knobs]")
	var d = GameConfigCls.new()
	_check(is_equal_approx(d.voice_speed, 0.9) and d.tts == true and d.tts_voice == "" and d.tts_volume == 80,
		"defaults: voice_speed 0.9, tts on, no preferred voice, volume 80")
	var shipped = GameConfigCls.new().load_from("res://config.cfg")
	_check(is_equal_approx(shipped.voice_speed, 0.9) and shipped.tts and shipped.tts_volume == 80, "config.cfg ships the same defaults")
	var tmp := "user://test_voice.cfg"
	var w := ConfigFile.new()
	w.set_value("voice", "voice_speed", 9.0)
	w.set_value("voice", "tts", "off")
	w.set_value("voice", "tts_voice", "Samantha")
	w.set_value("voice", "tts_volume", 500)
	w.save(tmp)
	var cfg = GameConfigCls.new().load_from(tmp)
	_check(is_equal_approx(cfg.voice_speed, 2.0), "voice_speed clamps to 2.0")
	_check(cfg.tts == false and cfg.tts_voice == "Samantha", "tts and tts_voice read from file")
	_check(cfg.tts_volume == 100, "tts_volume clamps to 100")


func _test_shop_speaks_order_and_kind_wrong_answer() -> void:
	print("\n[shop: the customer speaks the order; a wrong item is named kindly and the order repeats]")
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	shop.set_model_seed(SEED)
	get_root().add_child(shop)
	await process_frame
	var fake := FakeSpeech.new()
	var audio: ShopAudio = shop.audio()
	audio.set_clip_lookup(_no_clips)
	audio.stop_speech()
	audio.clear_spoken_log()
	audio.set_speech_backend(fake)
	var model = shop.model()
	shop._present_turn()
	var log: Array = audio.spoken_log()
	_check(log.size() == 1 and log[0]["slug"] == "order_" + model.order_item() and log[0]["backend"] == "tts",
		"first spoken line is the order")
	var wrong: int = (model.order_slot() + 1) % model.items_on_shelf
	var offered: String = model.shelf_item(wrong)
	shop._on_item_released(wrong, 0)
	for i in 4:
		fake.finish()
	log = audio.spoken_log()
	_check(log.size() == 3 and log[1]["slug"] == "oops_" + offered, "then she hears what she gave (oops_%s)" % offered)
	_check(log.size() == 3 and log[2]["slug"] == "order_" + model.order_item(), "then the same order again")
	_check(model.till == 0, "nothing is lost")
	get_root().remove_child(shop)
	_check(not audio.is_speaking(), "leaving the scene stops speech")
	shop.free()
	# The giggle was still playing; give the audio server a moment to let go of
	# it so the run ends without a leak warning.
	await create_timer(0.25).timeout


func _test_project_enables_text_to_speech() -> void:
	print("\n[project: text to speech is switched on]")
	_check(ProjectSettings.get_setting("audio/general/text_to_speech", false) == true, "audio/general/text_to_speech is true")


# --- M1-1 art bake-off -------------------------------------------------------
# The three style fixtures must show the SAME scene, placed where the rules say
# things are, so Brian compares styles and nothing else.

func _test_bakeoff_shared_scene() -> void:
	print("\n[bakeoff: one shared scene]")
	var d = BakeoffDataCls.new()
	_check(d.ITEMS.size() == 6, "the shelf has six items")
	_check(d.order_slot() >= 0, "the ordered item is on the shelf")
	var z = ZonesCls.new(6, 0.22, 0.33)
	var same := true
	for i in 6:
		if not d.slot_center(i).is_equal_approx(z.slot_center(i)):
			same = false
	_check(same, "slot centres come straight from Zones with the shipped knobs")
	_check(LinesCls.text("order_" + d.ORDER_ITEM) != "", "the order has a spoken line (order_%s)" % d.ORDER_ITEM)
	var sprites := true
	for id in d.ITEMS:
		if not FileAccess.file_exists("res://assets/sprites/item_%s.png" % id):
			sprites = false
	_check(sprites, "every bake-off item is an existing item_<id> slug")
	_check(d.zones.in_customer_zone(d.CUSTOMER_FEET) and d.zones.in_customer_zone(d.CUSTOMER_HANDS), "the customer stands and receives inside the drop zone")


func _test_bakeoff_poses() -> void:
	print("\n[bakeoff: motion frames]")
	var d = BakeoffDataCls.new()
	var rest: Dictionary = d.pose(0)
	_check(rest["squash"] == Vector2.ONE and rest["lift"] == 0.0 and not rest["held"] and rest["bubble"] and not rest["happy"], "frame 0 is the still picture: at rest, bubble shown, nothing held")
	var bounce_ok := true
	var volume_ok := true
	var moved := false
	for f in range(1, 5):
		var p: Dictionary = d.pose(f)
		if p["held"] or not p["bubble"]:
			bounce_ok = false
		var area: float = p["squash"].x * p["squash"].y
		if area < 0.96 or area > 1.04:
			volume_ok = false
		if p["squash"] != Vector2.ONE or p["lift"] > 0.0:
			moved = true
		if p["lift"] < 0.0 or p["lift"] > 0.06:
			bounce_ok = false
	_check(bounce_ok and moved, "frames 1-4 are the customer's hop: nothing held, a small lift")
	_check(volume_ok, "squash and stretch keep the customer's size (width x height within 4%)")
	var held_ok := true
	var in_stage := true
	for f in range(5, 9):
		var p: Dictionary = d.pose(f)
		if not p["held"]:
			held_ok = false
		var at: Vector2 = p["held_at"]
		if at.x < 0.05 or at.x > 0.95 or at.y < 0.05 or at.y > 0.95:
			in_stage = false
	_check(held_ok, "frames 5-8 carry the ordered item")
	_check(in_stage, "the carried item stays well inside the stage")
	_check(d.zones.slot_rect(d.order_slot()).has_point(d.pose(5)["held_at"]), "frame 5: picked up, still over its own slot")
	var last: Dictionary = d.pose(8)
	_check(d.zones.in_customer_zone(last["held_at"]) and last["happy"] and not last["bubble"], "frame 8: handed over in the drop zone, customer happy, bubble gone")
	_check(d.pose(99)["frame"] == 8 and d.pose(-3)["frame"] == 0, "frame numbers out of range clamp")


func _test_bakeoff_cel_camera_round_trip() -> void:
	print("\n[bakeoff: 3D camera maps stage to room and back]")
	var cam = CelCameraCls.new(Vector3(0.0, 2.9, 10.0), Vector3(0.0, 1.25, 0.0), 46.0)
	var worst := 0.0
	for uv in [Vector2(0.5, 0.5), Vector2(0.1, 0.1), Vector2(0.9, 0.2), Vector2(0.165, 0.86), Vector2(0.96, 0.98)]:
		for z in [0.0, 1.0, 3.0]:
			var back: Vector2 = cam.project(cam.to_plane(uv, z))
			worst = maxf(worst, back.distance_to(uv))
	_check(worst < 0.0001, "project(to_plane(uv)) returns uv (worst error %.6f)" % worst)
	_check(absf(cam.to_plane(Vector2(0.3, 0.7), 1.5).z - 1.5) < 0.0001, "to_plane lands on the plane asked for")
	_check(cam.project(Vector3(0, 0, 50)) == Vector2(-1, -1), "a point behind the camera is reported as off stage")
	_check(cam.world_per_stage_width(0.0) > cam.world_per_stage_width(3.0), "nearer planes span less of the room")


func _test_bakeoff_art_parts() -> void:
	print("\n[bakeoff: drawn parts]")
	var all_have := true
	var fits := true
	for id in BakeoffDataCls.ITEMS:
		var parts: Array = BakeoffArtCls.item_parts(id)
		if parts.is_empty():
			all_have = false
		for p in parts:
			var pts: PackedVector2Array = p["pts"] if p.has("pts") else p["line"]
			for v in pts:
				if absf(v.x) > 1.05 or absf(v.y) > 1.05:
					fits = false
	_check(all_have, "every shelf item has a drawing")
	_check(fits, "every item drawing fits its -1..1 box (so it fits inside its hit box)")
	_check(BakeoffArtCls.item_parts("nope").is_empty(), "an unknown item draws nothing and does not crash")
	var rest: Array = BakeoffArtCls.customer_parts(false)
	var happy: Array = BakeoffArtCls.customer_parts(true)
	_check(rest.size() > 8 and happy.size() > 8, "the customer has a resting and a happy drawing")
	_check(BakeoffArtCls.rrect(Vector2.ZERO, 2.0, 1.0, 0.3).size() == 36, "rounded rectangle has 4 corners of 9 points")


func _test_bakeoff_args() -> void:
	print("\n[bakeoff: runner arguments]")
	var o: Dictionary = BakeoffCls.parse_args(PackedStringArray(["--style=A", "--out=/tmp/x", "--frames=2-5", "--ss=2", "--provider=replay"]))
	_check(o["style"] == "a" and o["out"] == "/tmp/x" and o["first"] == 2 and o["last"] == 5 and o["ss"] == 2, "style, out, frames and ss are read; other flags ignored")
	var dflt: Dictionary = BakeoffCls.parse_args(PackedStringArray())
	_check(dflt["style"] == "c" and dflt["out"] == "" and dflt["first"] == 0 and dflt["last"] == 8 and dflt["ss"] == 1, "defaults: flat style, all frames, no output")
	var odd: Dictionary = BakeoffCls.parse_args(PackedStringArray(["--style=z", "--frames=7-99", "--ss=40"]))
	_check(odd["style"] == "c" and odd["first"] == 7 and odd["last"] == 8 and odd["ss"] == 4, "bad values fall back or clamp")


func _test_bakeoff_styles_put_slots_where_zones_says() -> void:
	print("\n[bakeoff: every style draws the slots where the rules say]")
	var d = BakeoffDataCls.new()
	for style in ["a", "b", "c"]:
		var node: Node = BakeoffCls.make_style(style, d)
		root.add_child(node)
		await process_frame
		var worst := 0.0
		for i in d.ITEMS.size():
			var at: Vector2 = node.call("slot_stage_pos", i)
			worst = maxf(worst, at.distance_to(d.slot_center(i)))
		_check(worst < 0.002, "style %s: all six items sit on their Zones slot centres (worst %.5f)" % [style, worst])
		node.call("set_pose", d.pose(6))
		if style == "a":
			var held: Vector2 = node.call("order_item_stage_pos")
			_check(held.distance_to(d.pose(6)["held_at"]) < 0.002, "style a: the carried 3D item is seen where the pose says")
			node.call("set_pose", d.pose(0))
			_check((node.call("order_item_stage_pos") as Vector2).distance_to(d.slot_center(d.order_slot())) < 0.002, "style a: the item goes home when the pose is at rest")
		node.queue_free()
		await process_frame
	var scene: PackedScene = load("res://scenes/bakeoff.tscn")
	_check(scene != null and scene.can_instantiate(), "the bake-off scene loads")


# --- M0-5 screenshot and fixture harness --------------------------------------
# One command renders a named game state to a PNG. Headless, these tests check
# the parser, the frozen clock and that every fixture builds the state it names;
# the pixels are looked at through tools/screenshot.sh.

const FIXTURE_NAMES := ["title", "shop_order", "shop_hint_strong", "shop_drag", "shop_mid_session", "shop_full_till",
	"shop_three_items", "shop_eight_items", "shop_attract", "closing",
	"shop_bubble_pulse", "shop_bubble_narrow", "shop_bubble_wide", "shop_carry_far",
	"shop_fruit_stand", "shop_bakery", "shop_toy_shop", "shop_pet_shop", "shop_fruit_stand_b",
	"title_chosen", "title_one", "title_any",
	"customers_all", "shop_customer_6", "shop_customer_9", "shop_move_stretch", "shop_move_hop",
	"shop_help_1", "shop_help_3", "shop_quiet_2",
	"shop_count_3", "shop_count_3_got_2", "shop_count_5", "shop_count_others", "shop_count_8_got_6",
	"shop_color_1", "shop_color_2", "shop_color_mixed", "shop_color_all", "shop_size_1", "shop_size_3", "shop_shape_1", "shop_shape_3",
	"restock_kind_start", "restock_kind_mid", "restock_color", "restock_size", "restock_three", "restock_help_3", "restock_held"]


func _test_dev_args() -> void:
	print("\n[dev args: the one parser of dev flags]")
	var a: Dictionary = DevArgsCls.parse(PackedStringArray(["--screenshot=/tmp/a.png", "--fixture=title", "--frames=9"]))
	_check(a.get("screenshot") == "/tmp/a.png" and a.get("fixture") == "title" and a.get("frames") == 9, "screenshot, fixture and frames are read")
	var d: Dictionary = DevArgsCls.parse(PackedStringArray(["--screenshot=/tmp/b.png"]))
	_check(d.get("fixture") == "shop_order" and d.get("frames") == 4, "defaults: fixture shop_order, 4 frames")
	var big: Dictionary = DevArgsCls.parse(PackedStringArray(["--screenshot=/tmp/b.png", "--frames=999"]))
	_check(big.get("frames") == 120, "--frames=999 clamps to 120")
	var small: Dictionary = DevArgsCls.parse(PackedStringArray(["--screenshot=/tmp/b.png", "--frames=0"]))
	_check(small.get("frames") == 1, "--frames=0 clamps to 1")
	_check(DevArgsCls.parse(PackedStringArray(["--provider=replay"])).is_empty(), "provider flags are not dev flags: {}")
	_check(DevArgsCls.parse(PackedStringArray()).is_empty(), "no args: {}")
	var b: Dictionary = DevArgsCls.parse(PackedStringArray(["--bot", "--bot-seed=7", "--bot-pace=2.5"]))
	_check(b.get("bot") == true and b.get("bot_seed") == 7 and is_equal_approx(b.get("bot_pace"), 2.5), "bot flags are read for M0-6")
	_check(DevArgsCls.parse(PackedStringArray(["--fixtures"])).get("fixtures") == true, "--fixtures asks for the list of names")


func _test_view_clock() -> void:
	print("\n[view clock: views animate from one clock that can be frozen]")
	ViewClockCls.freeze(2.5)
	_check(ViewClockCls.is_frozen() and ViewClockCls.now() == 2.5 and ViewClockCls.now() == 2.5, "frozen at 2.5: now() is 2.5 twice in a row")
	ViewClockCls.unfreeze()
	var t0: float = ViewClockCls.now()
	OS.delay_msec(30)
	var t1: float = ViewClockCls.now()
	_check(not ViewClockCls.is_frozen() and t1 > t0, "unfrozen: now() advances with the wall clock")
	for path in ["res://scripts/shop.gd", "res://scripts/title.gd", "res://scripts/closing.gd"]:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.contains("get_ticks_msec") and src.contains("ViewClock.now()"), "%s animates from ViewClock" % path)


func _test_fixture_table() -> void:
	print("\n[fixtures: the named states]")
	var names: PackedStringArray = FixturesCls.names()
	var all_there := names.size() == FIXTURE_NAMES.size()
	for n in FIXTURE_NAMES:
		all_there = all_there and names.has(n)
	_check(all_there, "the fifty fixtures are named (%s)" % ", ".join(names))
	_check(FixturesCls.get_fixture("nope").is_empty(), "an unknown fixture is {}")
	_check(FixturesCls.instantiate("nope") == null, "an unknown fixture instantiates to null")
	for n in names:
		var f: Dictionary = FixturesCls.get_fixture(n)
		# A dev picture that is not a play state names a node script instead (M2-5).
		var path: String = f.get("scene", f.get("node", "?"))
		_check(ResourceLoader.exists(path), "%s: scene %s exists" % [n, path])


func _add_fixture(name: String) -> Node:
	var node: Node = FixturesCls.instantiate(name)
	if node != null:
		get_root().add_child(node)
	return node


func _drop_fixture(node: Node) -> void:
	if node != null:
		get_root().remove_child(node)
		node.free()
	InputHubCls.shutdown()


func _test_fixtures_instantiate() -> void:
	print("\n[fixtures: every one builds]")
	ViewClockCls.freeze(0.0)
	for n in FIXTURE_NAMES:
		var node := _add_fixture(n)
		_check(node != null, "%s instantiates" % n)
		if node == null:
			continue
		await process_frame
		_check(node.is_node_ready() and node.get_child_count() > 0, "%s is ready with %d children" % [n, node.get_child_count()])
		_drop_fixture(node)
	ViewClockCls.unfreeze()
	await create_timer(0.25).timeout   # let the audio server let go of nothing-in-particular


func _test_fixture_states() -> void:
	print("\n[fixtures: each state is what its name says]")
	ViewClockCls.freeze(0.0)
	var mid := _add_fixture("shop_mid_session")
	await process_frame
	_check(mid.model().round_index == 5 and mid.model().till == 5, "shop_mid_session: five rounds done, five coins in the till")
	_check(mid._coins_root.get_child_count() == 5, "shop_mid_session: five coins drawn on the counter")
	_check(mid._customer_no == mid.model().customer_id(), "shop_mid_session: the customer at the counter is the one asking")
	var said: Array = mid.audio().spoken_log()
	var only_orders := true
	for line in said:
		only_orders = only_orders and str(line["slug"]).begins_with("order_")
	_check(only_orders and said.size() > 0 and said[-1]["slug"] == "order_" + mid.model().order_item(),
		"shop_mid_session: the skipped rounds said no thanks; the last line is the standing order")
	_drop_fixture(mid)

	var hint := _add_fixture("shop_hint_strong")
	await process_frame
	_check(hint.model().wrong_attempts() == 2 and hint.model().till == 0, "shop_hint_strong: two wrong tries, nothing lost")
	var os: int = hint.model().order_slot()
	_check(hint.shelf_sprite(os).modulate == Color(1.6, 1.45, 0.5), "shop_hint_strong: the right item glows strongly")
	var other_src: int = (os + 1) % hint.model().items_on_shelf
	_check(hint.shelf_sprite(other_src).modulate == Color(0.62, 0.62, 0.66), "shop_hint_strong: another source is dimmed")
	_drop_fixture(hint)

	var drag := _add_fixture("shop_drag")
	await process_frame
	var held: Sprite2D = drag.shelf_sprite(drag.model().order_slot())
	_check(drag._held_slot == drag.model().order_slot(), "shop_drag: the ordered item is the one held")
	_check(held.position.is_equal_approx(Vector2(0.45, 0.5) * Vector2(1920, 1080)), "shop_drag: the held item is at (0.45, 0.5) of the stage")
	_check(held.z_index > 0, "shop_drag: the held item is drawn above the shelf")
	await process_frame
	_check(held.position.is_equal_approx(Vector2(0.45, 0.5) * Vector2(1920, 1080)), "shop_drag: it stays there (no idle bob on a held item)")
	_drop_fixture(drag)

	var three := _add_fixture("shop_three_items")
	await process_frame
	_check(three.model().items_on_shelf == 3 and is_equal_approx(three._config.hit_box_size, 0.30), "shop_three_items: three items, hit box 0.30")
	_drop_fixture(three)

	var eight := _add_fixture("shop_eight_items")
	await process_frame
	_check(eight.model().items_on_shelf == 8, "shop_eight_items: eight items")
	_drop_fixture(eight)

	var attract := _add_fixture("shop_attract")
	await process_frame
	await process_frame
	_check(attract._attract.is_attracting() and attract._attract_overlay.visible, "shop_attract: the attract overlay is on")
	_drop_fixture(attract)

	var order := _add_fixture("shop_order")
	await process_frame
	_check(order.model().round_index == 0 and order._held_slot == -1 and order._customer_no == order.model().customer_id(), "shop_order: first customer asking, nothing held")
	_check(order.model().items_on_shelf == 6, "shop_order: six items on the shelf")
	_drop_fixture(order)

	SessionState.last_till = 0
	var closing := _add_fixture("closing")
	await process_frame
	_check(SessionState.last_till == 10, "closing: the till carried over is 10")
	_drop_fixture(closing)
	SessionState.last_till = 0
	ViewClockCls.unfreeze()
	await create_timer(0.25).timeout


func _shelf_signature(shop: Node) -> Array:
	var sig := []
	for i in shop.model().items_on_shelf:
		var spr: Sprite2D = shop.shelf_sprite(i)
		sig.append([spr.position, spr.texture.resource_path if spr.texture != null else "", spr.modulate])
	return sig


func _test_fixture_determinism() -> void:
	print("\n[fixtures: the same name gives the same picture]")
	ViewClockCls.freeze(0.0)
	var sigs := []
	for k in 2:
		var shop := _add_fixture("shop_order")
		await process_frame
		await process_frame
		sigs.append(_shelf_signature(shop))
		_drop_fixture(shop)
	_check(sigs[0].size() == 6 and sigs[0] == sigs[1], "shop_order twice: shelf positions, textures and tints are identical")
	ViewClockCls.unfreeze()
	await create_timer(0.25).timeout


func _test_boot_routes() -> void:
	print("\n[boot: the main scene routes to the title or to a dev mode]")
	_check(ProjectSettings.get_setting("application/run/main_scene", "") == "res://scenes/boot.tscn", "the main scene is boot.tscn")
	_check(BootCls.route({}) == "title", "no dev args: title")
	_check(BootCls.route({"screenshot": "/tmp/a.png", "fixture": "title", "frames": 4}) == "screenshot", "--screenshot: screenshot mode")
	_check(BootCls.route({"fixtures": true}) == "fixtures", "--fixtures: list the names")
	_check(BootCls.route({"bot": true}) == "bot", "--bot: the bot plays a session (M0-6)")
	var boot: Node = load("res://scenes/boot.tscn").instantiate()
	get_root().add_child(boot)
	await process_frame
	await process_frame
	await process_frame
	var scene := current_scene
	var script_path := ""
	if scene != null and scene.get_script() != null:
		script_path = (scene.get_script() as Script).resource_path
	_check(script_path == "res://scripts/title.gd", "boot with no dev args ends on the title (got '%s')" % script_path)
	if scene != null:
		scene.queue_free()
	if is_instance_valid(boot):
		boot.queue_free()
	await process_frame


# --- the packed-build check (found 2026-12-21) ----------------------------------
# In an exported build the source PNG and WAV files are not there, only their
# imported form, so "does the file exist" said no to every picture and sound and
# the whole game drew empty placeholders. AssetCheck counts what AssetLibrary can
# find; tools/pack_check.sh compares that count in the project and in a pack.
func _test_asset_check() -> void:
	print("\n[asset check: what the game can find, as one line]")
	_check(DevArgsCls.parse(PackedStringArray(["--asset-check"])).get("asset_check", false) == true, "--asset-check is read")
	_check(BootCls.route({"asset_check": true}) == "asset_check", "--asset-check: count the assets and quit")
	var content = Content.from_dir(Content.DIR)
	var r: Dictionary = AssetCheckCls.report(content)
	_check(r.get("data") == "files", "the tables come from the data files")
	_check(r.get("themes") == content.theme_ids().size(), "every theme is counted")
	var want_sprites: int = content.item_ids().size() + content.customer_ids().size() + 2 + 74 + 6 + 13   # M3-3: 74 colour variants, 6 shapes; M3-4: 13 props
	_check(r.get("sprites_wanted") == want_sprites, "sprites wanted: every thing, every customer, the shopkeeper and the coin (got %s)" % str(r.get("sprites_wanted")))
	_check(r.get("sprites_found") == want_sprites, "every one of them has a picture today (got %s)" % str(r.get("sprites_found")))
	_check(r.get("sfx_found") == r.get("sfx_wanted") and r.get("sfx_wanted") == 6, "all six sounds are found")
	_check(r.get("voice_wanted") == LinesCls.slugs().size(), "a clip is looked for for every line")
	var line: String = AssetCheckCls.line(r)
	_check(line.begins_with("ASSETS data=files themes=%d sprites=%d/%d " % [r["themes"], want_sprites, want_sprites]), "the line: %s" % line)
	_check(AssetCheckCls.line(r) == AssetCheckCls.line(AssetCheckCls.report(content)), "the same project gives the same line twice")
	# A picture known only in its imported form still counts as there.
	_check(AssetLibraryCls.is_there("res://assets/sprites/coin.png"), "a file on disk is there")
	_check(not AssetLibraryCls.is_there("res://assets/sprites/no_such_thing.png"), "a file nobody has is not")
	var src := FileAccess.get_file_as_string("res://scripts/assets.gd")
	_check(src.contains("ResourceLoader.exists(path)") and src.contains("func is_there"), "is_there also asks the resource loader, which is all an exported build has")


# --- M0-10: the start and replay targets must be visible -----------------------
# title.gd and closing.gd draw their big target in _draw(). A child node is
# drawn on top of its parent's own drawing, so a full-screen background child
# hid the target completely (seen in the first M0-5 screenshots).
func _test_targets_not_hidden_by_background() -> void:
	print("\n[title and closing: nothing full-screen is drawn over the big target]")
	ViewClockCls.freeze(0.0)
	for n in ["title", "closing"]:
		var scene := _add_fixture(n)
		await process_frame
		var target: Vector2 = scene.TARGET_CENTER
		var covering := 0
		var backgrounds := 0
		for child in scene.get_children():
			if child is Sprite2D and (child as Sprite2D).texture != null:
				var spr := child as Sprite2D
				backgrounds += 1
				var rect := Rect2(spr.position, spr.texture.get_size() * spr.scale)
				if rect.has_point(target) and not spr.show_behind_parent and spr.z_index >= 0:
					covering += 1
		_check(backgrounds > 0, "%s has a background picture" % n)
		_check(covering == 0, "%s: the background is drawn behind the target (%d in front)" % [n, covering])
		_drop_fixture(scene)
	SessionState.last_till = 0
	ViewClockCls.unfreeze()


# ===================== M0-4: order picture bubble, tap to repeat ==============

func _test_prompt_data() -> void:
	print("\n[prompt: what is asked, as plain data]")
	var p = PromptCls.single("order_apple", "item_apple", 3)
	_check(p.line_slug == "order_apple" and p.speaker == 3, "single(): line slug and speaker set")
	_check(p.pictures.size() == 1 and p.pictures[0]["sprite"] == "item_apple" and p.pictures[0]["count"] == 1,
		"single(): one picture of the item, count 1")
	_check(p.total_count() == 1 and not p.is_empty(), "single(): total_count is 1 and it is not empty")
	var e = PromptCls.new()
	_check(e.is_empty() and e.total_count() == 0 and e.speaker == 0, "a new Prompt is empty and nobody's")
	e.pictures = [{"sprite": "item_apple", "count": 2}, {"sprite": "item_fish", "count": 3}]
	_check(e.total_count() == 5, "total_count sums the counts")


func _test_model_current_prompt() -> void:
	print("\n[model: the current order as a Prompt]")
	var cfg = GameConfigCls.new()
	var model = ShopModelCls.new(cfg, SEED)
	model.start()
	var p = model.current_prompt(2)
	_check(p.line_slug == "order_" + model.order_item(), "line slug is order_<item> (%s)" % p.line_slug)
	_check(p.pictures.size() == 1 and p.pictures[0]["sprite"] == "item_" + model.order_item(), "the picture is the item's sprite")
	_check(p.speaker == 2, "the speaker is the customer passed in")
	_check(model.current_prompt().speaker == 0, "no customer given: nobody")
	for i in cfg.rounds_per_session:
		model.deliver(model.order_slot())
	_check(model.is_closing() and model.current_prompt(2).is_empty(), "after the last round the prompt is empty")


func _test_bubble_layout() -> void:
	print("\n[bubble layout: where 1 to 5 pictures sit]")
	for n in range(1, 6):
		var pts: PackedVector2Array = BubbleLayoutCls.picture_centers(n)
		var inside := true
		var apart := true
		var mirrored := true
		for i in pts.size():
			inside = inside and pts[i].x >= 0.0 and pts[i].x <= 1.0 and pts[i].y >= 0.0 and pts[i].y <= 1.0
			for j in range(i + 1, pts.size()):
				apart = apart and pts[i].distance_to(pts[j]) >= 0.3
			var has_mirror := false
			for q in pts:
				has_mirror = has_mirror or q.is_equal_approx(Vector2(1.0 - pts[i].x, pts[i].y))
			mirrored = mirrored and has_mirror
		_check(pts.size() == n and inside and apart and mirrored,
			"%d: %d points, inside the unit square, at least 0.3 apart, mirror-symmetric" % [n, pts.size()])
	_check(BubbleLayoutCls.picture_centers(1)[0].is_equal_approx(Vector2(0.5, 0.5)), "one picture sits in the middle")
	_check(BubbleLayoutCls.picture_centers(0).size() == 0 and BubbleLayoutCls.picture_centers(-2).size() == 0, "none for a count below one")
	_check(BubbleLayoutCls.picture_centers(9).size() == 9, "nine pictures: nine places (M3-2)")
	var scales := [1.0, 0.62, 0.55, 0.48, 0.42]
	var scales_ok := true
	for n in range(1, 6):
		scales_ok = scales_ok and is_equal_approx(BubbleLayoutCls.picture_scale(n), scales[n - 1])
	_check(scales_ok and is_equal_approx(BubbleLayoutCls.picture_scale(9), 0.30), "picture_scale is 1.0, 0.62, 0.55, 0.48, 0.42, then 0.30 (M3-2)")


func _test_select_customer_tap_drag() -> void:
	print("\n[select, drag: a tap on the customer asks to hear it again]")
	var cfg = GameConfigCls.new()
	var zones = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var c := _customer_point(zones)
	var item: Vector2 = zones.slot_center(1)
	var out := _run_gesture(zones, "drag", [[c.x, c.y, true], [c.x, c.y, false]])
	_check(out["customer_taps"] == 1 and out["grabbed"].is_empty() and out["released"].is_empty(),
		"press and release on the customer with nothing held: customer_tapped once, nothing grabbed")
	out = _run_gesture(zones, "drag", _drag_round_samples(item, c))
	_check(out["customer_taps"] == 0 and out["released"].size() == 1 and out["released"][0]["delivered"],
		"press an item, release on the customer: delivered, no customer_tapped")
	out = _run_gesture(zones, "drag", [[c.x, c.y, true], [item.x, item.y, true], [item.x, item.y, false]])
	_check(out["customer_taps"] == 0 and out["grabbed"].is_empty() and out["released"].is_empty(),
		"press on the customer, slide to the shelf, release: nothing")
	out = _run_gesture(zones, "drag", [[0.7, 0.7, true], [c.x, c.y, true], [c.x, c.y, false]])
	_check(out["customer_taps"] == 0, "press on empty space, release on the customer: nothing")
	out = _run_gesture(zones, "drag", [[c.x, c.y, true], [c.x, c.y, false], [c.x, c.y + 0.1, true], [c.x, c.y + 0.1, false]])
	_check(out["customer_taps"] == 2, "two taps: twice")


func _test_select_customer_tap_tap_tap() -> void:
	print("\n[select, tap_tap: a tap on the customer with empty hands asks again; with an item it delivers]")
	var cfg = GameConfigCls.new()
	var zones = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var c := _customer_point(zones)
	var item: Vector2 = zones.slot_center(1)
	var out := _run_gesture(zones, "tap_tap", [[c.x, c.y, true], [c.x, c.y, false]])
	_check(out["customer_taps"] == 1 and out["grabbed"].is_empty() and out["released"].is_empty(),
		"tap the customer with nothing held: customer_tapped")
	out = _run_gesture(zones, "tap_tap", [[item.x, item.y, true], [item.x, item.y, false], [c.x, c.y, true], [c.x, c.y, false]])
	_check(out["customer_taps"] == 0 and out["released"].size() == 1 and out["released"][0]["delivered"],
		"tap an item, then the customer: delivered, no customer_tapped")
	out = _run_gesture(zones, "tap_tap", [[c.x, c.y, true], [item.x, item.y, true], [item.x, item.y, false]])
	_check(out["customer_taps"] == 0, "press on the customer, slide off, release: no customer_tapped")


## A shop in the tree with a fake voice, an empty replay provider to feed taps
## through, and the order freshly asked (one line in the log, still "in the air").
func _bubble_shop() -> Dictionary:
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	var rp = ReplayProviderCls.new()
	shop.set_provider_override(rp)
	shop.set_model_seed(SEED)
	get_root().add_child(shop)
	await process_frame
	var fake := FakeSpeech.new()
	var audio: ShopAudio = shop.audio()
	audio.set_clip_lookup(_no_clips)
	audio.stop_speech()
	audio.clear_spoken_log()
	audio.set_speech_backend(fake)
	shop._present_turn()
	return {"shop": shop, "rp": rp, "fake": fake, "audio": audio}


func _tap_lines(at: Vector2) -> PackedStringArray:
	return PackedStringArray([
		JSON.stringify({"t": 0.0, "x": at.x, "y": at.y, "down": true, "present": true}),
		JSON.stringify({"t": 0.05, "x": at.x, "y": at.y, "down": false, "present": true}),
	])


func _labels_with(node: Node, needle: String) -> int:
	var n := 0
	if node is Label and (node as Label).text.contains(needle):
		n += 1
	for c in node.get_children():
		n += _labels_with(c, needle)
	return n


func _test_shop_bubble_and_tap_to_repeat() -> void:
	print("\n[shop: the order is a picture in a bubble; tapping the customer repeats it]")
	var ctx: Dictionary = await _bubble_shop()
	var shop = ctx["shop"]
	var rp = ctx["rp"]
	var fake: FakeSpeech = ctx["fake"]
	var audio: ShopAudio = ctx["audio"]
	var order: String = shop.model().order_item()
	var bubble = shop.bubble()
	_check(bubble != null and bubble.visible and bubble.shown_sprites() == ["item_" + order],
		"the bubble shows the picture of what was asked for (item_%s)" % order)
	_check(_labels_with(shop, "please") == 0, "no label says \"please\": the order is not written anywhere")
	_check(bubble.z_index == 5, "the bubble is drawn above the customer and below a held item")
	var strip_px: float = shop._config.drop_zone_size * 1920.0
	_check(is_equal_approx(bubble.position.x, strip_px * 0.5), "the bubble is centered over the customer strip")
	_check(strip_px >= shop._config.hit_box_size * 1920.0, "the tap target (the whole strip) is at least hit_box_size wide")

	var c := _customer_point(shop._zones)
	fake.finish()                       # the first asking is over
	_check(audio.spoken_log().size() == 1, "one line so far: the order")
	rp.load_lines(_tap_lines(c))
	await process_frame
	await process_frame
	var log: Array = audio.spoken_log()
	_check(log.size() == 2 and log[1]["slug"] == "order_" + order, "a tap on the customer: the order is spoken once more")
	_check(shop.model().wrong_attempts() == 0 and shop.model().till == 0 and shop._held_slot == -1, "the tap changes nothing in the game")
	rp.load_lines(_tap_lines(c))
	await process_frame
	rp.load_lines(_tap_lines(c))
	await process_frame
	await process_frame
	_check(audio.spoken_log().size() == 2, "two quick taps while she is still speaking add nothing")

	fake.finish()
	shop._busy = true
	rp.load_lines(_tap_lines(c))
	await process_frame
	await process_frame
	shop._on_customer_tapped()
	_check(audio.spoken_log().size() == 2, "a tap during the celebration does nothing")
	shop._busy = false

	shop._attract.notice_absent()
	shop._on_customer_tapped()
	_check(audio.spoken_log().size() == 2, "a tap during the attract pause does nothing")
	var pulses_before_wake: int = shop.bubble().pulse_count()
	rp.load_lines(_tap_lines(c))
	await process_frame
	await process_frame
	# Since M2-6 waking says the order once more (with the bubble's pulse), and
	# the touch is still not a customer tap and picks nothing up.
	var woke_log: Array = audio.spoken_log()
	_check(not shop._attract.is_attracting() and woke_log.size() == 3
		and woke_log[2]["slug"] == "order_" + shop.model().order_item()
		and shop.bubble().pulse_count() == pulses_before_wake + 1 and shop._held_slot == -1,
		"the touch that wakes the game says the order once more, is not a customer tap and grabs nothing")

	# A wrong item: kind answer, same order, and the eye is sent back to the picture.
	var wrong: int = (shop.model().order_slot() + 1) % shop.model().items_on_shelf
	var pulses_before: int = bubble.pulse_count()
	shop._on_item_released(wrong, 0)
	_check(bubble.pulse_count() == pulses_before + 1, "a wrong item pulses the bubble")
	_check(bubble.shown_sprites() == ["item_" + order], "the bubble still shows the same order")
	get_root().remove_child(shop)
	shop.free()
	await create_timer(0.25).timeout


func _test_shop_wake_touch_grabs_nothing() -> void:
	print("\n[shop: the touch that wakes the shop picks nothing up, however long it rests]")
	for mode in ["drag", "tap_tap"]:
		var ctx: Dictionary = await _bubble_shop()
		var shop = ctx["shop"]
		var rp = ctx["rp"]
		shop._select = Select.new(shop._zones, mode)
		shop._select.item_grabbed.connect(shop._on_item_grabbed)
		shop._select.item_moved.connect(shop._on_item_moved)
		shop._select.item_released.connect(shop._on_item_released)
		var grabs := [0]
		shop._select.item_grabbed.connect(func(_s: int) -> void: grabs[0] += 1)
		var at: Vector2 = shop._zones.slot_center(shop.model().order_slot())
		shop._attract.notice_absent()
		# A real finger: many samples with the finger down, then the lift.
		var lines := PackedStringArray()
		for i in 6:
			lines.append(JSON.stringify({"t": 0.02 * i, "x": at.x, "y": at.y, "down": true, "present": true}))
		lines.append(JSON.stringify({"t": 0.2, "x": at.x, "y": at.y, "down": false, "present": true}))
		rp.load_lines(lines)
		for i in 10:
			await process_frame
		_check(not shop._attract.is_attracting(), "%s: the touch wakes the shop" % mode)
		_check(grabs[0] == 0 and shop._held_slot == -1 and shop._select.held_slot() == -1,
			"%s: a finger that rests on a thing while waking the shop picks nothing up" % mode)
		_check(shop.model().wrong_attempts() == 0 and shop.model().till == 0, "%s: and nothing is handed over" % mode)
		# The next touch works as always.
		rp.load_lines(lines)
		for i in 10:
			await process_frame
		_check(grabs[0] == 1, "%s: her next touch picks the thing up as always" % mode)
		get_root().remove_child(shop)
		shop.free()
		await create_timer(0.1).timeout


func _test_shop_bubble_follows_the_next_order() -> void:
	print("\n[shop: after a right item the bubble goes, then shows the next order]")
	var ctx: Dictionary = await _bubble_shop()
	var shop = ctx["shop"]
	var bubble = ctx["shop"].bubble()
	var first: String = shop.model().order_item()
	var first_customer: int = shop.model().customer_id()
	shop._on_item_released(shop.model().order_slot(), 0)
	_check(shop._busy and bubble.shown_sprites() == ["item_" + first], "while the item flies over, the bubble stays")
	await create_timer(0.55).timeout    # the flight is 0.35 s; the next customer comes 0.5 s after it lands
	_check(bubble.shown_sprites().is_empty() and not bubble.visible, "when it lands the bubble is cleared")
	# The happy move, the slide out and the slide in (M2-5): wait until she is in.
	var waited := 0.0
	while shop._busy and waited < 3.0:
		await process_frame
		waited += get_root().get_process_delta_time()
	_check(not shop._busy and shop.model().round_index == 1, "the next customer has come")
	_check(bubble.visible and bubble.shown_sprites() == ["item_" + shop.model().order_item()],
		"the bubble shows the new order (item_%s)" % shop.model().order_item())
	var next_customer: int = shop.model().customer_id()
	_check(shop._customer_no == next_customer and shop._prompt.speaker == next_customer and next_customer != first_customer, "and it is the new customer's")
	get_root().remove_child(shop)
	shop.free()
	await create_timer(0.25).timeout


func _test_bubble_fixtures() -> void:
	print("\n[fixtures: the bubble at its peak, on a narrow strip, on a wide strip]")
	ViewClockCls.freeze(0.0)
	var plain := _add_fixture("shop_order")
	await process_frame
	var b = plain.bubble()
	_check(b.scale.is_equal_approx(Vector2.ONE), "shop_order: the bubble is at rest (frozen clock, no pop-in caught half way)")
	_check(is_equal_approx(b.body_size().x, 440.0) and is_equal_approx(b.body_size().y, 300.0), "shop_order: body is 440 by 300")
	_check(is_equal_approx(b.position.y - b.body_size().y * 0.5, 60.0), "shop_order: top edge at y = 60")
	_drop_fixture(plain)

	var pulse := _add_fixture("shop_bubble_pulse")
	await process_frame
	b = pulse.bubble()
	_check(b.scale.is_equal_approx(Vector2(1.12, 1.12)), "shop_bubble_pulse: drawn at the 1.12 peak")
	var half: Vector2 = b.body_size() * 0.5 * 1.12
	var strip: float = pulse._config.drop_zone_size * 1920.0
	_check(b.position.x - half.x >= 0.0 and b.position.x + half.x <= strip and b.position.y - half.y >= 0.0,
		"shop_bubble_pulse: the body stays inside the strip and on screen")
	_drop_fixture(pulse)

	var narrow := _add_fixture("shop_bubble_narrow")
	await process_frame
	b = narrow.bubble()
	_check(is_equal_approx(b.body_size().x, 0.20 * 1920.0 - 40.0), "shop_bubble_narrow: the body shrinks to the strip less 40 px (%d)" % int(b.body_size().x))
	_check(b.shown_sprites().size() == 1, "shop_bubble_narrow: still one picture")
	_check(b.picture_height() <= b.body_size().y - 80.0 + 0.01 and b.picture_height() <= b.body_size().x - 80.0 + 0.01,
		"shop_bubble_narrow: the picture fits inside the body")
	_drop_fixture(narrow)

	var wide := _add_fixture("shop_bubble_wide")
	await process_frame
	b = wide.bubble()
	_check(is_equal_approx(b.position.x, 0.45 * 1920.0 * 0.5) and is_equal_approx(b.body_size().x, 440.0),
		"shop_bubble_wide: full size, centered over the customer")
	_check(is_equal_approx(wide._customer.position.x, b.position.x), "shop_bubble_wide: the customer stands under it")
	_drop_fixture(wide)
	ViewClockCls.unfreeze()
	await create_timer(0.25).timeout


# ============================ M0-8: one input hub ============================

## A provider that hands over one sample per frame, like a real finger does.
## drain() loops poll() until null, so each drain gets exactly one sample.
class StepProvider extends InputProvider:
	var samples: Array = []
	var _i := 0
	var _gave := false

	func start() -> void:
		_i = 0
		_gave = false

	func poll() -> InputProvider.Pointer:
		if _gave or _i >= samples.size():
			_gave = false
			return null
		_gave = true
		_i += 1
		return samples[_i - 1]


func _pt(x: float, y: float, down: bool, t: float = 0.0) -> InputProvider.Pointer:
	return InputProviderCls.Pointer.new(t, x, y, down, true)


func _replay_of(points: Array) -> ReplayProvider:
	var lines := PackedStringArray()
	for p in points:
		lines.append(JSON.stringify(InputProviderCls.pointer_to_dict(p)))
	var rp := ReplayProviderCls.new()
	rp.load_lines(lines)
	return rp


func _test_hub_drain_and_last() -> void:
	print("\n[hub: drain returns every sample in order, then nothing]")
	var rp := ReplayProviderCls.new()
	rp.load_file(FIXTURE_3PT)
	var hub = InputHubCls.install(self, rp)
	var got: Array = hub.drain()
	_check(got.size() == 3, "the first drain holds all three replayed samples (got %d)" % got.size())
	if got.size() == 3:
		_check(is_equal_approx(got[0].x, 0.1) and is_equal_approx(got[1].x, 0.5) and is_equal_approx(got[2].x, 0.9), "oldest first")
	_check(hub.drain().is_empty(), "a second drain is empty")
	_check(is_equal_approx(hub.last().x, 0.9) and is_equal_approx(hub.last().y, 0.8) and hub.last().down, "last() is the final sample")
	InputHubCls.shutdown()
	var fresh = InputHubCls.install(self, ReplayProviderCls.new())
	var d = fresh.last()
	_check(d != null and d.x == 0.0 and d.y == 0.0 and not d.down and d.present, "before any sample last() is (0,0), up, present")
	InputHubCls.shutdown()


func _test_hub_pressed_edge() -> void:
	print("\n[hub: pressed_this_frame is an up-to-down edge in the last drain]")
	var sp := StepProvider.new()
	sp.samples = [_pt(0.5, 0.5, false), _pt(0.5, 0.5, true), _pt(0.5, 0.5, true), _pt(0.6, 0.5, true)]
	var hub = InputHubCls.install(self, sp)
	hub.drain()
	_check(not hub.pressed_this_frame(), "an up sample is not a press")
	hub.drain()
	_check(hub.pressed_this_frame(), "up then down is a press")
	hub.drain()
	_check(not hub.pressed_this_frame(), "a down continuing a hold is not a press")
	hub.drain()
	_check(not hub.pressed_this_frame(), "moving while held is not a press")
	hub.drain()
	_check(not hub.pressed_this_frame(), "an empty drain is not a press")
	var rp := _replay_of([_pt(0.2, 0.2, false), _pt(0.2, 0.2, true)])
	hub = InputHubCls.install(self, rp)
	hub.drain()
	_check(hub.pressed_this_frame(), "an edge inside one drain of several samples counts")
	InputHubCls.shutdown()


func _test_hub_ensure_and_shutdown() -> void:
	print("\n[hub: one node under the root, made again after shutdown]")
	InputHubCls.shutdown()
	var a = InputHubCls.ensure(self)
	var b = InputHubCls.ensure(self)
	_check(a == b, "ensure twice in one frame gives the same hub")
	await process_frame   # the hub joins the root at the end of the frame
	_check(InputHubCls.ensure(self) == a, "ensure on a later frame still gives the same hub")
	_check(a.get_parent() == get_root() and a.name == "InputHub", "the hub is a child of the root named InputHub")
	_check(a.provider() is TouchProvider, "with no flags the hub listens to touch")
	var c = InputHubCls.install(self, ReplayProviderCls.new())
	_check(c == a and c.provider() is ReplayProvider, "install replaces the provider on the same hub")
	InputHubCls.shutdown()
	_check(not is_instance_valid(a), "shutdown frees the hub")
	var d = InputHubCls.ensure(self)
	await process_frame
	_check(is_instance_valid(d) and d.get_parent() == get_root(), "after shutdown ensure makes a new hub under the root")
	InputHubCls.shutdown()
	InputHubCls.ensure(self)
	InputHubCls.shutdown()   # shut down before it joined the tree: its deferred join is dropped
	await process_frame
	_check(get_root().get_node_or_null("InputHub") == null, "a hub shut down before it joined leaves nothing behind")


func _hub_scene(path: String, provider: InputProvider) -> Node:
	var node = load(path).instantiate()
	node._no_scene_change = true
	if provider != null:
		node.set_provider_override(provider)
	get_root().add_child(node)
	return node


func _drop_scene(node: Node) -> void:
	if node != null and is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.free()
	InputHubCls.shutdown()
	SessionState.theme_id = ""   # a title that started the shop picked one


## The centre of the first shop button on the start screen (M2-4b), 0..1.
func _first_button() -> Vector2:
	var n: int = load(THEME_PICK_PATH).shown_themes(_content_cls().shared().theme_ids(true), "choose", _content_cls().shared().theme_ids()).size()
	return (load(THEME_PICK_PATH).button_rects(n)[0] as Rect2).get_center()


## Since M2-4b a chosen shop opens once its name has been said and 0.6 s have
## passed; this waits that out (the cloud has no voice, so the line ends at once).
func _await_shop_opens(scene: Node, limit: float = 2.0) -> void:
	var waited := 0.0
	while scene.requested_scene == "" and waited < limit:
		await create_timer(0.1).timeout
		waited += 0.1


func _test_title_starts_through_hub() -> void:
	print("\n[title: a fresh press on a shop starts it, read through the hub]")
	var b := _first_button()
	var title := _hub_scene("res://scenes/title.tscn", _replay_of([_pt(b.x, b.y, false), _pt(b.x, b.y, true)]))
	await process_frame
	await process_frame
	await _await_shop_opens(title)
	_check(title.requested_scene == "res://scenes/shop.tscn", "the title asked for the shop (got '%s')" % title.requested_scene)
	_drop_scene(title)


func _test_title_exit_corner_does_not_start() -> void:
	print("\n[title: a press held in the grown-up corner does not start]")
	var title := _hub_scene("res://scenes/title.tscn", _replay_of([_pt(0.95, 0.04, false), _pt(0.95, 0.04, true), _pt(0.95, 0.04, true)]))
	for i in 4:
		await process_frame
	_check(title.requested_scene == "", "a press in the exit corner leaves the title where it is")
	_drop_scene(title)


func _test_closing_replays_through_hub() -> void:
	print("\n[closing: a fresh press goes back to the title]")
	var closing := _hub_scene("res://scenes/closing.tscn", _replay_of([_pt(0.5, 0.6, false), _pt(0.5, 0.6, true)]))
	await process_frame
	await process_frame
	_check(closing.requested_scene == "res://scenes/title.tscn", "after two frames closing asked for the title (got '%s')" % closing.requested_scene)
	_drop_scene(closing)


func _test_title_ignores_carried_press() -> void:
	print("\n[title: a finger still down from the last scene does not start the game]")
	var sp := StepProvider.new()
	SessionState.theme_id = ""
	var b := _first_button()
	sp.samples = [_pt(b.x, b.y, true), _pt(b.x, b.y, true), _pt(b.x, b.y, true), _pt(b.x, b.y, false), _pt(b.x, b.y, true)]
	InputHubCls.install(self, sp)   # the live hub, as if it came from the closing screen
	var title := _hub_scene("res://scenes/title.tscn", null)
	var started_after := -1   # how many samples had been handed over when the shop was chosen
	for i in 10:
		await process_frame
		if SessionState.theme_id != "" and started_after < 0:
			started_after = sp._i
	await _await_shop_opens(title)
	_check(started_after != 1 and started_after != 2 and started_after != 3, "the carried press, its hold and the lift do not start the game")
	_check(started_after == sp.samples.size() and title.requested_scene == "res://scenes/shop.tscn",
		"a new press after the lift starts the game (started after sample %d of %d)" % [started_after, sp.samples.size()])
	_drop_scene(title)


func _test_shop_ignores_carried_press() -> void:
	print("\n[shop: the start tap still down from the title grabs nothing]")
	var sp := StepProvider.new()
	sp.samples = [_pt(0.5, 0.64, false), _pt(0.5, 0.64, true)]
	var hub = InputHubCls.install(self, sp)
	hub.drain()
	hub.drain()   # the hub now holds a finger that is down
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	shop.set_model_seed(SEED)
	get_root().add_child(shop)
	await process_frame
	# The finger slides over an item while still down: nothing is picked up.
	var item_pos: Vector2 = shop._zones.slot_center(shop.model().order_slot())
	sp.samples = [_pt(item_pos.x, item_pos.y, true), _pt(item_pos.x, item_pos.y, true)]
	sp.start()
	await process_frame
	await process_frame
	_check(shop._select.held_slot() == -1, "a press that began on the title does not pick anything up")
	sp.samples = [_pt(item_pos.x, item_pos.y, false), _pt(item_pos.x, item_pos.y, true)]
	sp.start()
	await process_frame
	await process_frame
	_check(shop._select.held_slot() == shop.model().order_slot(), "after a lift a new press picks the item up")
	_drop_scene(shop)
	await create_timer(0.25).timeout


func _test_no_input_events_above_input() -> void:
	print("\n[source: no InputEvent handling above game/input/]")
	var files: Array = []
	_collect_gd("res://scripts", files)
	_collect_gd("res://scenes", files)
	var bad: Array = []
	for path in files:
		if path == "res://scenes/main.gd":
			continue   # the Phase 1 demo
		var text := FileAccess.get_file_as_string(path)
		if text.contains("InputEvent") or text.contains("_unhandled_input") or text.contains("func _input"):
			bad.append(path)
	_check(files.size() > 10, "read %d scripts under scripts/ and scenes/" % files.size())
	_check(bad.is_empty(), "no script outside game/input/ handles InputEvent (found: %s)" % ", ".join(bad))


func _collect_gd(dir_path: String, out: Array) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub in d.get_directories():
		_collect_gd(dir_path.path_join(sub), out)


func _test_recording_spans_scenes() -> void:
	print("\n[hub: one recording covers the title and the shop]")
	var path := "user://test_hub_span.jsonl"
	var sp := StepProvider.new()
	var b := _first_button()
	sp.samples = [_pt(b.x, b.y, false, 0.0), _pt(b.x, b.y, true, 0.1),
		_pt(b.x, b.y, true, 0.2), _pt(b.x, b.y, false, 0.3), _pt(0.4, 0.5, false, 0.4)]
	InputHubCls.install(self, RecorderCls.new(sp, path))
	var title = load("res://scenes/title.tscn").instantiate()   # real scene change this time
	get_root().add_child(title)
	current_scene = title
	var asked := [""]   # filled as the title leaves the tree (a lambda cannot assign a local)
	title.tree_exiting.connect(func() -> void: asked[0] = title.requested_scene)
	for i in 4:
		await process_frame
	await create_timer(0.9).timeout   # the shop's name is said, then it opens
	_check(asked[0] == "res://scenes/shop.tscn", "the title started the shop (got '%s')" % asked[0])
	for i in 4:
		await process_frame
	var scene := current_scene
	var on_shop: bool = scene != null and scene.get_script() != null and (scene.get_script() as Script).resource_path == "res://scripts/shop.gd"
	_check(on_shop, "the real scene is now the shop")
	InputHubCls.shutdown()
	var rp := ReplayProviderCls.new()
	var n := rp.load_file(path)
	_check(n == sp.samples.size(), "the recording holds every replayed sample from both scenes (%d of %d)" % [n, sp.samples.size()])
	unload_current_scene()
	await create_timer(0.25).timeout


# ============================ M0-9: screen fit ================================

func _rect_eq(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) < 0.01 and a.size.distance_to(b.size) < 0.01


func _test_fit_stage_in_window() -> void:
	print("\n[screen fit: the stage in window pixels is fitted and centered]")
	var cases := [
		[Vector2(1920, 1080), Rect2(0, 0, 1920, 1080)],
		[Vector2(1280, 800), Rect2(0, 40, 1280, 720)],
		[Vector2(1024, 768), Rect2(0, 96, 1024, 576)],
		[Vector2(2400, 1080), Rect2(240, 0, 1920, 1080)],
	]
	for c in cases:
		var got := ScreenFitCls.stage_in_window(c[0])
		_check(_rect_eq(got, c[1]), "window %s -> %s (got %s)" % [c[0], c[1], got])


func _test_fit_stage_in_canvas() -> void:
	print("\n[screen fit: the stage in canvas units is centered, never negative]")
	var cases := [
		[Vector2(1920, 1200), Vector2(0, 60)],
		[Vector2(2400, 1080), Vector2(240, 0)],
		[Vector2(1920, 1080), Vector2(0, 0)],
		[Vector2(1000, 500), Vector2(0, 0)],
	]
	for c in cases:
		var got := ScreenFitCls.stage_in_canvas(c[0])
		_check(got.position.distance_to(c[1]) < 0.01 and got.size == ScreenFitCls.DESIGN,
			"visible %s -> stage at %s (got %s)" % [c[0], c[1], got])
	var v := ScreenFitCls.visible_for_window(Vector2(1280, 800))
	_check(v.distance_to(Vector2(1920, 1200)) < 0.01, "a 1280x800 window shows 1920x1200 canvas units (got %s)" % v)
	v = ScreenFitCls.visible_for_window(Vector2(1024, 768))
	_check(v.distance_to(Vector2(1920, 1440)) < 0.01, "a 1024x768 window shows 1920x1440 canvas units (got %s)" % v)


func _test_fit_cover_scale() -> void:
	print("\n[screen fit: the background scale covers the screen]")
	var s := ScreenFitCls.cover_scale(Vector2(1920, 1080), Vector2(1920, 1200))
	_check(absf(s - 1.1111) < 0.001, "1920x1080 picture on 1920x1200 -> 1.1111 (got %f)" % s)
	s = ScreenFitCls.cover_scale(Vector2(1920, 1080), Vector2(2400, 1080))
	_check(absf(s - 1.25) < 0.001, "1920x1080 picture on 2400x1080 -> 1.25 (got %f)" % s)
	_check(ScreenFitCls.cover_scale(Vector2.ZERO, Vector2(1920, 1200)) == 1.0, "a zero-size picture -> 1.0")


func _test_fit_touch_stage() -> void:
	print("\n[screen fit: a touch is measured across the stage]")
	var tp := TouchProviderCls.new()
	tp.set_stage(Rect2(0, 40, 1280, 720))
	tp.start()
	var cases := [
		[Vector2(640, 400), Vector2(0.5, 0.5), "the stage middle -> (0.5, 0.5)"],
		[Vector2(640, 40), Vector2(0.5, 0.0), "the stage top edge -> y 0"],
		[Vector2(640, 20), Vector2(0.5, 0.0), "above the stage clamps to y 0"],
		[Vector2(640, 790), Vector2(0.5, 1.0), "below the stage clamps to y 1"],
	]
	for c in cases:
		tp.feed_event(_touch(0, c[0], true))
		var p: Variant = tp.poll()
		_check(p != null and Vector2(p.x, p.y).distance_to(c[1]) < 0.001, "%s (got %s)" % [c[2], Vector2(p.x, p.y) if p != null else null])
		tp.feed_event(_touch(0, c[0], false))
		tp.poll()
	tp.set_stage(Rect2(0, 0, 0, 100))
	tp.feed_event(_touch(0, Vector2(640, 400), true))
	var q: Variant = tp.poll()
	_check(q != null and Vector2(q.x, q.y).distance_to(Vector2(0.5, 0.5)) < 0.001, "a zero-size stage is ignored")
	tp.feed_event(_touch(0, Vector2(640, 400), false))
	tp.poll()
	# The grown-up corner: a hold on the physical corner of a 16:10 screen
	# clamps into the stage's top-right wedge.
	var corner := CornerHoldCls.new(1.0)
	tp.feed_event(_touch(0, Vector2(1279, 1), true))
	var cp: Variant = tp.poll()
	_check(cp != null and cp.x >= corner.corner_x_min and cp.y <= corner.corner_y_max,
		"a hold on the screen's top-right corner lands in the grown-up corner")


func _test_fit_touch_old_behavior() -> void:
	print("\n[screen fit: set_viewport_size still works]")
	var tp := TouchProviderCls.new()
	tp.set_viewport_size(Vector2(1920, 1080))
	tp.start()
	tp.feed_event(_touch(0, Vector2(960, 540), true))
	var p: Variant = tp.poll()
	_check(p != null and Vector2(p.x, p.y).distance_to(Vector2(0.5, 0.5)) < 0.001, "a touch at (960, 540) -> (0.5, 0.5)")


## The point of the item: where a slot is drawn is where a finger picks it up,
## whatever the screen shape. Checked in window pixels and in canvas units,
## because Godot hands InputEvent positions to the hub in canvas units.
func _test_fit_drawn_slot_is_touched_slot() -> void:
	print("\n[screen fit: a finger on a drawn item picks that item, on every screen shape]")
	var zones = ZonesCls.new(6, 0.22, 0.33)
	for w in [Vector2(1920, 1080), Vector2(1280, 800), Vector2(1024, 768), Vector2(2400, 1080)]:
		var win_stage := ScreenFitCls.stage_in_window(w)
		var visible := ScreenFitCls.visible_for_window(w)
		var can_stage := ScreenFitCls.stage_in_canvas(visible)
		var ok_win := 0
		var ok_can := 0
		for i in 6:
			var c: Vector2 = zones.slot_center(i)
			var tp := TouchProviderCls.new()
			tp.set_stage(win_stage)
			tp.start()
			tp.feed_event(_touch(0, win_stage.position + c * win_stage.size, true))
			var p: Variant = tp.poll()
			if p != null and zones.item_at(Vector2(p.x, p.y)) == i:
				ok_win += 1
			var tc := TouchProviderCls.new()
			tc.set_stage(can_stage)
			tc.start()
			tc.feed_event(_touch(0, can_stage.position + c * ScreenFitCls.DESIGN, true))
			var q: Variant = tc.poll()
			if q != null and zones.item_at(Vector2(q.x, q.y)) == i:
				ok_can += 1
		_check(ok_win == 6, "%s window pixels: 6 of 6 slots picked where drawn (got %d)" % [w, ok_win])
		_check(ok_can == 6, "%s canvas units: 6 of 6 slots picked where drawn (got %d)" % [w, ok_can])


func _test_fit_scenes_call_it() -> void:
	print("\n[screen fit: the scenes and the hub use it]")
	for path in ["res://scripts/shop.gd", "res://scripts/title.gd", "res://scripts/closing.gd"]:
		var text := FileAccess.get_file_as_string(path)
		_check(text.contains("ScreenFit.stage_in_canvas"), "%s places itself with ScreenFit.stage_in_canvas" % path)
		_check(text.contains("size_changed"), "%s follows size changes" % path)
	var hub := FileAccess.get_file_as_string("res://input/input_hub.gd")
	_check(hub.contains("ScreenFit.stage_in_canvas") and hub.contains("set_stage"), "the hub gives the touch provider the stage")


## Headless the window cannot be made 16:10, so each scene's fit_to() is called
## with a 16:10 and a 4:3 visible size and the result is measured.
func _test_fit_scenes_cover_the_screen() -> void:
	print("\n[screen fit: each scene centers its stage and covers the screen]")
	ViewClockCls.freeze(0.0)
	for n in ["title", "shop_order", "shop_attract", "closing"]:
		var scene := _add_fixture(n)
		await process_frame
		for visible in [Vector2(1920, 1200), Vector2(1920, 1440), Vector2(2400, 1080)]:
			scene.fit_to(visible)
			var stage := ScreenFitCls.stage_in_canvas(visible)
			_check(scene.position.distance_to(stage.position) < 0.01, "%s at %s: the stage sits at %s" % [n, visible, stage.position])
			var screen := Rect2(Vector2.ZERO, visible)
			var fill: ColorRect = scene.get_node_or_null("BackdropFill")
			var fill_ok := fill != null and _rect_eq(Rect2(scene.position + fill.position, fill.size), screen)
			_check(fill_ok, "%s at %s: the flat fill covers the screen" % [n, visible])
			var bg: Sprite2D = scene.get_node_or_null("Backdrop")
			var bg_ok := bg != null and bg.texture != null
			var aligned := false
			if bg_ok:
				var r := Rect2(scene.position + bg.position, bg.texture.get_size() * bg.scale)
				aligned = _rect_eq(r, Rect2(stage.position, ScreenFitCls.DESIGN))
				for e in bg.get_children():
					var spr := e as Sprite2D
					if spr != null and spr.visible:
						var sz := spr.region_rect.size * spr.scale * bg.scale
						r = r.merge(Rect2(scene.position + bg.position + spr.position * bg.scale, sz))
				bg_ok = r.encloses(screen.grow(-0.5))
			_check(aligned, "%s at %s: the background picture lines up with the stage" % [n, visible])
			_check(bg_ok, "%s at %s: the background picture and its edges reach every edge" % [n, visible])
			if n == "shop_attract":
				var dim: ColorRect = scene._attract_dim
				_check(_rect_eq(Rect2(scene.position + dim.position, dim.size), screen), "shop_attract at %s: the dim covers the screen" % visible)
		_drop_fixture(scene)
	SessionState.last_till = 0
	ViewClockCls.unfreeze()


# ============================== M0-6: bot player ==============================

func _bot_scripts_exist() -> bool:
	var ok := true
	for path in [BOT_PROVIDER_PATH, BOT_BRAIN_PATH, BOT_RUN_PATH]:
		var there := ResourceLoader.exists(path)
		_check(there, "%s exists" % path)
		ok = ok and there
	return ok


func _bot_provider() -> InputProvider:
	return load(BOT_PROVIDER_PATH).new()


func _bot_brain(seed_val: int, rate: float) -> RefCounted:
	return load(BOT_BRAIN_PATH).new(seed_val, rate)


## Poll until the queue is empty, skipping the empty frame slots.
func _bot_drain_all(bp) -> Array:
	var out: Array = []
	var guard := 0
	while not bp.is_idle() and guard < 1000:
		guard += 1
		var p = bp.poll()
		if p != null:
			out.append(p)
	return out


func _test_bot_provider_samples() -> void:
	print("\n[bot provider: taps and drags as pointer samples]")
	var bp = _bot_provider()
	bp.start()
	_check(bp is InputProvider, "BotProvider is an InputProvider")
	_check(bp.is_idle(), "a new bot provider is idle")
	bp.tap(Vector2(0.3, 0.4))
	_check(not bp.is_idle(), "a queued tap is not idle")
	var t: Array = _bot_drain_all(bp)
	_check(t.size() == 2 and t[0].down and not t[1].down, "a tap is two samples: down, up")
	_check(t.size() == 2 and is_equal_approx(t[0].x, 0.3) and is_equal_approx(t[1].y, 0.4), "both at the tapped point")
	bp.drag(Vector2(0.6, 0.3), Vector2(0.15, 0.55), 6)
	var d: Array = _bot_drain_all(bp)
	_check(d.size() == 8, "drag with 6 steps is 8 samples (got %d)" % d.size())
	if d.size() == 8:
		_check(d[0].down and is_equal_approx(d[0].x, 0.6) and is_equal_approx(d[0].y, 0.3), "first sample: down at from")
		_check(not d[7].down and is_equal_approx(d[7].x, 0.15) and is_equal_approx(d[7].y, 0.55), "last sample: up at to")
		var inside := true
		var rising := true
		for i in d.size():
			var p = d[i]
			inside = inside and p.x >= 0.0 and p.x <= 1.0 and p.y >= 0.0 and p.y <= 1.0
			if i > 0:
				rising = rising and p.t > d[i - 1].t
		_check(inside, "every drag sample is inside 0..1")
		_check(rising, "t counts up sample by sample")
	_check(bp.is_idle(), "idle after draining")
	# One sample per frame slot: a hub drain sees one sample, then nothing.
	bp.tap(Vector2(0.5, 0.5))
	var first = bp.poll()
	if first == null:
		first = bp.poll()   # the slot after the last drained sample is empty
	_check(first != null and bp.poll() == null, "at most one sample per frame slot")


func _shop_obs(prompt: Array, held: int = -1, mode: String = "drag") -> Dictionary:
	var sources: Array = []
	var sprites := ["item_apple", "item_bread", "item_teddy", "item_hat"]
	for i in sprites.size():
		sources.append({"slot": i, "sprite": sprites[i], "at": Vector2(0.45 + 0.15 * i, 0.3)})
	return {"screen": "shop", "busy": false, "attracting": false, "mode": mode, "held": held,
		"prompt": prompt, "sources": sources, "dest_at": Vector2(0.165, 0.55),
		"till": 0, "rounds_total": 10, "wrong_total": 0}


func _test_bot_brain_screens() -> void:
	print("\n[bot brain: title, closing, busy]")
	var b = _bot_brain(1, 0.2)
	var a: Dictionary = b.next_action({"screen": "title", "start_at": Vector2(0.5, 0.64)})
	_check(a.get("kind") == "tap" and a.get("at") == Vector2(0.5, 0.64), "title: tap the start target")
	_check(b.next_action({"screen": "closing", "again_at": Vector2(0.5, 0.8)}).get("kind") == "done", "closing: done")
	var busy := _shop_obs(["item_teddy"])
	busy["busy"] = true
	_check(b.next_action(busy).get("kind") == "wait", "busy shop: wait")
	var att := _shop_obs(["item_teddy"])
	att["attracting"] = true
	var aa: Dictionary = b.next_action(att)
	_check(aa.get("kind") == "tap" and aa.get("at") == att["dest_at"], "attracting: tap the customer to wake the shop")
	_check(b.next_action(_shop_obs(["item_cake"])).get("kind") == "wait", "nothing on the shelf matches: wait")


func _test_bot_brain_shop_right_pick() -> void:
	print("\n[bot brain: no mistakes, picks the pictured thing]")
	var b = _bot_brain(1, 0.0)
	var obs := _shop_obs(["item_teddy"])
	var a: Dictionary = b.next_action(obs)
	_check(a.get("kind") == "drag" and a.get("from") == obs["sources"][2]["at"] and a.get("to") == obs["dest_at"], "drag: from the teddy to the customer")
	var t1: Dictionary = b.next_action(_shop_obs(["item_hat"], -1, "tap_tap"))
	_check(t1.get("kind") == "tap" and t1.get("at") == _shop_obs([])["sources"][3]["at"], "tap_tap, empty hands: tap the hat")
	var t2: Dictionary = b.next_action(_shop_obs(["item_hat"], 3, "tap_tap"))
	_check(t2.get("kind") == "tap" and t2.get("at") == Vector2(0.165, 0.55), "tap_tap, holding: tap the customer")


func _picked_sprite(obs: Dictionary, a: Dictionary) -> String:
	var at: Vector2 = a.get("from", a.get("at", Vector2(-1, -1)))
	for s in obs["sources"]:
		if (s["at"] as Vector2) == at:
			return s["sprite"]
	return ""


func _test_bot_brain_mistakes() -> void:
	print("\n[bot brain: a share of kind mistakes, never two in a row on one order]")
	var b = _bot_brain(42, 0.5)
	var sprites := ["item_apple", "item_bread", "item_teddy", "item_hat"]
	var wrong := 0
	for i in 200:
		var obs := _shop_obs([sprites[i % 4]])
		var a: Dictionary = b.next_action(obs)
		if _picked_sprite(obs, a) != sprites[i % 4]:
			wrong += 1
	_check(wrong >= 60 and wrong <= 140, "rate 0.5 over 200 fresh orders: %d wrong picks (60..140)" % wrong)
	var b2 = _bot_brain(7, 0.5)
	var never_twice := true
	var saw_wrong := false
	for i in 200:
		var obs := _shop_obs([sprites[i % 4]])
		var a: Dictionary = b2.next_action(obs)
		if _picked_sprite(obs, a) != sprites[i % 4]:
			saw_wrong = true
			var again: Dictionary = b2.next_action(obs)
			never_twice = never_twice and _picked_sprite(obs, again) == sprites[i % 4]
	_check(saw_wrong and never_twice, "after a wrong pick the same order gets the right one")


func _test_bot_brain_deterministic() -> void:
	print("\n[bot brain: same seed, same actions]")
	var a = _bot_brain(5, 0.3)
	var b = _bot_brain(5, 0.3)
	var same := true
	var sprites := ["item_apple", "item_bread", "item_teddy", "item_hat"]
	for i in 50:
		var obs := _shop_obs([sprites[(i * 3) % 4]])
		same = same and str(a.next_action(obs)) == str(b.next_action(obs))
	_check(same, "50 observations, identical actions")


## The brain against the rules with no scene: ShopModel + Zones + Select fed by a
## BotProvider. Observations are built here from what is on the shelf.
func _bot_play_rules(seed_val: int, mode: String) -> Dictionary:
	var cfg := GameConfigCls.new()
	cfg.interaction_mode = mode
	var session = load(SESSION_PATH).new(load(SESSION_PATH).default_plan(cfg), _content_cls().builtin(), cfg, seed_val)
	session.start()
	var model: ShopModel = session.current().model()
	var zones := ZonesCls.new(model.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var sel := SelectCls.new(zones, mode)
	sel.item_released.connect(func(slot: int, dest: int) -> void:
		if dest >= 0:
			session.place(slot, dest))
	var bp = _bot_provider()
	bp.start()
	var brain = _bot_brain(seed_val, 0.2)
	var dz := zones.customer_zone()
	var actions := 0
	while not session.is_closing() and actions < 200:
		var sources: Array = []
		for i in model.items_on_shelf:
			sources.append({"slot": i, "sprite": "item_" + model.shelf_item(i), "at": zones.slot_center(i)})
		var prompt: Array = []
		for pic in model.current_prompt(1).pictures:
			prompt.append(pic["sprite"])
		var obs := {"screen": "shop", "busy": false, "attracting": false, "mode": mode,
			"held": sel.held_slot(), "prompt": prompt, "sources": sources,
			"dest_at": Vector2(dz.position.x + dz.size.x * 0.5, 0.55), "till": session.till(),
			"rounds_total": session.turns_total(), "wrong_total": session.wrong_total}
		var a: Dictionary = brain.next_action(obs)
		actions += 1
		match a.get("kind"):
			"tap": bp.tap(a["at"])
			"drag": bp.drag(a["from"], a["to"])
			_: break
		for p in _bot_drain_all(bp):
			sel.feed(p)
	return {"closing": session.is_closing(), "actions": actions, "till": session.till(), "rounds_total": session.turns_total(), "wrong_total": session.wrong_total}


func _test_bot_brain_plays_the_rules() -> void:
	print("\n[bot brain: plays whole sessions against the rules]")
	var all_ok := true
	var any_wrong := false
	for mode in ["drag", "tap_tap"]:
		for s in range(1, 6):
			var r := _bot_play_rules(s, mode)
			var ok: bool = r["closing"] and r["actions"] < 60 and r["till"] == r["rounds_total"]
			if not ok:
				print("    seed %d %s: %s" % [s, mode, r])
			all_ok = all_ok and ok
			any_wrong = any_wrong or int(r["wrong_total"]) > 0
	_check(all_ok, "seeds 1..5, drag and tap_tap: closing in fewer than 60 actions, till == rounds_total")
	_check(any_wrong, "the session counts wrong deliveries in wrong_total")


func _test_bot_observe_shop() -> void:
	print("\n[shop: what the bot can see]")
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	shop.set_provider_override(ReplayProviderCls.new())
	shop.set_model_seed(SEED)
	get_root().add_child(shop)
	await process_frame
	_check(shop.has_method("bot_observe"), "shop has bot_observe()")
	if shop.has_method("bot_observe"):
		var o: Dictionary = shop.bot_observe()
		var m: ShopModel = shop.model()
		var z := ZonesCls.new(m.items_on_shelf, 0.22, 0.33)
		_check(o.get("screen") == "shop" and o.get("mode") == "drag" and o.get("held") == -1 and o.get("busy") == false, "screen, mode, held, busy")
		var sources: Array = o.get("sources", [])
		_check(sources.size() == m.items_on_shelf, "one source per shelf slot")
		var inside := true
		for s in sources:
			inside = inside and z.slot_rect(int(s["slot"])).has_point(s["at"])
		_check(inside, "every source sits inside its slot's hit box")
		_check(o.get("prompt") == shop.bubble().shown_sprites(), "prompt is what the bubble shows")
		_check(z.customer_zone().has_point(o.get("dest_at", Vector2(-1, -1))), "dest_at is inside the customer zone")
		_check(o.get("till") == 0 and o.get("rounds_total") == 10 and o.get("wrong_total") == 0, "till, rounds_total, wrong_total")
	var title = load("res://scenes/title.tscn").instantiate()
	title.set_provider_override(ReplayProviderCls.new())
	title._no_scene_change = true
	get_root().add_child(title)
	await process_frame
	var to: Dictionary = title.bot_observe() if title.has_method("bot_observe") else {}
	_check(to.get("screen") == "title" and Rect2(0, 0, 1, 1).has_point(to.get("start_at", Vector2(-1, -1))), "title: start_at inside the stage")
	var closing = load("res://scenes/closing.tscn").instantiate()
	closing.set_provider_override(ReplayProviderCls.new())
	closing._no_scene_change = true
	get_root().add_child(closing)
	await process_frame
	var co: Dictionary = closing.bot_observe() if closing.has_method("bot_observe") else {}
	_check(co.get("screen") == "closing" and Rect2(0, 0, 1, 1).has_point(co.get("again_at", Vector2(-1, -1))), "closing: again_at inside the stage")
	for n in [shop, title, closing]:
		_drop_scene(n)
	await process_frame


func _test_bot_dev_args() -> void:
	print("\n[dev args: bot flags]")
	var a: Dictionary = DevArgsCls.parse(PackedStringArray(["--bot", "--bot-seed=7", "--bot-pace=3.5"]))
	_check(a.get("bot") == true and a.get("bot_seed") == 7 and is_equal_approx(a.get("bot_pace", 0.0), 3.5), "--bot, --bot-seed=7, --bot-pace=3.5")
	_check(is_equal_approx(DevArgsCls.parse(PackedStringArray(["--bot-mistakes=0.9"])).get("bot_mistakes", -1.0), 0.5), "--bot-mistakes=0.9 clamps to 0.5")
	_check(is_equal_approx(DevArgsCls.parse(PackedStringArray(["--bot-mistakes=-1"])).get("bot_mistakes", -1.0), 0.0), "--bot-mistakes=-1 clamps to 0")
	_check(is_equal_approx(DevArgsCls.parse(PackedStringArray(["--bot-speed=50"])).get("bot_speed", -1.0), 20.0), "--bot-speed=50 clamps to 20")
	_check(is_equal_approx(DevArgsCls.parse(PackedStringArray(["--bot-max-seconds=90"])).get("bot_max_seconds", -1.0), 90.0), "--bot-max-seconds=90")
	_check(DevArgsCls.parse(PackedStringArray(["--mode=tap_tap"])).get("mode") == "tap_tap", "--mode=tap_tap")
	_check(not DevArgsCls.parse(PackedStringArray(["--mode=fly"])).has("mode"), "an unknown --mode is ignored")


func _test_bot_result_line() -> void:
	print("\n[bot run: the one result line]")
	var run_cls = load(BOT_RUN_PATH)
	var ok_line: String = run_cls.result_line({"ok": true, "theme": "corner_shop", "seed": 1, "mode": "drag",
		"rounds": 10, "rounds_total": 10, "wrong": 2, "actions": 14, "game_seconds": 41.3, "max_idle": 3.2})
	_check(ok_line == "BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=2 actions=14 game_seconds=41.3 max_idle=3.2", "ok line: %s" % ok_line)
	var fail_line: String = run_cls.result_line({"ok": false, "reason": "stall", "theme": "corner_shop", "seed": 1, "mode": "drag",
		"rounds": 4, "rounds_total": 10, "wrong": 1, "actions": 9, "game_seconds": 75.0, "max_idle": 60.0})
	_check(fail_line == "BOT fail reason=stall theme=corner_shop seed=1 mode=drag rounds=4/10 wrong=1 actions=9 game_seconds=75.0 max_idle=60.0", "fail line: %s" % fail_line)


func _test_bot_does_not_read_the_model() -> void:
	print("\n[bot: decides from what is shown, never from the rules]")
	var clean := true
	for path in [BOT_PROVIDER_PATH, BOT_BRAIN_PATH, BOT_RUN_PATH]:
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null and f.get_as_text().find("_model") >= 0:
			clean = false
			print("    %s mentions _model" % path)
	_check(clean, "no bot script touches the shop's model")



# --- M2-2 content -------------------------------------------------------------
# Loaded by path so a missing file fails the tests, not the parse.
const CONTENT_PATH := "res://scripts/content.gd"
const SYNC_PATH := "res://scripts/dev/sync_manifests.gd"
const GOLDEN_PATH := "res://test/fixtures/serve_golden.json"


func _content_scripts_exist() -> bool:
	var ok := true
	for path in [CONTENT_PATH, SYNC_PATH]:
		var exists := ResourceLoader.exists(path)
		_check(exists, "%s exists" % path)
		ok = ok and exists
	return ok


func _content_cls():
	return load(CONTENT_PATH)


func _sound_tables() -> Dictionary:
	var c = _content_cls().builtin()
	var items := []
	for id in c.item_ids():
		items.append(c.item(id))
	var customers := []
	for id in c.customer_ids():
		customers.append(c.customer(id))
	var themes := []
	for id in c.theme_ids():
		themes.append(c.theme(id))
	return {"items": items, "customers": customers, "themes": themes}


func _test_content_files_load() -> void:
	print("\n[content: the three files load and are sound]")
	var c = _content_cls().from_dir("res://data/")
	_check(c.source() == "files", "source is files (got %s)" % c.source())
	_check(c.problems().is_empty(), "no problems: %s" % ", ".join(c.problems()))
	_check(c.item_ids().size() == 41, "41 items")
	_check(c.customer_ids().size() == 10, "10 customers")
	_check(c.theme_ids().size() == 5, "5 themes")
	_check(_content_cls().shared().source() == "files", "shared() reads the files")


func _test_content_builtin_matches_files() -> void:
	# Since M2-4a the files hold more than the fallback: everything the fallback
	# has must be the same in the files.
	print("\n[content: the built-in fallback equals its part of the files]")
	var b = _content_cls().builtin()
	var f = _content_cls().from_dir("res://data/")
	_check(Array(ShopModelCls.ITEM_POOL) == Array(b.theme_items("corner_shop")), "ITEM_POOL == builtin corner_shop items")
	_check(f.item_ids().slice(0, 8) == b.item_ids(), "the files start with the built-in items, in order")
	var same: bool = b.item_ids().size() == 8
	for id in b.item_ids():
		if b.item(id) != f.item(id):
			same = false
			print("    item differs: %s" % id)
	_check(same, "every built-in item has the same fields in the files")
	same = b.customer_ids() == f.customer_ids()
	for id in f.customer_ids():
		if b.customer(id) != f.customer(id):
			same = false
			print("    customer differs: %d" % id)
	_check(same, "every customer has the same fields")
	same = b.theme_ids() == PackedStringArray(["corner_shop"])
	for id in b.theme_ids():
		if b.theme(id) != f.theme(id):
			same = false
			print("    theme differs: %s" % id)
	_check(same, "the built-in theme has the same fields in the files")
	_check(b.source() == "builtin", "builtin() says builtin")


func _test_content_falls_back() -> void:
	print("\n[content: a missing or broken file falls back to the built-in tables]")
	var c = _content_cls().from_dir("res://test/fixtures/no_such_dir/")
	_check(c.source() == "builtin" and c.item_ids().size() == 8, "missing dir → builtin, 8 items")
	var dir := "user://bad_content/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var src = _content_cls().from_dir("res://data/")
	for name in ["customers.json", "themes.json"]:
		var w := FileAccess.open(dir + name, FileAccess.WRITE)
		w.store_string(FileAccess.get_file_as_string("res://data/" + name))
		w.close()
	var f := FileAccess.open(dir + "items.json", FileAccess.WRITE)
	f.store_string("[")
	f.close()
	var bad = _content_cls().from_dir(dir)
	_check(bad.source() == "builtin" and bad.item_ids().size() == 8, "items.json containing '[' → builtin")
	_check(src.source() == "files", "the real files are untouched")


func _test_content_problems() -> void:
	print("\n[content: problems() names each fault once]")
	var cls = _content_cls()
	var t := _sound_tables()
	var sound = cls.from_tables(t["items"], t["customers"], t["themes"])
	_check(sound.source() == "tables", "from_tables says tables")
	_check(sound.problems().is_empty(), "a sound table has no problems")
	# Each case: [label, mutate(t) -> void via lambda, id the problem must name]
	var cases := [
		["duplicate item id", func(x): x["items"].append(x["items"][0].duplicate()), "apple"],
		["bad id", func(x): x["items"].append(_item_row("Big Apple")), "Big Apple"],
		["missing key", func(x): x["items"][1].erase("subject"), "bread"],
		["bad article", func(x): x["items"][2]["article"] = "the", "teddy"],
		["empty name", func(x): x["items"][3]["name"] = "", "balloon"],
		["empty plural", func(x): x["items"][4]["plural"] = "", "flower"],
		["bad color", func(x): x["items"][5]["color"] = "plaid", "fish"],
		["bad shape", func(x): x["items"][6]["shape"] = "blob", "cake"],
		["customer id below 1", func(x): x["customers"].append({"id": 0, "slug": "customer_0", "name": "nobody", "tts_pitch": 1.0, "move": "hop", "subject": "x"}), "0"],
		["bad slug", func(x): x["customers"][1]["slug"] = "grandma", "2"],
		["pitch out of range", func(x): x["customers"][2]["tts_pitch"] = 3.0, "3"],
		["theme names an unknown item", func(x): x["themes"][0]["items"].append("rocket"), "rocket"],
		["theme names an unknown customer", func(x): x["themes"][0]["customers"].append(99), "99"],
		["theme lists an item twice", func(x): x["themes"][0]["items"].append("apple"), "apple"],
		["theme with fewer than 2 items", func(x): x["themes"][0]["items"] = ["apple"], "corner_shop"],
		["theme with no customer", func(x): x["themes"][0]["customers"] = [], "corner_shop"],
		["theme with a bad color", func(x): x["themes"][0]["color"] = "green", "corner_shop"],
		["theme with no color", func(x): x["themes"][0].erase("color"), "corner_shop"],
		["no theme", func(x): x["themes"].clear(), "theme"],
	]
	for case in cases:
		var x: Dictionary = _sound_tables()
		case[1].call(x)
		var c = cls.from_tables(x["items"], x["customers"], x["themes"])
		var p: PackedStringArray = c.problems()
		_check(p.size() == 1 and p[0].find(str(case[2])) >= 0, "%s → one problem naming %s (got %s)" % [case[0], case[2], " | ".join(p)])


func _item_row(id: String) -> Dictionary:
	return {"id": id, "name": "thing", "plural": "things", "article": "a", "color": "", "shape": "", "subject": "a thing"}


func _test_content_phrases() -> void:
	print("\n[content: phrases]")
	var c = _content_cls().shared()
	_check(c.phrase("apple") == "an apple", "apple → an apple")
	_check(c.phrase("bread") == "some bread", "bread → some bread")
	_check(c.phrase("nope") == "", "unknown → empty")
	_check(c.order_text("apple") == "Can I have an apple, please?", "order text")
	_check(c.oops_text("bread") == "Hee hee, that's some bread!", "oops text")
	_check(c.themes_of("apple") == PackedStringArray(["corner_shop", "fruit_stand"]), "themes_of(apple)")
	_check(c.item("nope").is_empty() and not c.has_item("nope") and c.has_item("hat"), "item()/has_item()")


func _test_content_lines_in_step() -> void:
	print("\n[content: every item's lines match the data]")
	var c = _content_cls().shared()
	var ok := true
	for id in c.item_ids():
		if LinesCls.text("order_" + id) != c.order_text(id) or LinesCls.text("oops_" + id) != c.oops_text(id):
			ok = false
			print("    lines differ for %s" % id)
	_check(ok, "order_/oops_ lines == data for all %d items" % c.item_ids().size())


func _test_content_manifests_in_step() -> void:
	print("\n[content: the Mac manifests are in step with the data]")
	var sync = load(SYNC_PATH)
	var root := ProjectSettings.globalize_path("res://").path_join("../tools/").simplify_path()
	var assets_csv := FileAccess.get_file_as_string(root.path_join("assets.csv"))
	var voice_csv := FileAccess.get_file_as_string(root.path_join("voice_lines.csv"))
	_check(assets_csv != "" and voice_csv != "", "both CSVs read")
	var c = _content_cls().shared()
	var m: Dictionary = sync.missing_rows(c, assets_csv, voice_csv)
	_check(m["assets"].is_empty() and m["voice"].is_empty(), "nothing missing (assets %d, voice %d)" % [m["assets"].size(), m["voice"].size()])
	var t := _sound_tables()
	var rocket := {"id": "rocket", "name": "rocket", "plural": "rockets", "article": "a", "color": "", "shape": "", "subject": "a bright rocket"}
	t["items"].append(rocket)
	t["themes"][0]["items"].append("rocket")
	var c2 = _content_cls().from_tables(t["items"], t["customers"], t["themes"])
	var m2: Dictionary = sync.missing_rows(c2, assets_csv, voice_csv)
	_check(m2["assets"] == PackedStringArray(['item_rocket,sprites,"a bright rocket, one object, isolated on a plain flat background"']), "one assets row: %s" % str(m2["assets"]))
	_check(m2["voice"] == PackedStringArray(['order_rocket,af_heart,0.95,"Can I have a rocket, please?"', 'oops_rocket,af_heart,0.95,"Hee hee, that\'s a rocket!"']), "two voice rows: %s" % str(m2["voice"]))


func _test_content_golden_no_behavior_change() -> void:
	print("\n[content: the shop plays exactly as before (golden file)]")
	var golden = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_PATH))
	_check(golden is Dictionary and golden.size() == 60, "golden file has 60 runs")
	if not golden is Dictionary:
		return
	var shared = _content_cls().shared()
	for with_content in [false, true]:
		var bad := 0
		for n in [3, 6, 8]:
			for s in range(1, 21):
				var cfg = GameConfigCls.new()
				cfg.set_overrides({"items_on_shelf": n})
				var m = ShopModelCls.new(cfg, s, shared, "corner_shop") if with_content else ShopModelCls.new(cfg, s)
				m.start()
				var want: Dictionary = golden["%d/%d" % [n, s]]
				for i in 10:
					if ",".join(m.shelf) != want["shelf_before_turn"][i] or m.order_item() != want["order"][i]:
						bad += 1
						break
					m.deliver(m.order_slot())
				if not m.is_closing():
					bad += 1
		_check(bad == 0, "%s: all 60 runs match (%d differ)" % ["with content" if with_content else "no content", bad])


func _test_content_customer_ids() -> void:
	print("\n[content: who comes in]")
	var cfg = GameConfigCls.new()
	cfg.set_overrides({"rounds_per_session": 20})
	var m = ShopModelCls.new(cfg, 1, _content_cls().shared(), "corner_shop")
	m.start()
	# Who comes in order is CustomerQueue's rule now (M2-5, tested there): ten
	# different faces in the first ten rounds, never the same twice running.
	var ids := []
	for i in 12:
		ids.append(m.customer_id())
		m.deliver(m.order_slot())
	var first_ten := ids.slice(0, 10)
	first_ten.sort()
	var neighbours_differ := true
	for i in range(1, ids.size()):
		neighbours_differ = neighbours_differ and ids[i] != ids[i - 1]
	_check(first_ten == [1, 2, 3, 4, 5, 6, 7, 8, 9, 10] and neighbours_differ, "customer_id over 12 rounds: %s" % str(ids))
	_check(m.theme_id() == "corner_shop", "theme_id")
	var odd = ShopModelCls.new(cfg, 1, _content_cls().shared(), "moon_base")
	_check(odd.theme_id() == "corner_shop", "an unknown theme → the first theme")
	var plain = ShopModelCls.new(cfg, 1)
	plain.start()
	_check(plain.customer_id() in Array(_content_cls().builtin().customer_ids()) and plain.theme_id() == "corner_shop", "no content → builtin corner shop")


func _test_content_audio_pitches() -> void:
	print("\n[content: customer pitches can come from data]")
	ShopAudioCls.set_pitches({7: 1.5})
	_check(is_equal_approx(ShopAudioCls.tts_pitch_for(7), 1.5), "set_pitches({7: 1.5}) → 1.5")
	ShopAudioCls.set_pitches({})
	_check(is_equal_approx(ShopAudioCls.tts_pitch_for(1), 1.25), "set_pitches({}) restores the built-in five")
	_check(is_equal_approx(ShopAudioCls.tts_pitch_for(99), 1.0), "unknown customer → 1.0")


func _test_content_shop_source() -> void:
	print("\n[content: shop.gd takes customers from the model]")
	var src := FileAccess.get_file_as_string("res://scripts/shop.gd")
	_check(src.find("CUSTOMER_COUNT") < 0, "no CUSTOMER_COUNT in shop.gd")
	_check(src.find("% 5") < 0, "no '% 5' in shop.gd")


# --- M2-3 activities ----------------------------------------------------------
# Loaded by path so a missing file fails the tests, not the parse.
const ACTIVITY_PATH := "res://scripts/activity.gd"
const SERVE_ACTIVITY_PATH := "res://scripts/activities/serve_activity.gd"
const SESSION_PATH := "res://scripts/session.gd"


func _activity_scripts_exist() -> bool:
	var ok := true
	for path in [ACTIVITY_PATH, SERVE_ACTIVITY_PATH, SESSION_PATH]:
		var exists := ResourceLoader.exists(path)
		_check(exists, "%s exists" % path)
		ok = ok and exists
	return ok


func _serve_started(seed_val: int, turns: int, cfg = null):
	if cfg == null:
		cfg = GameConfigCls.new()
	var act = load(SERVE_ACTIVITY_PATH).new()
	act.start({"content": _content_cls().builtin(), "config": cfg, "seed": seed_val,
		"theme_id": "corner_shop", "turns": turns, "level": 1})
	return act


func _session_of(plan: Array, seed_val: int, cfg = null):
	if cfg == null:
		cfg = GameConfigCls.new()
	var s = load(SESSION_PATH).new(plan, _content_cls().builtin(), cfg, seed_val)
	s.start()
	return s


func _test_activity_base_defaults() -> void:
	print("\n[activity: the base answers harmlessly]")
	var a = load(ACTIVITY_PATH).new()
	a.start({})
	var h: Dictionary = a.hint()
	_check(a.id() == "" and a.sources().is_empty() and a.dests().is_empty(), "id empty, no sources, no dests")
	_check(a.prompt() is Prompt and a.prompt().is_empty(), "prompt() is an empty Prompt")
	_check(a.place(0, 0) == "again", "place(0, 0) == \"again\"")
	_check(a.again_lines(0).is_empty() and a.thanks_line() == "", "no again lines, no thanks line")
	_check(h.get("source") == -1 and h.get("dest") == -1 and h.get("strength") == 0, "hint is none")
	_check(a.turn() == 0 and a.is_done() and a.progress() == Vector2i.ZERO, "turn 0, done, progress (0, 0)")


func _test_serve_activity() -> void:
	print("\n[serve activity: an adapter over ShopModel]")
	var cfg = GameConfigCls.new()
	var act = _serve_started(SEED, 10, cfg)
	var m: ShopModel = act.model()
	_check(act.id() == "serve", "id() == \"serve\"")
	_check(act.sources().size() == cfg.items_on_shelf, "one source per shelf slot")
	var src0: Dictionary = act.sources()[0]
	_check(src0.get("slot") == 0 and src0.get("sprite") == "item_" + m.shelf_item(0) and src0.get("item") == m.shelf_item(0), "source 0: slot, sprite, item")
	var d: Array = act.dests()
	_check(d.size() == 1 and d[0].get("slot") == 0 and String(d[0].get("sprite", "")).begins_with("customer") and not d[0].has("rect"), "one destination, the customer, no rect")
	_check(act.prompt().line_slug == "order_" + m.order_item(), "prompt is the order")
	_check(act.hint().get("strength") == 1 and act.hint().get("source") == m.order_slot() and act.hint().get("dest") == 0, "opening rounds: soft hint on the order slot")
	_check(act.place(m.order_slot(), 0) == "correct" and act.turn() == 1, "the right thing to the customer: correct, turn 1")
	_check(act.progress() == Vector2i(1, 10), "progress (1, 10)")
	var wrong: int = (m.order_slot() + 1) % m.items_on_shelf
	var wrong_item := m.shelf_item(wrong)
	_check(act.place(wrong, 0) == "again" and act.turn() == 1, "a wrong thing: again, turn unchanged")
	_check(act.again_lines(wrong) == PackedStringArray(["oops_" + wrong_item]), "again_lines names what she offered")
	_check(act.thanks_line() == "thanks", "thanks_line")
	_check(act.hint().get("strength") == 1, "after one wrong try the hint is soft (M2-6: strong after two)")
	var before := m.wrong_attempts()
	_check(act.place(m.order_slot(), 1) == "again" and m.wrong_attempts() == before and act.turn() == 1, "no such destination: again, no wrong attempt counted")
	_check(not act.is_done(), "not done after one turn")


func _test_session_golden_no_behavior_change() -> void:
	print("\n[session: the default plan plays exactly as before (golden file)]")
	var golden = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_PATH))
	if not golden is Dictionary:
		_check(false, "golden file readable")
		return
	var bad := 0
	for n in [3, 6, 8]:
		for s in range(1, 21):
			var cfg = GameConfigCls.new()
			cfg.set_overrides({"items_on_shelf": n})
			var ses = _session_of(load(SESSION_PATH).default_plan(cfg), s, cfg)
			var want: Dictionary = golden["%d/%d" % [n, s]]
			for i in 10:
				var m: ShopModel = ses.current().model()
				if ",".join(m.shelf) != want["shelf_before_turn"][i] or m.order_item() != want["order"][i]:
					bad += 1
					break
				ses.place(m.order_slot(), 0)
			if not ses.is_closing() or ses.till() != 10:
				bad += 1
	_check(bad == 0, "all 60 runs match and close with till 10 (%d differ)" % bad)


func _test_session_two_blocks() -> void:
	print("\n[session: two serving blocks]")
	var cls = load(SESSION_PATH)
	var ses = _session_of([{"activity": "serve", "turns": 2}, {"activity": "serve", "turns": 3}], 1)
	_check(ses.turns_total() == 5, "turns_total() == 5")
	var first_shelf: Array = ses.current().model().shelf.duplicate()
	var idx := []
	var tills := [ses.till()]
	var closing_early := false
	for i in 5:
		idx.append(ses.activity_index())
		var m: ShopModel = ses.current().model()
		var r: String = ses.place(m.order_slot(), 0)
		if r != "correct":
			print("    turn %d answered %s" % [i + 1, r])
		tills.append(ses.till())
		if i < 4 and ses.is_closing():
			closing_early = true
	_check(idx == [0, 0, 1, 1, 1], "activity_index 0 for two turns, then 1 (%s)" % str(idx))
	_check(tills == [0, 1, 2, 3, 4, 5], "till runs 0..5 (%s)" % str(tills))
	_check(not closing_early and ses.is_closing(), "closing only after the fifth turn")
	var second = cls.new([{"activity": "serve", "turns": 2}, {"activity": "serve", "turns": 3}], _content_cls().builtin(), GameConfigCls.new(), 1)
	second.start()
	for i in 2:
		second.place(second.current().model().order_slot(), 0)
	var expect = _serve_started(1 + 7919, 3)
	_check(second.current().model().shelf == expect.model().shelf, "second block's shelf comes from seed + 7919")
	_check(second.current().model().shelf != first_shelf, "and differs from the first block's for seed 1")


func _test_session_plan_cleaning() -> void:
	print("\n[session: plan cleaning]")
	var cfg = GameConfigCls.new()
	var cls = load(SESSION_PATH)
	_check(cls.default_plan(cfg) == [{"activity": "serve", "turns": cfg.rounds_per_session, "skills": load(SKILL_MIX_PATH).block(cfg.rounds_per_session, PackedStringArray(["find"]))}], "default plan: one serve block of rounds_per_session")
	var ses = _session_of([{"activity": "nope", "turns": 3}, {"activity": "serve", "turns": 0}], 1, cfg)
	_check(ses.turns_total() == cfg.rounds_per_session and ses.current().id() == "serve", "an unusable plan becomes the default plan")
	var empty = _session_of([], 1, cfg)
	_check(empty.turns_total() == cfg.rounds_per_session, "an empty plan becomes the default plan")
	_check(ses.theme_id() == "corner_shop", "theme_id()")


func _test_session_wrong_total() -> void:
	print("\n[session: every again is counted, nothing taken away]")
	var ses = _session_of(load(SESSION_PATH).default_plan(GameConfigCls.new()), SEED)
	var m: ShopModel = ses.current().model()
	var wrong: int = (m.order_slot() + 1) % m.items_on_shelf
	for i in 3:
		_check(ses.place(wrong, 0) == "again", "again %d" % (i + 1))
	_check(ses.wrong_total == 3, "wrong_total == 3")
	_check(ses.till() == 0, "till did not move")
	_check(ses.current() != null and not ses.is_closing(), "current() not null, not closing")


func _test_zones_dests() -> void:
	print("\n[zones: destinations by index]")
	var z := ZonesCls.new(6, 0.22, 0.33)
	_check(z.dest_count() == 1 and z.dest_rect(0) == z.customer_zone(), "default: one destination, the customer strip")
	_check(z.dest_at(_customer_point(z)) == 0, "inside the strip → 0")
	_check(z.dest_at(z.slot_center(0)) == -1, "on the shelf → -1")
	_check(z.dest_rect(5) == Rect2(-1, -1, 0, 0) and z.dest_rect(-1) == Rect2(-1, -1, 0, 0), "out of range → Rect2(-1, -1, 0, 0)")
	_check(z.dests_big_enough(), "default destinations are big enough")
	var a := Rect2(0.1, 0.1, 0.4, 0.4)
	var b := Rect2(0.4, 0.1, 0.4, 0.4)
	z.set_dests([a, b])
	_check(z.dest_count() == 2, "two destinations set")
	_check(z.dest_at(Vector2(0.15, 0.3)) == 0 and z.dest_at(Vector2(0.75, 0.3)) == 1, "a point in each → 0 and 1")
	_check(z.dest_at(Vector2(0.48, 0.3)) == 1 and z.dest_at(Vector2(0.42, 0.3)) == 0, "a point in both → the nearer centre")
	_check(z.in_customer_zone(Vector2(0.1, 0.9)) and z.customer_zone() == Rect2(0, 0, 0.33, 1), "the customer strip is unchanged by set_dests")
	z.set_dests([Rect2(0.5, 0.5, 0.1, 0.4)])
	_check(not z.dests_big_enough(), "a rect 0.1 wide is not big enough")
	z.set_dests([])
	_check(z.dest_count() == 1 and z.dest_rect(0) == z.customer_zone(), "set_dests([]) restores the default")


func _test_select_dests() -> void:
	print("\n[select: releases name the destination]")
	var cfg = GameConfigCls.new()
	var zones = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
	var item: Vector2 = zones.slot_center(1)
	var c := _customer_point(zones)
	var out := _run_gesture(zones, "drag", _drag_round_samples(item, c))
	_check(out["released"].size() == 1 and out["released"][0]["dest"] == 0, "drag to the customer: dest 0")
	out = _run_gesture(zones, "drag", [[item.x, item.y, true], [item.x, item.y, false]])
	_check(out["released"].size() == 1 and out["released"][0]["dest"] == -1, "drag released on the shelf: dest -1")
	# Two destinations down the left strip, clear of the shelf.
	zones.set_dests([Rect2(0.0, 0.0, 0.3, 0.5), Rect2(0.0, 0.5, 0.3, 0.5)])
	var second := Vector2(0.15, 0.75)
	out = _run_gesture(zones, "drag", _drag_round_samples(item, second))
	_check(out["released"].size() == 1 and out["released"][0]["dest"] == 1, "drag over the second destination: dest 1")
	out = _run_gesture(zones, "tap_tap", [[item.x, item.y, true], [item.x, item.y, false], [second.x, second.y, true], [second.x, second.y, false]])
	_check(out["released"].size() == 1 and out["released"][0]["dest"] == 1, "tap_tap, second tap on the second destination: dest 1")
	var first := Vector2(0.15, 0.25)
	out = _run_gesture(zones, "tap_tap", [[item.x, item.y, true], [item.x, item.y, false], [first.x, first.y, true], [first.x, first.y, false]])
	_check(out["released"].size() == 1 and out["released"][0]["dest"] == 0, "tap_tap, second tap on the first destination: dest 0")


func _test_shop_holds_a_session() -> void:
	print("\n[shop: holds a session and plays ten rounds to closing]")
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	shop.set_provider_override(ReplayProviderCls.new())
	shop.set_model_seed(SEED)
	shop._no_scene_change = true
	get_root().add_child(shop)
	await process_frame
	_check(shop.session() != null, "session() is not null")
	_check(shop.session() != null and shop.model() == shop.session().current().model(), "model() is the serve activity's model")
	SessionState.last_till = 0
	var old_scale := Engine.time_scale
	Engine.time_scale = 8.0
	var rounds := 0
	while rounds < 10 and not shop.session().is_closing():
		shop._on_item_released(shop.model().order_slot(), 0)
		rounds += 1
		var guard := 0
		while shop._busy and not shop.session().is_closing() and guard < 400:
			await process_frame
			guard += 1
	var guard2 := 0
	while SessionState.last_till == 0 and guard2 < 400:
		await process_frame
		guard2 += 1
	Engine.time_scale = old_scale
	_check(rounds == 10 and shop.session().is_closing(), "ten rounds, closing")
	_check(SessionState.last_till == 10, "SessionState.last_till == 10 (got %d)" % SessionState.last_till)
	_check(shop.bot_observe().get("till") == 10 and shop.bot_observe().get("rounds_total") == 10, "bot_observe reports till and rounds_total from the session")
	var dests: Array = shop.bot_observe().get("dests", [])
	_check(dests.size() == 1 and dests[0].get("slot") == 0 and dests[0].get("at") == ZonesCls.new(6, 0.22, 0.33).customer_zone().get_center(), "bot_observe dests: one, at the strip's centre")
	_drop_scene(shop)
	SessionState.last_till = 0
	await process_frame


func _test_activities_stay_plain() -> void:
	print("\n[activities: rules stay plain]")
	var clean := true
	for path in [ACTIVITY_PATH, SERVE_ACTIVITY_PATH, SESSION_PATH]:
		var src := FileAccess.get_file_as_string(path)
		for needle in ["extends Node", "Texture", "Sprite", "get_tree"]:
			if src.find(needle) >= 0:
				clean = false
				print("    %s mentions %s" % [path, needle])
	_check(clean, "no extends Node, Texture, Sprite or get_tree in activity.gd, serve_activity.gd, session.gd")
	_check(not "wrong_total" in ShopModelCls.new().get_property_list().map(func(p): return p["name"]), "ShopModel.wrong_total is gone")


# ------------------------------------------------- M1-3 style and carry pose --
# docs/STYLE_GUIDE.md. Loaded by path so a missing file fails the tests, not the parse.
const STYLE_PATH := "res://scripts/style.gd"
const CARRY_POSE_PATH := "res://scripts/carry_pose.gd"


func _style_scripts_exist() -> bool:
	var ok := true
	for path in [STYLE_PATH, CARRY_POSE_PATH]:
		var exists := ResourceLoader.exists(path)
		_check(exists, "%s exists" % path)
		ok = ok and exists
	return ok


## A pose stepped `seconds` at `fps`, held, moving at `speed` stage widths a second.
func _carried(seconds: float, fps: float, speed: float, start_x: float = 0.5):
	var pose = load(CARRY_POSE_PATH).new()
	var dt := 1.0 / fps
	var x := start_x
	for i in int(round(seconds * fps)):
		x += speed * dt
		pose.step(dt, true, x)
	return pose


func _test_style_constants() -> void:
	print("\n[style: one set of numbers]")
	var st = load(STYLE_PATH)
	_check(BakeoffArtCls.OUTLINE_SHADED == st.OUTLINE, "the painter's outline is Style.OUTLINE")
	var red := Color(0.9, 0.2, 0.2)
	_check(st.lit(red).get_luminance() > red.get_luminance(), "lit() is lighter")
	_check(st.shaded(red).get_luminance() < red.get_luminance(), "shaded() is darker")
	_check(is_equal_approx(st.lit(Color(0.9, 0.2, 0.2, 0.5)).a, 0.5) and is_equal_approx(st.shaded(Color(0.9, 0.2, 0.2, 0.5)).a, 0.5), "lit() and shaded() keep alpha")
	# The painter shades with the same two ends: top-left vertex lit, bottom-right shaded.
	var sq := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var cols: PackedColorArray = BakeoffArtCls._gradient(sq, red)
	_check(cols[0].is_equal_approx(st.lit(red)) and cols[2].is_equal_approx(st.shaded(red)), "the painter's gradient runs from Style.lit to Style.shaded")
	_check(st.CARRY_SCALE > 1.0 and st.CARRY_SCALE <= 1.25, "a carried thing grows a little (at most a quarter)")
	_check(st.TILT_MAX_DEG > 0.0 and st.TILT_MAX_DEG <= 12.0, "tilt stays gentle (at most 12 degrees)")
	_check(st.SHADOW_LIFT_STRENGTH < st.SHADOW_REST_STRENGTH, "a lifted shadow is fainter")
	_check(st.SHADOW_LIFT_OFFSET.y > st.SHADOW_REST_OFFSET.y and st.SHADOW_LIFT_OFFSET.x > st.SHADOW_REST_OFFSET.x, "a lifted shadow drops down and to the right (light from the upper left)")
	_check(st.OUTLINE_PX_AT_512 == 10.0 and st.ITEM_PX == 256 and st.ITEM_FILL == 0.86, "sprite numbers match docs/specs/M2-4a.md")


func _test_carry_pose_rest_and_lift() -> void:
	print("\n[carry pose: rest and lift]")
	var st = load(STYLE_PATH)
	var pose = load(CARRY_POSE_PATH).new()
	_check(pose.lift == 0.0 and pose.tilt == 0.0 and pose.scale_mul() == 1.0, "fresh: on the shelf, upright, own size")
	var last := 0.0
	var rising := true
	for i in 30:
		pose.step(1.0 / 60.0, true, 0.5)
		rising = rising and pose.lift >= last and pose.lift <= 1.0
		last = pose.lift
	_check(rising, "lift only rises while held and never passes 1")
	_check(pose.lift > 0.99, "fully lifted within half a second (got %.3f)" % pose.lift)
	_check(absf(pose.scale_mul() - st.CARRY_SCALE) < 0.005, "carried scale is Style.CARRY_SCALE")
	_check(pose.tilt == 0.0, "held still: no tilt")
	var quick = _carried(0.1, 60.0, 0.0)
	_check(quick.lift > 0.6, "most of the lift happens in the first tenth of a second (got %.2f)" % quick.lift)


func _test_carry_pose_tilt() -> void:
	print("\n[carry pose: tilt]")
	var st = load(STYLE_PATH)
	var cap := deg_to_rad(st.TILT_MAX_DEG)
	var right = _carried(0.5, 60.0, 0.5)
	var left = _carried(0.5, 60.0, -0.5)
	_check(right.tilt > deg_to_rad(4.0) and right.tilt <= cap + 0.0001, "carried right at an easy pace: leans right, 4 degrees to the cap (got %.1f)" % rad_to_deg(right.tilt))
	_check(absf(right.tilt + left.tilt) < 0.0001, "carried left: the mirror image")
	var fast = _carried(1.0, 60.0, 4.0, 0.0)   # long enough to settle
	_check(absf(fast.tilt - cap) < 0.002, "a fast swipe stops at the cap (got %.1f degrees)" % rad_to_deg(fast.tilt))
	var jump = load(CARRY_POSE_PATH).new()
	jump.step(1.0 / 60.0, true, 0.1)
	jump.step(1.0 / 60.0, true, 0.9)   # tap-tap: the thing jumps across the stage in one frame
	_check(absf(jump.tilt) <= cap + 0.0001 and not is_nan(jump.tilt), "a jump across the stage cannot pass the cap")
	var slow = _carried(1.0, 60.0, 0.03)
	_check(slow.tilt == 0.0, "a very slow drift does not tilt at all")


func _test_carry_pose_steady_hand() -> void:
	print("\n[carry pose: a shaky finger]")
	var pose = load(CARRY_POSE_PATH).new()
	var worst := 0.0
	for i in 120:
		pose.step(1.0 / 60.0, true, 0.5 + (0.002 if i % 2 == 0 else -0.002))
		worst = maxf(worst, absf(pose.tilt))
	_check(worst < deg_to_rad(0.5), "a finger trembling by 4 px does not rock the thing (worst %.2f degrees)" % rad_to_deg(worst))


func _test_carry_pose_release() -> void:
	print("\n[carry pose: release]")
	var pose = _carried(0.5, 60.0, 0.5)
	var last_lift: float = pose.lift
	var falling := true
	for i in 30:
		pose.step(1.0 / 60.0, false, 0.75)
		falling = falling and pose.lift <= last_lift and pose.lift >= 0.0
		last_lift = pose.lift
	_check(falling, "lift only falls after release")
	_check(pose.lift < 0.01 and absf(pose.tilt) < deg_to_rad(0.5), "half a second after release it sits flat and upright")
	pose.step(1.0 / 60.0, true, 0.2)   # picked up again somewhere else
	_check(pose.tilt >= -0.0001 and absf(pose.tilt) < deg_to_rad(0.5), "the next pick-up does not inherit a speed from the last carry")
	pose.reset()
	_check(pose.lift == 0.0 and pose.tilt == 0.0, "reset() puts it back on the shelf at once")
	var moving = _carried(0.5, 60.0, 0.5)
	moving.snap(true)
	_check(moving.lift == 1.0 and moving.tilt == 0.0, "snap(true): fully carried, upright")
	moving.snap(false)
	_check(moving.lift == 0.0 and moving.tilt == 0.0, "snap(false): at rest")


func _test_carry_pose_any_frame_rate() -> void:
	print("\n[carry pose: frame rate]")
	var a = _carried(0.2, 30.0, 0.4)
	var b = _carried(0.2, 120.0, 0.4)
	_check(absf(a.lift - b.lift) < 0.02 and absf(a.tilt - b.tilt) < deg_to_rad(1.0), "30 and 120 frames a second give the same pose (lift %.3f / %.3f, tilt %.2f / %.2f)" % [a.lift, b.lift, rad_to_deg(a.tilt), rad_to_deg(b.tilt)])
	var pose = load(CARRY_POSE_PATH).new()
	pose.step(0.0, true, 0.5)
	pose.step(-1.0, true, 0.6)
	_check(pose.lift == 0.0 and pose.tilt == 0.0, "a zero or negative step changes nothing")
	pose.step(5.0, true, 0.6)
	_check(pose.lift <= 1.0 and not is_nan(pose.lift) and not is_nan(pose.tilt), "a long hitch is safe")


func _test_carry_pose_shadow() -> void:
	print("\n[carry pose: shadow]")
	var st = load(STYLE_PATH)
	var pose = load(CARRY_POSE_PATH).new()
	_check(pose.shadow_offset(180.0).is_equal_approx(st.SHADOW_REST_OFFSET * 180.0), "at rest the shadow sits under the thing")
	_check(pose.shadow_half(180.0).is_equal_approx(st.SHADOW_REST_HALF * 180.0), "at rest the shadow is the rest size")
	_check(is_equal_approx(pose.shadow_strength(), st.SHADOW_REST_STRENGTH), "at rest the shadow is at rest strength")
	var up = _carried(0.5, 60.0, 0.0)
	_check(up.shadow_offset(180.0).distance_to(st.SHADOW_LIFT_OFFSET * 180.0) < 1.0, "lifted: the shadow has dropped away (got %s)" % str(up.shadow_offset(180.0)))
	_check(up.shadow_half(180.0).y > pose.shadow_half(180.0).y, "lifted: the shadow is softer and larger")
	_check(absf(up.shadow_strength() - st.SHADOW_LIFT_STRENGTH) < 0.01, "lifted: the shadow is fainter")
	_check(pose.shadow_offset(90.0).is_equal_approx(pose.shadow_offset(180.0) * 0.5), "the shadow scales with the thing's drawn size")


func _test_style_stays_plain() -> void:
	print("\n[style: plain scripts]")
	var clean := true
	for path in [STYLE_PATH, CARRY_POSE_PATH]:
		var src := FileAccess.get_file_as_string(path)
		for needle in ["extends Node", "Texture", "Sprite", "get_tree", "Tween"]:
			if src.find(needle) >= 0:
				clean = false
				print("    %s mentions %s" % [path, needle])
	_check(clean, "no nodes, textures, sprites or tweens in style.gd and carry_pose.gd")


# ---------------------------------------------- M1-4a depth and motion ------
# docs/specs/M1-4a.md. Motion runs on real time: wait in seconds, never frames.
const SOFT_BLOB_PATH := "res://scripts/soft_blob.gd"
const DRAWN_PX := 180.0


func _depth_scripts_exist() -> bool:
	var exists := ResourceLoader.exists(SOFT_BLOB_PATH)
	_check(exists, "%s exists" % SOFT_BLOB_PATH)
	return exists


## The shipped config with plain orders only (docs/specs/M3-2.md): the tests from
## before counting picture the plain serving loop.
func _plain_shop_config() -> GameConfig:
	return GameConfigCls.new().load_from("res://config.cfg").set_overrides({"order_skills": "find", "activities": ""})   # M3-4: and no visit in the middle


## A shop driven by a StepProvider, quiet voice, seeded. Returns [shop, provider].
func _depth_shop(mode: String = "drag", overrides: Dictionary = {}) -> Array:
	var sp := StepProvider.new()
	var shop = load("res://scenes/shop.tscn").instantiate()
	var cfg = _plain_shop_config()
	var o := {"interaction_mode": mode}
	o.merge(overrides, true)
	cfg.set_overrides(o)
	shop.set_config_override(cfg)
	shop.set_provider_override(sp)
	shop.set_model_seed(SEED)
	shop._no_scene_change = true
	get_root().add_child(shop)
	await process_frame
	return [shop, sp]


## Hand the shop exactly one sample and let one frame run.
func _feed(sp: StepProvider, x: float, y: float, down: bool) -> void:
	sp.samples = [_pt(x, y, down)]
	sp.start()
	await process_frame


## Wait `seconds` of real time, a frame at a time, without new samples.
func _idle(seconds: float) -> void:
	await create_timer(seconds).timeout


func _item_scale_of(shop) -> Vector2:
	return shop._item_scale()


func _test_soft_blob() -> void:
	print("\n[soft blob: one shared texture, placed by size and strength]")
	var blob = load(SOFT_BLOB_PATH)
	var st = load(STYLE_PATH)
	var t1 = blob.shadow_texture()
	var t2 = blob.shadow_texture()
	_check(t1 != null and t1 == t2, "shadow_texture() returns the same object twice")
	_check(blob.glow_texture() != null and blob.glow_texture() == blob.glow_texture(), "glow_texture() returns the same object twice")
	var img: Image = t1.get_image()
	if img != null:
		var mid := img.get_pixel(img.get_width() / 2, img.get_height() / 2)
		var corner := img.get_pixel(0, 0)
		_check(absf(mid.a - st.SHADOW_CORE_ALPHA) < 0.05, "the shadow's middle has the core alpha (got %.3f)" % mid.a)
		_check(corner.a < 0.01, "the shadow's corner is clear (got %.3f)" % corner.a)
	else:
		var cols: PackedColorArray = t1.gradient.colors
		_check(absf(cols[0].a - st.SHADOW_CORE_ALPHA) < 0.05, "the shadow's middle has the core alpha (gradient)")
		_check(cols[cols.size() - 1].a < 0.01, "the shadow's rim is clear (gradient)")
	var s: Sprite2D = blob.make_shadow()
	_check(s.texture == t1 and s.centered, "make_shadow() is a centred sprite on the shared texture")
	blob.place(s, Vector2(100, 200), Vector2(50, 10), 0.4)
	var drawn := Vector2(s.texture.get_width(), s.texture.get_height()) * s.scale
	_check(s.position == Vector2(100, 200), "place() sets the position")
	_check(drawn.is_equal_approx(Vector2(100, 20)), "place() makes the drawn size half * 2 (got %s)" % str(drawn))
	_check(is_equal_approx(s.modulate.a, 0.4), "place() sets the alpha to the strength")
	blob.place(s, Vector2.ZERO, Vector2(1, 1), 3.0)
	_check(s.modulate.a == 1.0, "a strength above 1 is clamped")
	blob.place(s, Vector2.ZERO, Vector2(1, 1), -2.0)
	_check(s.modulate.a == 0.0, "a strength below 0 is clamped")
	s.free()


func _test_depth_shelf_shadows() -> void:
	print("\n[depth: a soft shadow under every thing on the shelf, still while the thing bobs]")
	var st = load(STYLE_PATH)
	var made := await _depth_shop()
	var shop = made[0]
	var n: int = shop._shelf_sprites.size()
	var all_there := true
	for i in n:
		all_there = all_there and shop.shelf_shadow(i) != null
	_check(n == 6 and all_there, "a shadow for each of the six slots")
	await process_frame
	var placed := true
	for i in n:
		var want: Vector2 = shop._slot_home(i) + st.SHADOW_REST_OFFSET * DRAWN_PX
		placed = placed and shop.shelf_shadow(i).position.distance_to(want) <= 1.0
	_check(placed, "each shadow sits under its slot after a frame")
	await _idle(0.5)
	placed = true
	for i in n:
		var want: Vector2 = shop._slot_home(i) + st.SHADOW_REST_OFFSET * DRAWN_PX
		placed = placed and shop.shelf_shadow(i).position.distance_to(want) <= 1.0
	_check(placed, "and is still there 0.5 s later (it does not follow the bob)")
	var first_sprite := 1 << 30
	var last_shadow := -1
	for i in n:
		first_sprite = mini(first_sprite, shop.shelf_sprite(i).get_index())
		last_shadow = maxi(last_shadow, shop.shelf_shadow(i).get_index())
	_check(last_shadow < first_sprite, "every shadow is behind every shelf sprite")
	var apart := true
	for i in n:
		for j in range(i + 1, n):
			var a: Sprite2D = shop.shelf_shadow(i)
			var b: Sprite2D = shop.shelf_shadow(j)
			# The blob's alpha falls linearly to 0 at its rim; its outer tenth is
			# below 6% of the core and cannot be seen. Compare the visible parts
			# (correction to the spec's test 3, see docs/specs/M1-4a.md).
			var ha: Vector2 = st.SHADOW_REST_HALF * DRAWN_PX * 0.9
			var ra := Rect2(a.position - ha, ha * 2.0)
			var rb := Rect2(b.position - ha, ha * 2.0)
			if ra.intersects(rb):
				apart = false
	_check(apart, "at six items the visible parts of no two shelf shadows overlap")
	_check(is_equal_approx(shop.shelf_shadow(0).modulate.a, st.SHADOW_REST_STRENGTH), "a shelf shadow is at rest strength")
	_drop_scene(shop)
	await _idle(0.25)


func _test_depth_customer_shadow_and_glow() -> void:
	print("\n[depth: the customer stands on a shadow; a pool of light replaces the green strip]")
	var st = load(STYLE_PATH)
	var made := await _depth_shop()
	var shop = made[0]
	await process_frame
	var cs: Sprite2D = shop.customer_shadow()
	var cpos: Vector2 = shop._customer_pos()
	_check(cs != null and absf(cs.position.x - cpos.x) <= 1.0 and absf(cs.position.y - (cpos.y + 180.0 + 6.0)) <= 1.0,
		"the customer's shadow is under her feet (got %s)" % (str(cs.position) if cs != null else "none"))
	_check(cs != null and cs.get_index() < shop._customer.get_index(), "and behind her")
	_check(shop.get("_drop_zone") == null, "the old green drop strip is gone")
	var g: Sprite2D = shop.glow()
	_check(g != null and is_equal_approx(g.modulate.a, st.GLOW_REST), "the pool of light rests at GLOW_REST")
	_check(g != null and g.get_index() < shop.shelf_shadow(0).get_index() and g.get_index() < cs.get_index(), "the light is behind the shadows")
	# A hop shrinks her shadow but leaves it on the floor.
	var rest_half := cs.scale
	# Since M2-5 the sprite stands at its feet, _stand_pos(); the shadow has not moved.
	shop._customer.position.y = shop._stand_pos().y - 80.0
	shop._animate_depth(0.0)
	_check(cs.scale.x < rest_half.x and is_equal_approx(cs.position.y, cpos.y + 186.0), "a hop shrinks her shadow; it stays on the floor")
	shop._customer.position = shop._stand_pos()
	_drop_scene(shop)
	await _idle(0.25)


## Press on `slot`, then glide in real time through `path` (Array of [x, y, seconds]),
## calling `watch` after every frame. The finger stays down.
func _glide(sp: StepProvider, shop, start: Vector2, path: Array, watch: Callable) -> void:
	await _feed(sp, start.x, start.y, false)
	await _feed(sp, start.x, start.y, true)
	var from := start
	for leg in path:
		var to := Vector2(float(leg[0]), float(leg[1]))
		var secs := float(leg[2])
		var t0 := Time.get_ticks_usec()
		while true:
			var k := minf(1.0, float(Time.get_ticks_usec() - t0) / 1000000.0 / maxf(secs, 0.0001))
			var p := from.lerp(to, k)
			await _feed(sp, p.x, p.y, true)
			watch.call()
			if k >= 1.0:
				break
		from = to


func _test_depth_carry_and_return() -> void:
	print("\n[depth: a carried thing grows, leans into its travel, its shadow drops away; let go, it settles]")
	var st = load(STYLE_PATH)
	var made := await _depth_shop()
	var shop = made[0]
	var sp: StepProvider = made[1]
	var slot: int = shop.model().order_slot()
	var start: Vector2 = shop._zones.slot_center(slot)
	var spr: Sprite2D = shop.shelf_sprite(slot)
	var base: Vector2 = _item_scale_of(shop)
	var cap := deg_to_rad(st.TILT_MAX_DEG)
	var stats := {"grew": true, "too_big": false, "leaned_left": false, "past_cap": false, "z": true, "dropped": true, "lifted_seen": false}
	var watch := func() -> void:
		if shop._held_slot != slot:
			return
		if spr.scale.x <= base.x:
			stats["grew"] = false
		if spr.scale.x > base.x * st.CARRY_SCALE + 0.001:
			stats["too_big"] = true
		if spr.rotation < -0.001:
			stats["leaned_left"] = true
		if spr.rotation < -cap - 0.0001 or spr.rotation > cap + 0.0001:
			stats["past_cap"] = true
		if shop.shelf_shadow(slot).z_index != 9:
			stats["z"] = false
		if shop.carry_pose().lift > 0.9:
			stats["lifted_seen"] = true
			if shop.shelf_shadow(slot).position.y - spr.position.y <= st.SHADOW_REST_OFFSET.y * DRAWN_PX:
				stats["dropped"] = false
	# Right, then right to left across the stage, then a still hold.
	await _glide(sp, shop, start, [[0.95, start.y, 0.25], [0.36, start.y, 0.5], [0.36, start.y, 0.3]], watch)
	_check(stats["grew"] and not stats["too_big"], "while held it is bigger than on the shelf, never past CARRY_SCALE")
	_check(stats["leaned_left"], "moving left it leans left")
	_check(not stats["past_cap"], "it never leans past %.0f degrees" % st.TILT_MAX_DEG)
	_check(stats["z"], "its shadow is drawn at z 9 while carried")
	_check(stats["lifted_seen"] and stats["dropped"], "once lifted its shadow has dropped further below it")
	_check(spr.z_index == 10, "the carried thing is drawn at z 10")
	# Let go on nothing.
	await _feed(sp, 0.36, start.y, false)
	await _idle(1.0)
	await process_frame
	var home: Vector2 = shop._slot_home(slot)
	_check(absf(spr.position.x - home.x) < 0.5 and absf(spr.position.y - home.y) <= 6.5, "1 s after letting go it is back in its slot")
	_check(spr.rotation == 0.0, "upright (rotation exactly 0)")
	_check(spr.scale == base, "its shelf size (scale exactly the item scale)")
	_check(shop.shelf_shadow(slot).z_index == 0 and spr.z_index == 0, "it and its shadow are back on the shelf layer")
	_check(shop.carry_pose().lift == 0.0, "the pose is at rest")
	_check(shop.shelf_shadow(slot).position.distance_to(home + st.SHADOW_REST_OFFSET * DRAWN_PX) <= 1.0, "its shadow is back under the slot")
	_drop_scene(shop)
	await _idle(0.25)


func _test_depth_wrong_answer_and_regrab() -> void:
	print("\n[depth: a wrong thing handed over is answered as kindly as before, then settles; a quick re-grab works]")
	var st = load(STYLE_PATH)
	var made := await _depth_shop()
	var shop = made[0]
	var sp: StepProvider = made[1]
	var fake := FakeSpeech.new()
	var audio: ShopAudio = shop.audio()
	audio.set_clip_lookup(_no_clips)
	audio.stop_speech()
	audio.clear_spoken_log()
	audio.set_speech_backend(fake)
	shop._present_turn()
	var model = shop.model()
	var wrong: int = (model.order_slot() + 1) % model.items_on_shelf
	var offered: String = model.shelf_item(wrong)
	var start: Vector2 = shop._zones.slot_center(wrong)
	await _glide(sp, shop, start, [[0.15, 0.6, 0.3]], func() -> void: pass)
	await _feed(sp, 0.15, 0.6, false)
	for i in 4:
		fake.finish()
	var log: Array = audio.spoken_log()
	_check(log.size() == 3 and log[0]["slug"] == "order_" + model.order_item() and log[1]["slug"] == "oops_" + offered and log[2]["slug"] == "order_" + model.order_item(),
		"spoken: the order, oops_%s, the order again" % offered)
	_check(model.till == 0, "nothing is lost")
	await _idle(1.0)
	await process_frame
	var spr: Sprite2D = shop.shelf_sprite(wrong)
	var home: Vector2 = shop._slot_home(wrong)
	_check(absf(spr.position.x - home.x) < 0.5 and spr.rotation == 0.0 and spr.scale == _item_scale_of(shop) and shop.shelf_shadow(wrong).z_index == 0 and shop.carry_pose().lift == 0.0,
		"1 s later it is home, upright, shelf size, shadow on the shelf layer")
	# Let go on nothing, then grab it again 0.1 s later while it floats home.
	await _glide(sp, shop, start, [[0.6, 0.3, 0.15]], func() -> void: pass)
	await _feed(sp, 0.6, 0.3, false)
	await _idle(0.1)
	var follows := {"ok": true, "frames": 0}
	var at := spr.position / Vector2(1920, 1080)
	var watch := func() -> void:
		follows["frames"] += 1
		var p: Vector2 = sp.samples[0].x * Vector2(1, 0) * 1920.0 + Vector2(0, sp.samples[0].y * 1080.0)
		if shop._held_slot != wrong or spr.position.distance_to(p) > 0.5 or spr.z_index != 10 or shop.shelf_shadow(wrong).z_index != 9:
			follows["ok"] = false
	await _glide(sp, shop, at, [[0.62, 0.35, 0.4]], watch)
	_check(follows["ok"] and follows["frames"] > 3, "re-grabbed 0.1 s after letting go, it follows the finger at z 10 with its shadow at z 9 (%d frames)" % follows["frames"])
	await _feed(sp, 0.62, 0.35, false)
	await _idle(0.6)
	_drop_scene(shop)
	await _idle(0.25)


func _test_depth_right_answer() -> void:
	print("\n[depth: a right thing flies to the customer upright; its shadow comes back for the next one]")
	var st = load(STYLE_PATH)
	var made := await _depth_shop()
	var shop = made[0]
	var sp: StepProvider = made[1]
	var slot: int = shop.model().order_slot()
	var spr: Sprite2D = shop.shelf_sprite(slot)
	await _glide(sp, shop, shop._zones.slot_center(slot), [[0.15, 0.6, 0.25]], func() -> void: pass)
	await _feed(sp, 0.15, 0.6, false)
	var guard := 0
	while shop._coins_root.get_child_count() == 0 and guard < 600:
		await process_frame
		guard += 1
	_check(shop._coins_root.get_child_count() == 1 and absf(spr.rotation) < 0.0001, "when the delivery lands it is upright (rotation %.4f)" % spr.rotation)
	_check(shop._shadow_fade[slot] < 0.05, "its shadow has faded out on the way")
	# It stays in the customer's hands: the shelf bob must not pull it back up to its row.
	for i in 3:
		await process_frame
	_check(shop._busy and spr.position.distance_to(shop._customer_pos()) < 1.0,
		"after it lands the thing stays with the customer (at %s, customer %s)" % [str(spr.position), str(shop._customer_pos())])
	guard = 0
	while shop._busy and guard < 600:
		await process_frame
		guard += 1
	await process_frame
	_check(is_equal_approx(shop.shelf_shadow(slot).modulate.a, st.SHADOW_REST_STRENGTH), "after the shelf refreshes its shadow is back at rest strength")
	_check(shop._delivered_slot == -1, "nothing is flying any more")
	_drop_scene(shop)
	await _idle(0.25)


func _test_depth_glow_levels() -> void:
	print("\n[depth: the pool of light brightens as a thing comes near, and settles]")
	var st = load(STYLE_PATH)
	var made := await _depth_shop()
	var shop = made[0]
	var sp: StepProvider = made[1]
	var slot: int = shop.model().order_slot()
	var g: Sprite2D = shop.glow()
	var dz: float = shop._config.drop_zone_size
	var held := {"ok": true, "frames": 0}
	var t0 := [0]
	var watch := func() -> void:
		if Time.get_ticks_msec() - t0[0] > 250:
			held["frames"] += 1
			if absf(g.modulate.a - st.GLOW_OVER) > 0.001:
				held["ok"] = false
	var start: Vector2 = shop._zones.slot_center(slot)
	await _glide(sp, shop, start, [[dz * 0.5, 0.6, 0.15]], func() -> void: pass)
	t0[0] = Time.get_ticks_msec()
	await _glide_on(sp, [[dz * 0.3, 0.4, 0.15], [dz * 0.7, 0.7, 0.15], [dz * 0.4, 0.5, 0.2]], watch)
	_check(absf(g.modulate.a - st.GLOW_OVER) < 0.001, "over the strip it is at its brightest")
	_check(held["ok"] and held["frames"] > 2, "moving about inside the strip it stays there (%d frames checked)" % held["frames"])
	await _glide_on(sp, [[dz + 0.06, 0.5, 0.05]], func() -> void: pass)
	await _hold(sp, dz + 0.06, 0.5, 0.5)
	_check(absf(g.modulate.a - st.GLOW_NEAR) < 0.001, "near the strip it is a little brighter (%.3f)" % g.modulate.a)
	await _feed(sp, dz + 0.06, 0.5, false)
	await _idle(0.5)
	_check(absf(g.modulate.a - st.GLOW_REST) < 0.001, "let go, it rests again (%.3f)" % g.modulate.a)
	_drop_scene(shop)
	await _idle(0.25)


## Keep the finger down, moving through `path` from wherever it is.
func _glide_on(sp: StepProvider, path: Array, watch: Callable) -> void:
	var last: InputProvider.Pointer = sp.samples[0]
	var from := Vector2(last.x, last.y)
	for leg in path:
		var to := Vector2(float(leg[0]), float(leg[1]))
		var secs := float(leg[2])
		var t0 := Time.get_ticks_usec()
		while true:
			var k := minf(1.0, float(Time.get_ticks_usec() - t0) / 1000000.0 / maxf(secs, 0.0001))
			var p := from.lerp(to, k)
			await _feed(sp, p.x, p.y, true)
			watch.call()
			if k >= 1.0:
				break
		from = to


## Keep the finger down and still for `seconds`.
func _hold(sp: StepProvider, x: float, y: float, seconds: float) -> void:
	var t0 := Time.get_ticks_usec()
	while float(Time.get_ticks_usec() - t0) / 1000000.0 < seconds:
		await _feed(sp, x, y, true)


func _test_depth_tap_tap() -> void:
	print("\n[depth: tap-tap lifts the thing and holds it upright between taps; the jump never swings past the cap]")
	var st = load(STYLE_PATH)
	var made := await _depth_shop("tap_tap")
	var shop = made[0]
	var sp: StepProvider = made[1]
	var slot: int = shop.model().order_slot()
	var spr: Sprite2D = shop.shelf_sprite(slot)
	var c: Vector2 = shop._zones.slot_center(slot)
	await _feed(sp, c.x, c.y, false)
	await _feed(sp, c.x, c.y, true)
	await _feed(sp, c.x, c.y, false)
	_check(shop._held_slot == slot, "the first tap picks it up")
	await _idle(0.5)
	var want: float = _item_scale_of(shop).x * st.CARRY_SCALE
	_check(absf(spr.scale.x - want) < 0.01, "0.5 s later it is lifted (scale %.3f, want %.3f)" % [spr.scale.x, want])
	_check(absf(spr.rotation) < deg_to_rad(0.5), "and upright")
	await _idle(0.3)
	_check(absf(spr.scale.x - want) < 0.01 and absf(spr.rotation) < deg_to_rad(0.5), "and stays so")
	var cap := deg_to_rad(st.TILT_MAX_DEG)
	var worst := 0.0
	for k in 3:
		await _feed(sp, 0.15, 0.6, true)
		worst = maxf(worst, absf(spr.rotation))
	await _feed(sp, 0.15, 0.6, false)
	for k in 20:
		await process_frame
		worst = maxf(worst, absf(spr.rotation))
	_check(worst <= cap + 0.0001, "through the second tap it never leans past the cap (worst %.2f deg)" % rad_to_deg(worst))
	_drop_scene(shop)
	await _idle(0.6)


func _test_depth_fixtures() -> void:
	print("\n[depth: fixtures show a carried thing, frozen]")
	var st = load(STYLE_PATH)
	ViewClockCls.freeze(0.0)
	var drag := _add_fixture("shop_drag")
	await process_frame
	var slot: int = drag.model().order_slot()
	var spr: Sprite2D = drag.shelf_sprite(slot)
	var want: Vector2 = drag._item_scale() * st.CARRY_SCALE
	_check(spr.scale.is_equal_approx(want) and is_equal_approx(spr.rotation, deg_to_rad(7.0)), "shop_drag: carried size, leaning 7 degrees right")
	_check(drag.shelf_shadow(slot).z_index == 9, "shop_drag: its shadow is above the shelf, below the thing")
	await _idle(0.3)
	_check(spr.scale.is_equal_approx(want) and is_equal_approx(spr.rotation, deg_to_rad(7.0)), "shop_drag: still so 0.3 s later (frozen)")
	_drop_fixture(drag)
	var far := _add_fixture("shop_carry_far")
	await process_frame
	var fs: Sprite2D = far.shelf_sprite(far.model().order_slot())
	_check(fs.position.is_equal_approx(Vector2(0.2, 0.3) * Vector2(1920, 1080)) and is_equal_approx(fs.rotation, deg_to_rad(-8.0)), "shop_carry_far: over the strip, leaning left")
	_check(is_equal_approx(far.glow().modulate.a, st.GLOW_OVER), "shop_carry_far: the pool of light is at its brightest")
	_check(fs.z_index > far._bubble.z_index and far.shelf_shadow(far.model().order_slot()).z_index > far._bubble.z_index, "shop_carry_far: the thing and its shadow are in front of the bubble")
	_drop_fixture(far)
	ViewClockCls.unfreeze()
	await _idle(0.25)


# --- M2-4a themes and items ---------------------------------------------------
# Loaded by path so a missing file fails the tests, not the parse.
const PALETTE_PATH := "res://scripts/palette.gd"
const THEME_PICK_PATH := "res://scripts/theme_pick.gd"
const SPRITE_ART_PATH := "res://scripts/dev/sprite_art.gd"
const LISTED := ["fruit_stand", "bakery", "toy_shop", "pet_shop"]
const CORNER_ITEMS := ["apple", "bread", "teddy", "balloon", "flower", "fish", "cake", "hat"]


func _theme_scripts_exist() -> bool:
	var ok := true
	for path in [PALETTE_PATH, THEME_PICK_PATH, SPRITE_ART_PATH, "res://scripts/dev/gen_sprites.gd"]:
		var exists := ResourceLoader.exists(path)
		_check(exists, "%s exists" % path)
		ok = ok and exists
	return ok


func _test_themes_data() -> void:
	print("\n[themes: five shops, 41 things]")
	var c = _content_cls().shared()
	_check(c.source() == "files" and c.problems().is_empty(), "the files are sound")
	_check(c.item_ids().size() == 41 and c.theme_ids().size() == 5, "41 items, 5 themes")
	_check(Array(c.theme_ids(true)) == LISTED, "the four new shops are listed, in order: %s" % str(c.theme_ids(true)))
	var union := {"flower": true}
	for id in LISTED:
		_check(c.theme_items(id).size() == 10, "%s sells 10 things" % id)
		for it in c.theme_items(id):
			union[it] = true
	var all := true
	for id in c.item_ids():
		all = all and union.has(id)
	_check(all and union.size() == 41, "the four shops plus the flower are all 41 things")
	_check(Array(c.theme_items("corner_shop")) == CORNER_ITEMS, "the corner shop sells what it always did")
	_check(c.theme_ids()[0] == "corner_shop", "the corner shop is the first theme, so it is the fallback")
	_check(_content_cls().builtin().theme_ids() == PackedStringArray(["corner_shop"]), "the built-in tables are the corner shop alone")


func _test_themes_wording() -> void:
	print("\n[themes: every thing is asked for the same way]")
	var c = _content_cls().shared()
	var bad := PackedStringArray()
	var digit := RegEx.create_from_string("[0-9]")
	for id in c.item_ids():
		var order: String = c.order_text(id)
		var oops: String = c.oops_text(id)
		if order.split(" ", false).size() > 8 or LinesCls.text("order_" + id) != order \
				or LinesCls.text("oops_" + id) != oops or digit.search(order + oops) != null:
			bad.append(id)
		var vowel: bool = str(c.item(id)["name"])[0] in ["a", "e", "i", "o", "u"]
		if (c.item(id)["article"] == "an") != vowel:
			bad.append(id + " (a/an)")
	_check(bad.is_empty(), "short, in step with the data, no digits, a/an right (bad: %s)" % ", ".join(bad))


func _test_themes_manifests_and_pictures() -> void:
	print("\n[themes: every thing has one manifest row and a picture]")
	var root_dir := ProjectSettings.globalize_path("res://").path_join("../tools/").simplify_path()
	var count := {}
	for row in LinesCls.csv_rows(FileAccess.get_file_as_string(root_dir.path_join("assets.csv"))):
		count[row.get("slug", "")] = int(count.get(row.get("slug", ""), 0)) + 1
	var c = _content_cls().shared()
	var rows_ok := true
	var no_picture := PackedStringArray()
	var bad_picture := PackedStringArray()
	for id in c.item_ids():
		rows_ok = rows_ok and int(count.get("item_" + id, 0)) == 1
		var path: String = AssetLibraryCls.sprite_path("item_" + id)
		if path == "":
			no_picture.append(id)
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null or img.get_width() != img.get_height() or img.get_pixel(0, 0).a > 0.0:
			bad_picture.append(id)
	_check(rows_ok, "exactly one assets.csv row per item")
	_check(no_picture.is_empty(), "every item has a picture (missing: %s)" % ", ".join(no_picture))
	_check(bad_picture.is_empty(), "every picture is square with a clear corner (bad: %s)" % ", ".join(bad_picture))


func _test_themes_drawings() -> void:
	print("\n[sprite art: every drawing fits its box and fills it]")
	var art = load(SPRITE_ART_PATH)
	var c = _content_cls().shared()
	var ids: PackedStringArray = art.item_ids()
	_check(ids == c.item_ids(), "a drawing for each of the 41 items, in the data's order")
	_check(art.item_parts("nope").is_empty(), "an unknown item draws nothing")
	var bad := PackedStringArray()
	for id in ids:
		var parts: Array = art.item_parts(id)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in parts:
			for v in (p["pts"] if p.has("pts") else p["line"]):
				lo = lo.min(v)
				hi = hi.max(v)
			if p.has("pts") and Geometry2D.triangulate_polygon(p["pts"]).is_empty():
				bad.append("%s has a part that cannot be filled" % id)
		if parts.is_empty() or lo.x < -1.05 or lo.y < -1.05 or hi.x > 1.05 or hi.y > 1.05:
			bad.append("%s leaves its box (%s..%s)" % [id, lo, hi])
		elif maxf(hi.x - lo.x, hi.y - lo.y) < 1.5:
			bad.append("%s is too small" % id)
	_check(bad.is_empty(), "inside -1.05..1.05, at least 1.5 long, every part fillable (bad: %s)" % ", ".join(bad))


func _test_themes_colours_are_true() -> void:
	print("\n[palette: a thing called red is plainly red]")
	var pal = load(PALETTE_PATH)
	var art = load(SPRITE_ART_PATH)
	var c = _content_cls().shared()
	_check(pal.COLORS.keys() == _content_cls().COLORS, "the palette has the ten colour names the data may use")
	var ok := true
	for n in pal.COLORS:
		ok = ok and pal.nearest_name(pal.color(n)) == n
	_check(ok, "every palette colour is nearest to its own name")
	_check(pal.color("plaid") == Color.WHITE, "an unknown colour name is white")
	var bad := PackedStringArray()
	var n_colored := 0
	for id in c.item_ids():
		var want: String = c.item(id)["color"]
		if want == "":
			continue
		n_colored += 1
		# The style guide asks for exactly the palette colour, which is stricter than "nearest".
		var main: Color = art.main_color(id)
		if pal.nearest_name(main) != want or not main.is_equal_approx(pal.color(want)):
			bad.append("%s is %s, not %s" % [id, main.to_html(false), want])
	_check(n_colored == 25 and bad.is_empty(), "%d named colours are the pictures' main colours (bad: %s)" % [n_colored, ", ".join(bad)])


func _test_theme_pick() -> void:
	print("\n[theme pick: which shop opens]")
	var tp = load(THEME_PICK_PATH)
	var listed := PackedStringArray(LISTED)
	var known := PackedStringArray(["corner_shop"] + LISTED)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_check(tp.next(listed, known, "bakery", "bakery", rng) == "bakery", "a named shop always opens, even twice running")
	_check(tp.next(listed, known, "corner_shop", "", rng) == "corner_shop", "an unlisted shop can be asked for")
	for knob in ["any", "nonsense"]:
		var seen := {}
		var last := ""
		var repeats := 0
		for i in 200:
			var got: String = tp.next(listed, known, knob, last, rng)
			if got == last:
				repeats += 1
			seen[got] = true
			last = got
		var all := seen.size() == 4
		for id in LISTED:
			all = all and seen.has(id)
		_check(all and repeats == 0, "\"%s\": all four shops come up over 200 days, never the same twice running" % knob)
	_check(tp.next(PackedStringArray(["bakery"]), known, "any", "bakery", rng) == "bakery", "one listed shop: that one")
	_check(tp.next(PackedStringArray(), known, "any", "", rng) == "corner_shop", "none listed: the corner shop")


func _test_themes_shelf() -> void:
	print("\n[themes: the fruit stand's shelf]")
	var c = _content_cls().shared()
	var fruit: PackedStringArray = c.theme_items("fruit_stand")
	var ok := true
	for s in range(1, 11):
		var m = ShopModelCls.new(GameConfigCls.new(), s, c, "fruit_stand")
		m.start()
		while not m.is_closing():
			var distinct := {}
			for id in m.shelf:
				distinct[id] = true
				ok = ok and fruit.has(id)
			ok = ok and distinct.size() == 6 and m.shelf.has(m.order_item())
			m.deliver(m.order_slot())
	_check(ok, "seeds 1..10, whole sessions: six different fruit-stand things, the order always among them")


func _test_themes_shop_scene() -> void:
	print("\n[themes: the shop scene opens the shop it is told to]")
	SessionState.theme_id = ""
	var c = _content_cls().shared()
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	shop.set_provider_override(ReplayProviderCls.new())
	shop.set_theme_override("bakery")
	get_root().add_child(shop)
	await process_frame
	var ok: bool = shop.session().theme_id() == "bakery"
	for i in shop.model().items_on_shelf:
		var id: String = shop.shelf_sprite(i).texture.resource_path.get_file().get_basename().trim_prefix("item_")
		ok = ok and c.theme_items("bakery").has(id)
	_check(ok, "the bakery's shelf shows only bakery things")
	_drop_scene(shop)
	for want in ["", "toy_shop"]:
		SessionState.theme_id = want
		var s2 = load("res://scenes/shop.tscn").instantiate()
		s2.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
		s2.set_provider_override(ReplayProviderCls.new())
		get_root().add_child(s2)
		await process_frame
		_check(s2.session().theme_id() == ("corner_shop" if want == "" else want), "no override, SessionState '%s' → %s" % [want, s2.session().theme_id()])
		_drop_scene(s2)


func _test_themes_title_to_shop() -> void:
	print("\n[themes: the title picks the shop]")
	for knob in ["pet_shop", "any"]:
		SessionState.theme_id = "bakery"
		var title = load("res://scenes/title.tscn").instantiate()
		title._no_scene_change = true
		title.set_config_override(GameConfigCls.new().set_overrides({"theme": knob}))
		# pet_shop: its one button, in the middle; any: the single target, a tap anywhere.
		title.set_provider_override(_replay_of([_pt(0.5, 0.6, false), _pt(0.5, 0.6, true)]))
		get_root().add_child(title)
		await process_frame
		await process_frame
		await _await_shop_opens(title)
		var got := SessionState.theme_id
		_check(title.requested_scene == "res://scenes/shop.tscn", "theme %s: a tap starts the shop" % knob)
		_check(got == "pet_shop" if knob == "pet_shop" else (got in LISTED and got != "bakery"), "theme %s after the bakery → %s" % [knob, got])
		_drop_scene(title)
	_check(SessionState.theme_id == "", "the test leaves no shop behind")


func _test_themes_knobs_and_flags() -> void:
	print("\n[themes: knob and flag]")
	_check(DevArgsCls.parse(PackedStringArray(["--theme=toy_shop"])) == {"theme": "toy_shop"}, "--theme=toy_shop")
	_check(DevArgsCls.parse(PackedStringArray(["--theme="])).is_empty(), "an empty --theme is ignored")
	_check(GameConfigCls.new().theme == "choose", "the theme knob defaults to choose (M2-4b)")
	_check(GameConfigCls.new().load_from("res://config.cfg").theme == "choose", "config.cfg says choose")
	_check(GameConfigCls.new().set_overrides({"theme": " Bakery "}).theme == "bakery", "the knob forgives capitals and spaces")


func _test_themes_fixtures() -> void:
	print("\n[themes: a fixture per shop]")
	SessionState.theme_id = "pet_shop"   # a fixture must not depend on what was played before
	var old := _add_fixture("shop_order")
	await process_frame
	_check(old.session().theme_id() == "corner_shop", "the older fixtures keep the corner shop")
	_drop_fixture(old)
	SessionState.theme_id = ""
	var shelves := {}
	for n in ["shop_fruit_stand", "shop_bakery", "shop_toy_shop", "shop_pet_shop", "shop_fruit_stand_b"]:
		var shop := _add_fixture(n)
		await process_frame
		var want: String = n.trim_prefix("shop_").trim_suffix("_b")
		_check(shop.session().theme_id() == want and shop.model().items_on_shelf == 8, "%s: eight things from %s" % [n, want])
		shelves[n] = ",".join(shop.model().shelf)
		_drop_fixture(shop)
	_check(shelves["shop_fruit_stand"] != shelves["shop_fruit_stand_b"], "another seed, another shelf")
	await create_timer(0.25).timeout


# ===================== M2-4b: pick a shop; each shop looks like itself =========

func _chooser_title(cfg: Dictionary, points: Array) -> Node:
	var title = load("res://scenes/title.tscn").instantiate()
	title._no_scene_change = true
	title.set_config_override(GameConfigCls.new().set_overrides(cfg))
	var fake := FakeSpeech.new()
	fake.is_available = false   # like the cloud: no voice, every line ends at once
	title.set_speech_override(fake)
	title.set_provider_override(_replay_of(points))
	get_root().add_child(title)
	return title


func _log_slugs(title: Node) -> Array:
	return title.audio().spoken_log().map(func(e): return e["slug"])


func _test_chooser_button_rects() -> void:
	print("\n[chooser: the shop buttons]")
	var tp = load(THEME_PICK_PATH)
	var ok := true
	for n in range(1, 7):
		var rects: Array = tp.button_rects(n)
		if rects.size() != n:
			ok = false
			print("    %d buttons asked, %d made" % [n, rects.size()])
		for i in rects.size():
			var r: Rect2 = rects[i]
			if r.size.x < 0.22 or r.size.y < 0.22:
				ok = false
				print("    n=%d button %d too small: %s" % [n, i, r])
			if r.position.x < 0.04 or r.end.x > 0.96 or r.position.y < 0.15 or r.end.y > 0.96:
				ok = false
				print("    n=%d button %d too near an edge: %s" % [n, i, r])
			if r.has_point(Vector2(0.95, 0.04)):
				ok = false
			for j in range(i + 1, rects.size()):
				if r.intersects(rects[j]):
					ok = false
					print("    n=%d buttons %d and %d overlap" % [n, i, j])
			if tp.button_at(rects, r.get_center()) != i:
				ok = false
		if tp.button_at(rects, Vector2(0.5, 0.02)) != -1:
			ok = false
	_check(ok, "1..6 buttons: big, apart, clear of the edges and the grown-up corner; each centre finds its button")
	_check(tp.button_rects(0).size() == 1 and tp.button_rects(9).size() == 6, "0 is clamped to 1 and 9 to 6")


func _test_chooser_shown_themes() -> void:
	print("\n[chooser: which shops get a button]")
	var tp = load(THEME_PICK_PATH)
	var listed := PackedStringArray(LISTED)
	var known := PackedStringArray(["corner_shop"] + LISTED)
	_check(Array(tp.shown_themes(listed, "choose", known)) == LISTED, "choose → the four listed shops, in order")
	_check(Array(tp.shown_themes(listed, "bakery", known)) == ["bakery"], "bakery → the bakery alone")
	_check(Array(tp.shown_themes(listed, "corner_shop", known)) == ["corner_shop"], "an unlisted shop can be asked for")
	_check(tp.shown_themes(listed, "any", known).is_empty(), "any → no buttons (the single start target)")
	_check(Array(tp.shown_themes(listed, "nonsense", known)) == LISTED, "nonsense → the four")


func _test_chooser_title_speaks_and_chooses() -> void:
	print("\n[chooser: she touches a shop, it is named and it opens]")
	SessionState.theme_id = ""
	var rects: Array = load(THEME_PICK_PATH).button_rects(4)
	var c: Vector2 = (rects[2] as Rect2).get_center()
	var title := _chooser_title({}, [_pt(0.5, 0.02, false)])
	await process_frame
	_check(_log_slugs(title) == ["title_pick"], "arriving, the start screen says title_pick (log %s)" % str(_log_slugs(title)))
	var shown: PackedStringArray = title.shown_themes()
	_check(Array(shown) == LISTED, "four shops are shown")
	title.set_provider_override(null)
	InputHubCls.install(self, _replay_of([_pt(c.x, c.y, false), _pt(c.x, c.y, true)]))
	title._hub = InputHubCls.ensure(self)
	await process_frame
	await process_frame
	await process_frame
	_check(SessionState.theme_id == shown[2], "the third button chose %s (got '%s')" % [shown[2], SessionState.theme_id])
	var log := _log_slugs(title)
	_check(not log.is_empty() and log[-1] == "theme_" + shown[2], "and named it (log %s)" % str(log))
	_check(title.requested_scene == "", "the shop does not open before 0.6 s")
	await _await_shop_opens(title)
	_check(title.requested_scene == "res://scenes/shop.tscn", "after the line ends and 0.6 s, the shop opens")
	_drop_scene(title)


func _test_chooser_title_off_buttons() -> void:
	print("\n[chooser: a touch between the shops, or in the grown-up corner, chooses nothing]")
	SessionState.theme_id = ""
	var title := _chooser_title({}, [_pt(0.5, 0.02, false), _pt(0.5, 0.02, true), _pt(0.5, 0.02, false)])
	for i in 4:
		await process_frame
	_check(SessionState.theme_id == "" and title.requested_scene == "", "a tap at the top: nothing chosen")
	_check(_log_slugs(title) == ["title_pick"], "and nothing said (log %s)" % str(_log_slugs(title)))
	_drop_scene(title)
	var t2 := _chooser_title({}, [_pt(0.95, 0.04, false), _pt(0.95, 0.04, true), _pt(0.95, 0.04, true), _pt(0.95, 0.04, true)])
	for i in 5:
		await process_frame
	_check(SessionState.theme_id == "" and t2.requested_scene == "", "a press held in the grown-up corner chooses nothing")
	_drop_scene(t2)


func _test_chooser_title_locks() -> void:
	print("\n[chooser: two quick taps on two shops choose only the first]")
	SessionState.theme_id = ""
	var rects: Array = load(THEME_PICK_PATH).button_rects(4)
	var a: Vector2 = (rects[0] as Rect2).get_center()
	var b: Vector2 = (rects[3] as Rect2).get_center()
	var title := _chooser_title({}, [_pt(a.x, a.y, false), _pt(a.x, a.y, true), _pt(a.x, a.y, false), _pt(b.x, b.y, true), _pt(b.x, b.y, false)])
	for i in 6:
		await process_frame
	var shown: PackedStringArray = title.shown_themes()
	_check(SessionState.theme_id == shown[0], "the first shop stays chosen (got '%s')" % SessionState.theme_id)
	_check(not _log_slugs(title).has("theme_" + shown[3]), "the second is never named")
	_drop_scene(title)


func _test_chooser_title_quiet_repeats() -> void:
	print("\n[chooser: after a quiet spell the invitation is said again, never stacked]")
	SessionState.theme_id = ""
	var title := _chooser_title({"idle_repeat_seconds": 5}, [_pt(0.5, 0.02, false)])
	await process_frame
	await process_frame   # the first line ends (no voice)
	title.set_process(false)
	var count := func() -> int: return _log_slugs(title).count("title_pick")
	for i in 52:
		title._process(0.1)
	_check(count.call() == 2, "5 quiet seconds: title_pick said twice (%d)" % count.call())
	# The voice is still saying it (nothing has ended it): another quiet spell does not stack it.
	var fake := FakeSpeech.new()
	title.audio().set_speech_backend(fake)
	title.audio().stop_speech()
	title._process(5.1)   # one more spell: said, and still being said
	var after_one: int = count.call()
	title._process(5.1)
	_check(title.audio().is_speaking() and count.call() == after_one, "while it is still being said, a second spell adds nothing (%d → %d)" % [after_one, count.call()])
	title.set_process(true)
	_drop_scene(title)


func _test_chooser_title_any() -> void:
	print("\n[chooser: theme any keeps the single start target]")
	SessionState.theme_id = ""
	var title := _chooser_title({"theme": "any"}, [_pt(0.5, 0.6, false), _pt(0.5, 0.6, true)])
	await process_frame
	await process_frame
	_check(title.buttons().is_empty() and title.shown_themes().is_empty(), "no shop buttons")
	_check(title.requested_scene == "res://scenes/shop.tscn" and SessionState.theme_id in LISTED, "a tap starts a listed shop (%s)" % SessionState.theme_id)
	_drop_scene(title)


func _test_chooser_zones_rows() -> void:
	print("\n[zones: shelf rows and span]")
	var ok := true
	for case in [[6, 2], [3, 1], [8, 2]]:
		var z = ZonesCls.new(case[0], 0.22, 0.33)
		var ys: PackedFloat32Array = z.row_ys()
		ok = ok and ys.size() == case[1]
		for i in range(1, ys.size()):
			ok = ok and ys[i] > ys[i - 1]
	_check(ok, "6 items → 2 rows, 3 → 1, 8 → 2, top to bottom")
	var z2 = ZonesCls.new(6, 0.22, 0.33)
	_check(z2.shelf_span().x > z2.drop_zone_size and z2.shelf_span().y <= 1.0, "the shelf starts right of the customer strip")


func _test_chooser_shelf_boards() -> void:
	print("\n[shelf boards: under every row, clear of the customer]")
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	shop.set_provider_override(ReplayProviderCls.new())
	shop.set_model_seed(SEED)
	get_root().add_child(shop)
	await process_frame
	var boards = shop.shelf_boards()
	var rects: Array = boards.board_rects() if boards != null else []
	_check(rects.size() == 3, "6 items: two shelves and the counter (%d)" % rects.size())
	var z = shop._zones
	var strip: float = z.drop_zone_size * 1920.0
	var left_ok := true
	for r in rects:
		left_ok = left_ok and (r as Rect2).position.x > strip
	_check(left_ok, "every board and the counter start right of the customer strip")
	var under := true
	for i in z.slot_count:
		var c: Vector2 = z.slot_center(i) * Vector2(1920, 1080)
		var found := false
		for k in rects.size() - 1:
			var r: Rect2 = rects[k]
			var below := r.position.y - c.y
			found = found or (below >= 80.0 and below <= 120.0 and c.x >= r.position.x and c.x <= r.end.x)
		under = under and found
	_check(under, "every slot centre has a board 80 to 120 px below it")
	_drop_scene(shop)


func _test_chooser_data_and_lines() -> void:
	print("\n[chooser: data and spoken lines]")
	var c = _content_cls().shared()
	var ok := true
	for id in c.theme_ids():
		var icons: PackedStringArray = c.theme_icons(id)
		ok = ok and icons.size() == 3
		for it in icons:
			ok = ok and c.theme_items(id).has(it)
	_check(ok and c.problems().is_empty(), "every shop has three icons from its own things")
	var lines_ok := true
	for id in c.theme_ids():
		lines_ok = lines_ok and LinesCls.text("theme_" + id) == c.theme_text(id)
	_check(lines_ok, "theme_<id> says the shop's name for all five")
	_check(c.theme_text("bakery") == "The bakery!", "\"The bakery!\"")
	_check(LinesCls.text("title_pick") == "Let's open a shop!", "title_pick exists")
	var t := _sound_tables()
	t["themes"][0]["icon_items"] = ["apple", "bread"]
	_check(_content_cls().from_tables(t["items"], t["customers"], t["themes"]).problems().size() == 1, "two icons is a problem")
	t = _sound_tables()
	t["themes"][0]["icon_items"] = ["apple", "bread", "rocket"]
	_check(_content_cls().from_tables(t["items"], t["customers"], t["themes"]).problems().size() == 1, "an icon the shop does not sell is a problem")


func _test_chooser_backgrounds() -> void:
	print("\n[chooser: each shop's background, with a fallback]")
	_check(AssetLibraryCls.has_background("shop_bakery") and not AssetLibraryCls.has_background("nope"), "has_background finds shop_bakery, not nope")
	_check(AssetLibraryCls.has_sprite("item_apple") and not AssetLibraryCls.has_sprite("theme_nope"), "has_sprite")
	var c = _content_cls().shared()
	var ok := true
	for id in c.theme_ids():
		ok = ok and AssetLibraryCls.has_background(str(c.theme(id)["background"]))
	_check(ok, "every shop's background file is there")
	var t := _sound_tables()
	t["themes"][0]["background"] = "nope"
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	shop.set_provider_override(ReplayProviderCls.new())
	var saved = _content_cls()._shared
	_content_cls()._shared = _content_cls().from_tables(t["items"], t["customers"], t["themes"])
	get_root().add_child(shop)
	await process_frame
	_check(shop.is_node_ready() and shop._background_slug() == "shop", "a shop whose background is missing still builds, on the corner shop's wall")
	_drop_scene(shop)
	_content_cls()._shared = saved
	var bshop = load("res://scenes/shop.tscn").instantiate()
	bshop.set_config_override(_plain_shop_config())   # M3-2: the plain serving loop
	bshop.set_provider_override(ReplayProviderCls.new())
	bshop.set_theme_override("bakery")
	get_root().add_child(bshop)
	await process_frame
	_check(bshop._background_slug() == "shop_bakery", "the bakery opens on its own wall")
	_drop_scene(bshop)
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/backgrounds/shop.png"))
	_check(img != null and img.get_size() == Vector2i(1920, 1080), "shop.png is 1920x1080")


func _test_chooser_config() -> void:
	print("\n[chooser: knobs]")
	_check(GameConfigCls.new().theme == "choose" and is_equal_approx(GameConfigCls.new().idle_repeat_seconds, 8.0), "theme choose, idle_repeat_seconds 8")
	_check(is_equal_approx(GameConfigCls.new().load_from("res://config.cfg").idle_repeat_seconds, 8.0), "config.cfg says 8")
	_check(is_equal_approx(GameConfigCls.new().set_overrides({"idle_repeat_seconds": 1}).idle_repeat_seconds, 3.0)
		and is_equal_approx(GameConfigCls.new().set_overrides({"idle_repeat_seconds": 99}).idle_repeat_seconds, 60.0), "clamped to 3..60")


func _test_chooser_bot_observe() -> void:
	print("\n[chooser: what the bot sees]")
	var title := _chooser_title({}, [_pt(0.5, 0.02, false)])
	await process_frame
	var o: Dictionary = title.bot_observe()
	var r0: Rect2 = load(THEME_PICK_PATH).button_rects(4)[0]
	_check(r0.has_point(o.get("start_at", Vector2(-1, -1))) and o.get("themes", []).size() == 4, "start_at is inside button 0; four themes")
	_drop_scene(title)
	var t2 := _chooser_title({"theme": "pet_shop"}, [_pt(0.5, 0.02, false)])
	await process_frame
	var o2: Dictionary = t2.bot_observe()
	var th: Array = o2.get("themes", [])
	_check(th.size() == 1 and th[0]["id"] == "pet_shop", "with theme pet_shop the only entry is pet_shop")
	_drop_scene(t2)


func _test_chooser_fixtures() -> void:
	print("\n[chooser: fixtures]")
	ViewClockCls.freeze(0.0)
	var t := _add_fixture("title")
	await process_frame
	_check(t.buttons().size() == 4, "title: four cards")
	_drop_fixture(t)
	var ch := _add_fixture("title_chosen")
	await process_frame
	var bs: Array = ch.buttons()
	_check(bs.size() == 4 and bs[2].scale.is_equal_approx(Vector2.ONE * 1.15) and is_equal_approx(bs[0].modulate.a, 0.4), "title_chosen: the third card is big, the others faded")
	_check(SessionState.theme_id == "" and ch.requested_scene == "", "title_chosen chooses nothing for real")
	_drop_fixture(ch)
	var one := _add_fixture("title_one")
	await process_frame
	_check(Array(one.shown_themes()) == ["bakery"], "title_one: the bakery alone")
	_drop_fixture(one)
	var any := _add_fixture("title_any")
	await process_frame
	_check(any.buttons().is_empty(), "title_any: the single start target")
	_drop_fixture(any)
	ViewClockCls.unfreeze()
	await create_timer(0.25).timeout


# ---------------------------------------------------------- M2-5 customers ---
# docs/specs/M2-5.md. The golden-file test (M2-2 test 8) is spec test 3: it runs
# above, untouched.

func _test_customers_data() -> void:
	print("\n[customers: ten of them in the data]")
	var c = _content_cls().from_dir("res://data/")
	var ids: PackedInt32Array = c.customer_ids()
	_check(ids == PackedInt32Array([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]), "ids 1..10 (got %s)" % str(ids))
	var pitches := {}
	var slugs_ok := true
	var moves_ok := true
	var in_range := true
	for id in ids:
		var cu: Dictionary = c.customer(id)
		slugs_ok = slugs_ok and cu.get("slug") == "customer_%d" % id
		moves_ok = moves_ok and str(cu.get("move", "")) in CustomerMoves.KINDS
		var p := float(cu.get("tts_pitch", 0.0))
		in_range = in_range and p >= 0.5 and p <= 2.0
		pitches[p] = true
	_check(slugs_ok, "slugs are customer_<id>")
	_check(pitches.size() == 10 and in_range, "ten different pitches inside 0.5..2.0")
	_check(moves_ok, "every move is one of %s" % str(CustomerMoves.KINDS))
	var every := true
	for tid in c.theme_ids():
		every = every and c.theme_customers(tid) == ids
	_check(every, "every theme lists all ten")
	_check(c.problems().is_empty(), "no problems: %s" % ", ".join(c.problems()))
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/customers.json"))
	var keys_ok := raw is Array
	if keys_ok:
		for row in raw:
			var k: Array = (row as Dictionary).keys()
			k.sort()
			keys_ok = keys_ok and k == ["id", "move", "name", "slug", "subject", "tts_pitch"]
	_check(keys_ok, "each row has exactly id, slug, name, tts_pitch, move, subject")
	var x: Dictionary = _sound_tables()
	x["customers"][0]["move"] = "cartwheel"
	var bad = _content_cls().from_tables(x["items"], x["customers"], x["themes"])
	var p: PackedStringArray = bad.problems()
	_check(p.size() == 1 and p[0].find("move \"cartwheel\"") >= 0, "a move that is not a kind is a problem (got %s)" % " | ".join(p))
	x = _sound_tables()
	x["customers"][0].erase("move")
	p = _content_cls().from_tables(x["items"], x["customers"], x["themes"]).problems()
	_check(p.size() == 1 and p[0].find("move") >= 0, "a row without a move is a problem (got %s)" % " | ".join(p))


func _queue_run(ids: PackedInt32Array, seed_val: int, n: int) -> Array:
	var q := CustomerQueue.new(ids, seed_val)
	var out := [q.current()]
	for i in n - 1:
		out.append(q.advance())
	return out


func _test_customers_queue() -> void:
	print("\n[customers: a shuffled bag, never the same one twice running]")
	var ten := PackedInt32Array([1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
	var a := _queue_run(ten, 5, 60)
	var neighbours := true
	for i in range(1, a.size()):
		neighbours = neighbours and a[i] != a[i - 1]
	_check(neighbours, "no two neighbours are equal")
	var bags := true
	for b in 6:
		var part: Array = a.slice(b * 10, b * 10 + 10)
		part.sort()
		bags = bags and part == Array(ten)
	_check(bags, "every ten in a row is each customer once")
	_check(_queue_run(ten, 5, 60) == a, "the same seed gives the same sixty")
	_check(_queue_run(ten, 6, 60) != a, "seed 6 gives a different sixty")
	var one := _queue_run(PackedInt32Array([4]), 3, 8)
	_check(one == [4, 4, 4, 4, 4, 4, 4, 4], "one customer: always that one")
	_check(CustomerQueue.new(PackedInt32Array(), 3).current() == 1, "an empty list behaves as [1]")
	var q := CustomerQueue.new(ten, 5)
	q.set_current(7)
	_check(q.current() == 7, "set_current(7) puts customer 7 at the counter")
	q.set_current(42)
	_check(q.current() == 7, "an id outside the list changes nothing")


func _test_customers_model() -> void:
	print("\n[customers: the model's customer is steady through a turn]")
	var cfg = GameConfigCls.new()
	var m = ShopModelCls.new(cfg, SEED, _content_cls().shared(), "fruit_stand")
	var before_start: int = m.customer_id()
	m.start()
	_check(before_start >= 1 and m.customer_id() == before_start, "customer_id() answers before start(), and start() keeps it")
	var first: int = m.customer_id()
	var wrong: int = (m.order_slot() + 1) % m.items_on_shelf
	m.deliver(wrong)
	m.deliver(wrong)
	_check(m.customer_id() == first, "wrong deliveries do not change who is asking")
	m.deliver(m.order_slot())
	_check(m.customer_id() != first, "a correct one brings someone else")
	m.set_customer(9)
	_check(m.customer_id() == 9, "set_customer(9) for fixtures")


func _test_customers_moves() -> void:
	print("\n[customers: the happy moves are small and end at rest]")
	var ok_rest := true
	var ok_range := true
	for kind in CustomerMoves.KINDS:
		for t in [0.0, 1.0]:
			var r: Dictionary = CustomerMoves.pose(kind, t)
			ok_rest = ok_rest and (r["offset"] as Vector2).length() < 0.001 and absf(r["rotation"]) < 0.001 and ((r["scale"] as Vector2) - Vector2.ONE).length() < 0.001
		for i in 21:
			var p: Dictionary = CustomerMoves.pose(kind, i * 0.05)
			var o: Vector2 = p["offset"]
			var sc: Vector2 = p["scale"]
			var fine: bool = absf(o.x) <= 10.0 and o.y >= -80.0 and o.y <= 0.0 and absf(p["rotation"]) <= 0.2 and sc.y >= 0.8 and sc.y <= 1.2 and absf(sc.x) <= 1.0001
			if not fine:
				print("    %s at %.2f: %s" % [kind, i * 0.05, str(p)])
			ok_range = ok_range and fine
	_check(ok_rest, "every kind is at rest at t = 0 and t = 1")
	_check(ok_range, "every kind stays small: offsets, turn and stretch inside the limits")
	var same := true
	for i in 21:
		same = same and CustomerMoves.pose("moonwalk", i * 0.05) == CustomerMoves.pose("hop", i * 0.05)
	_check(same, "an unknown kind is a hop")
	var g_ok := true
	for i in 41:
		g_ok = g_ok and absf(CustomerMoves.giggle(i * 0.025)["rotation"]) <= 0.06
	var g0: Dictionary = CustomerMoves.giggle(0.0)
	var g1: Dictionary = CustomerMoves.giggle(1.0)
	_check(g_ok and absf(g0["rotation"]) < 0.001 and absf(g1["rotation"]) < 0.001, "the giggle is under 0.06 rad and at rest at both ends")
	_check(is_equal_approx(CustomerMoves.SECONDS, 0.6), "a move lasts 0.6 s")


func _test_customers_drawings() -> void:
	print("\n[customers: ten drawings, inside the file, all different]")
	var art = load(SPRITE_ART_PATH)
	_check(art.customer_ids() == PackedInt32Array([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]), "customer_ids() is 1..10")
	var inside := PackedStringArray()
	var tall := PackedStringArray()
	var tops := {}
	for id in art.customer_ids():
		var parts: Array = art.customer_parts(id)
		if parts.is_empty():
			inside.append("%d empty" % id)
			continue
		var r := Rect2()
		var first := true
		for p in parts:
			var pts: PackedVector2Array = p["pts"] if p.has("pts") else p["line"]
			var grow: float = 0.0 if p.has("pts") else float(p["w"]) * 0.5
			for v in pts:
				var box := Rect2(v - Vector2(grow, grow), Vector2(grow, grow) * 2.0)
				r = box if first else r.merge(box)
				first = false
		if r.position.x < -0.88 - 0.0001 or r.end.x > 0.88 + 0.0001 or r.position.y < -2.50 - 0.0001 or r.end.y > 0.03 + 0.0001:
			inside.append("%d spans %s" % [id, str(r)])
		if r.position.y > -2.30:
			tall.append("%d tops at %.2f" % [id, r.position.y])
		# The three largest colours, as a set.
		var areas: Dictionary = art.colour_areas(parts)
		var cols: Array = areas.keys()
		cols.sort_custom(func(a, b): return areas[a] > areas[b])
		var three: Array = cols.slice(0, 3).map(func(c): return (c as Color).to_html())
		three.sort()
		tops[id] = three
	_check(inside.is_empty(), "every part lies within x ±0.88, y -2.50..0.03 (%s)" % ", ".join(inside))
	_check(tall.is_empty(), "everyone reaches y -2.30 or higher (%s)" % ", ".join(tall))
	var clash := PackedStringArray()
	var ids: Array = tops.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if tops[ids[i]] == tops[ids[j]]:
				clash.append("%d=%d" % [ids[i], ids[j]])
	_check(tops.size() == 10 and clash.is_empty(), "no two share their three largest colours (%s)" % ", ".join(clash))
	_check(art.customer_parts(99) == art.customer_parts(1), "an unknown id draws customer 1")


func _test_customers_gen_args() -> void:
	print("\n[customers: the painter's flags]")
	var o: Dictionary = load("res://scripts/dev/gen_sprites.gd").parse(PackedStringArray(["--customers", "--only=3,7", "--force"]))
	_check(o["customers"] == true and o["only"] == PackedStringArray(["3", "7"]) and o["force"] == true and o["out"] == "res://assets/sprites",
		"--customers --only=3,7 --force (got %s)" % str(o))


func _test_customers_pictures() -> void:
	print("\n[customers: a whole picture for each]")
	var bad := PackedStringArray()
	for id in range(1, 11):
		var tex: Texture2D = AssetLibraryCls.texture("customer_%d" % id)
		if tex == null:
			bad.append("%d missing" % id)
			continue
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		if img.get_size() != Vector2i(300, 420):
			bad.append("%d is %s" % [id, str(img.get_size())])
			continue
		var edge := false
		for y in img.get_height():
			edge = edge or img.get_pixel(0, y).a > 0.0 or img.get_pixel(img.get_width() - 1, y).a > 0.0
		var top := false
		for y in 40:
			for x in img.get_width():
				top = top or img.get_pixel(x, y).a > 0.5
		var bottom := false
		for x in img.get_width():
			bottom = bottom or img.get_pixel(x, img.get_height() - 1).a > 0.5
		if edge:
			bad.append("%d touches a side" % id)
		if not top:
			bad.append("%d does not fill its top" % id)
		if bottom:
			bad.append("%d is cut at the bottom" % id)
	_check(bad.is_empty(), "customer_1..10: 300x420, nothing cut off, filling the file (%s)" % ", ".join(bad))
	var csv := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/assets.csv").simplify_path())
	var rows := true
	for id in range(1, 11):
		rows = rows and csv.find("customer_%d," % id) >= 0
	_check(rows, "tools/assets.csv has a row for each")
	var sync = load("res://scripts/dev/sync_manifests.gd")
	var voice := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/voice_lines.csv"))
	var m: Dictionary = sync.missing_rows(_content_cls().from_dir("res://data/"), csv, voice)
	var none := true
	for k in m:
		none = none and (m[k] as Array).is_empty()
	_check(none, "nothing is missing from the manifests (%s)" % str(m))


func _test_customers_pitches_in_shop() -> void:
	print("\n[customers: each speaks at their own pitch]")
	var made := await _depth_shop()
	var shop = made[0]
	var c = _content_cls().shared()
	var ok := true
	for id in range(1, 11):
		ok = ok and is_equal_approx(ShopAudioCls.tts_pitch_for(id), float(c.customer(id)["tts_pitch"]))
	_check(ok, "tts_pitch_for(1..10) is the data pitch once the shop is ready")
	_drop_scene(shop)
	await _idle(0.25)


func _test_customers_hand_over() -> void:
	print("\n[customers: a served customer moves, slides out, and the next slides in]")
	var made := await _depth_shop()
	var shop = made[0]
	var cust: Sprite2D = shop._customer
	var rest_scale: Vector2 = cust.scale
	var first: int = shop.model().customer_id()
	shop._on_item_released(shop.model().order_slot(), 0)
	var min_x := 1e9
	var alpha_at_min := 1.0
	var shadow_follows := true
	var waited := 0.0
	while shop._busy and waited < 3.0:
		await process_frame
		waited += get_root().get_process_delta_time()
		shop._animate_depth(0.0)
		if absf(shop.customer_shadow().position.x - cust.position.x) > 0.5:
			shadow_follows = false
		if cust.position.x < min_x:
			min_x = cust.position.x
			alpha_at_min = cust.modulate.a
	var next: int = shop.model().customer_id()
	_check(not shop._busy, "the hand-over ends (%.2f s)" % waited)
	_check(next != first and cust.texture == AssetLibraryCls.texture("customer_%d" % next), "the new customer wears their own face (%d after %d)" % [next, first])
	_check(cust.position.distance_to(shop._stand_pos()) < 0.5 and absf(cust.rotation) < 0.001 and cust.scale.is_equal_approx(rest_scale) and is_equal_approx(cust.modulate.a, 1.0),
		"she stands at rest on her spot")
	shop._animate_depth(0.0)
	_check(absf(shop.customer_shadow().position.x - cust.position.x) <= 0.5, "her shadow is under her")
	_check(min_x < shop.SLIDE_OFF_X + 60.0, "the one served slid off to the left (min x %.0f)" % min_x)
	_check(shadow_follows, "the shadow went with her on every frame")
	_check(alpha_at_min < 0.2, "and she faded as she went (alpha %.2f)" % alpha_at_min)
	_drop_scene(shop)
	await _idle(0.25)


func _test_customers_stand_on_the_floor() -> void:
	print("\n[customers: any picture stands on its bottom edge]")
	var made := await _depth_shop()
	var shop = made[0]
	var cust: Sprite2D = shop._customer
	var ok := true
	for size in [Vector2i(300, 420), Vector2i(150, 210)]:
		var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		shop._show_customer(ImageTexture.create_from_image(img))
		var bottom: float = cust.position.y + (cust.offset.y + size.y * 0.5) * cust.scale.y
		if absf(bottom - shop._stand_pos().y) > 0.5:
			ok = false
			print("    %s: bottom at %.1f, floor at %.1f" % [str(size), bottom, shop._stand_pos().y])
	_check(ok, "300x420 and 150x210 both stand at _stand_pos()")
	_drop_scene(shop)
	await _idle(0.25)


func _test_customers_last_one_stays() -> void:
	print("\n[customers: the last customer moves and stays]")
	var made := await _depth_shop("drag", {"rounds_per_session": 3})
	var shop = made[0]
	SessionState.last_till = 0
	for i in 3:
		var waited := 0.0
		while shop._busy and waited < 3.0:
			await process_frame
			waited += get_root().get_process_delta_time()
		shop._on_item_released(shop.model().order_slot(), 0)
	await _idle(0.45)
	_check(SessionState.last_till == 3, "last_till is 3 as soon as the item lands")
	await _idle(1.5)
	_check(shop._customer.position.distance_to(shop._stand_pos()) < 1.0 and is_equal_approx(shop._customer.modulate.a, 1.0), "she has not slid away 1.5 s later")
	_drop_scene(shop)
	await _idle(0.25)


func _test_customers_giggle() -> void:
	print("\n[customers: a wrong thing gets a giggle, nothing else]")
	var made := await _depth_shop()
	var shop = made[0]
	var cust: Sprite2D = shop._customer
	var who: int = shop.model().customer_id()
	var tex: Texture2D = cust.texture
	var rest_scale: Vector2 = cust.scale
	var wrong: int = (shop.model().order_slot() + 1) % shop.model().items_on_shelf
	shop._on_item_released(wrong, 0)
	await _idle(0.1)
	var turned := absf(cust.rotation) > 0.0
	await _idle(0.4)
	_check(turned, "she shakes a little")
	_check(shop.model().customer_id() == who and cust.texture == tex, "the same customer is still asking")
	_check(cust.position.distance_to(shop._stand_pos()) < 0.5 and absf(cust.rotation) < 0.001 and cust.scale.is_equal_approx(rest_scale), "and is back at rest within 0.5 s")
	_drop_scene(shop)
	await _idle(0.25)


func _test_customers_fixtures() -> void:
	print("\n[customers: the fixtures]")
	ViewClockCls.freeze(0.0)
	for id in [6, 9]:
		var f := _add_fixture("shop_customer_%d" % id)
		await process_frame
		_check(f.model().customer_id() == id and f._customer.texture == AssetLibraryCls.texture("customer_%d" % id), "shop_customer_%d: customer %d at the counter" % [id, id])
		_drop_fixture(f)
	var st := _add_fixture("shop_move_stretch")
	await process_frame
	_check(st.model().customer_id() == 7 and st._customer.scale.y > st._customer_base.y * 1.1, "shop_move_stretch: the cat at the top of her stretch")
	_drop_fixture(st)
	var hop := _add_fixture("shop_move_hop")
	await process_frame
	_check(hop.model().customer_id() == 1 and hop._customer.position.y < hop._stand_pos().y - 50.0, "shop_move_hop: the child in the air")
	_drop_fixture(hop)
	var sheet := _add_fixture("customers_all")
	await process_frame
	var sprites := 0
	for ch in sheet.get_children():
		if ch is Sprite2D and (ch as Sprite2D).texture != null:
			sprites += 1
	_check(sprites == 10, "customers_all: all ten on the sheet")
	_drop_fixture(sheet)
	ViewClockCls.unfreeze()


# =============================== M2-6 help ===================================
# docs/specs/M2-6.md: help that grows inside a turn. Clock tests step the shop
# by hand in steps of 0.25 (they add up exactly); tweens need real frames.
const TURN_HELP_PATH := "res://scripts/turn_help.gd"
const HELP_SOFT := Color(1.3, 1.25, 0.85)
const HELP_STRONG := Color(1.6, 1.45, 0.5)
const HELP_DIM := Color(0.62, 0.62, 0.66)


func _turn_help_cls():
	return load(TURN_HELP_PATH)


## A drag shop with a fake voice that holds every line until finish().
## Returns [shop, StepProvider, FakeSpeech]; the order is in the air.
func _help_shop(overrides: Dictionary = {}) -> Array:
	var pair: Array = await _depth_shop("drag", overrides)
	var shop = pair[0]
	var fake := FakeSpeech.new()
	var audio: ShopAudio = shop.audio()
	audio.set_clip_lookup(_no_clips)
	audio.stop_speech()
	audio.clear_spoken_log()
	audio.set_speech_backend(fake)
	shop._present_turn()
	return [shop, pair[1], fake]


## `seconds` of hand-stepped time; with `finish`, every line ends as soon as it starts.
func _help_step(shop, seconds: float, fake: FakeSpeech = null, finish := true) -> void:
	for k in int(round(seconds / 0.25)):
		shop._process(0.25)
		if finish and fake != null:
			fake.finish()


func _help_touch(shop, sp: StepProvider, x: float, y: float, down: bool) -> void:
	sp.samples = [_pt(x, y, down)]
	sp.start()
	shop._process(0.25)


func _slugs(shop) -> PackedStringArray:
	var out := PackedStringArray()
	for line in shop.audio().spoken_log():
		out.append(str(line["slug"]))
	return out


func _only_kind_words(slugs: PackedStringArray) -> bool:
	for s in slugs:
		if not (s.begins_with("order_") or s.begins_with("oops_") or s == "thanks"):
			return false
	return true


func _test_help_strength_and_look() -> void:
	print("\n[M2-6: strength from wrong tries; what the help looks like]")
	var TH = _turn_help_cls()
	_check(TH.strength(false, 0) == 0 and TH.strength(true, 0) == 1 and TH.strength(false, 1) == 1
		and TH.strength(false, 2) == 2 and TH.strength(false, 3) == 3 and TH.strength(false, 7) == 3,
		"strength: 0 → 0, base hint → 1, 1 → 1, 2 → 2, 3 → 3, 7 → 3")
	_check(TH.strength(false, 1, 2) == 1 and TH.strength(false, 2, 2) == 3, "clear_after 2: 1 → 1, 2 → 3")
	_check(TH.strength(false, 4, 5) == 2 and TH.strength(false, 3, 5) == 2 and TH.strength(false, 5, 5) == 3,
		"clear_after 5: 4 → 2, 3 → 2, 5 → 3")
	var ok := true
	for st in 4:
		for q in 3:
			var l: Dictionary = TH.shown(st, q)
			var glow: int = [0, 1, 2, 2][st]
			if q >= 2:
				glow = maxi(glow, 1)
			var wiggle: bool = st >= 2 or q >= 2
			ok = ok and int(l["glow"]) == glow and bool(l["wiggle"]) == wiggle
			ok = ok and bool(l["dim_others"]) == (st == 2) and bool(l["block_others"]) == (st == 3)
	_check(ok, "shown(strength 0..3, quiet 0..2) matches the table; dim only at 2, block only at 3")


func _test_help_quiet_clock() -> void:
	print("\n[M2-6: the quiet clock]")
	var TH = _turn_help_cls()
	var h = TH.new(8.0)
	var fired: Array = []
	for k in 31:   # to 7.75
		fired.append_array(Array(h.tick(0.25, true)))
	_check(fired.is_empty() and h.quiet_step() == 0, "to 7.75 s: nothing, step 0")
	_check(Array(h.tick(0.25, true)) == ["repeat"] and h.quiet_step() == 1, "at 8 s: repeat, step 1")
	var mid: Array = []
	for k in 31:
		mid.append_array(Array(h.tick(0.25, true)))
	_check(mid.is_empty() and Array(h.tick(0.25, true)) == ["wiggle"] and h.quiet_step() == 2, "at 16 s: wiggle, step 2")
	mid.clear()
	for k in 63:
		mid.append_array(Array(h.tick(0.25, true)))
	_check(mid.is_empty() and Array(h.tick(0.25, true)) == ["repeat"] and h.quiet_step() == 3, "at 32 s: repeat, step 3")
	mid.clear()
	for k in 63:
		mid.append_array(Array(h.tick(0.25, true)))
	_check(mid.is_empty() and Array(h.tick(0.25, true)) == ["repeat"] and h.quiet_step() == 4, "at 48 s: repeat, step 4")
	var big = TH.new(8.0)
	_check(Array(big.tick(100.0, true)) == ["repeat", "wiggle"], "one huge tick fires each kind at most once")
	var s = TH.new(8.0)
	s.set_quiet_step(2)
	_check(s.quiet_step() == 2 and s.tick(0.25, true).is_empty(), "set_quiet_step(2): step 2, the next tick fires nothing")
	var n = TH.new(8.0)
	for k in 240:
		n.tick(0.25, false)
	_check(n.quiet_step() == 0, "60 s of not counting: step 0")
	var r = TH.new(8.0)
	r.tick(16.0, true)
	r.reset()
	var again: Array = []
	for k in 31:
		again.append_array(Array(r.tick(0.25, true)))
	_check(r.quiet_step() == 0 and again.is_empty() and Array(r.tick(0.25, true)) == ["repeat"],
		"reset after step 2: step 0, and the next repeat is a full 8 s away")


func _test_help_select_blocked() -> void:
	print("\n[M2-6: blocked sources cannot be picked up]")
	for mode in ["drag", "tap_tap"]:
		var z = ZonesCls.new(6, 0.22, 0.33)
		var sel = SelectCls.new(z, mode)
		var grabbed: Array = []
		var released: Array = []
		sel.item_grabbed.connect(func(i: int) -> void: grabbed.append(i))
		sel.item_released.connect(func(a: int, b: int) -> void: released.append([a, b]))
		sel.set_blocked(PackedInt32Array([1, 2]))
		var c1: Vector2 = z.slot_center(1)
		sel.feed(_pt(c1.x, c1.y, true))
		sel.feed(_pt(c1.x, c1.y, false))
		_check(grabbed.is_empty() and released.is_empty() and sel.held_slot() == -1 and sel.is_blocked(1),
			"%s: a touch on blocked slot 1 grabs nothing and emits nothing" % mode)
		var c0: Vector2 = z.slot_center(0)
		sel.feed(_pt(c0.x, c0.y, true))
		if mode == "tap_tap":
			sel.feed(_pt(c0.x, c0.y, false))
		_check(sel.held_slot() == 0, "%s: slot 0 still works" % mode)
		if mode == "tap_tap":
			sel.feed(_pt(c1.x, c1.y, true))
			sel.feed(_pt(c1.x, c1.y, false))
			_check(sel.held_slot() == -1 and released.size() > 0 and released[-1] == [0, -1],
				"tap_tap: with slot 0 held, a tap on blocked slot 1 puts slot 0 back")
		else:
			sel.set_blocked(PackedInt32Array([0]))
			_check(sel.held_slot() == 0, "drag: blocking the held slot does not drop it")
			sel.feed(_pt(c0.x, c0.y, false))
		sel.set_blocked(PackedInt32Array())
		grabbed.clear()
		sel.feed(_pt(c1.x, c1.y, true))
		if mode == "tap_tap":
			sel.feed(_pt(c1.x, c1.y, false))
		_check(grabbed == [1], "%s: set_blocked([]) restores slot 1" % mode)
	var z8 = ZonesCls.new(8, 0.22, 0.33)
	var sel8 = SelectCls.new(z8, "drag")
	var got: Array = []
	sel8.item_grabbed.connect(func(i: int) -> void: got.append(i))
	sel8.set_blocked(PackedInt32Array([1, 2, 3, 4, 5, 6, 7]))
	var r: Rect2 = z8.slot_rect(0)
	var all_zero := true
	for gx in 9:
		for gy in 9:
			var p := r.position + r.size * Vector2(0.01 + 0.98 * gx / 8.0, 0.01 + 0.98 * gy / 8.0)
			got.clear()
			sel8.feed(_pt(p.x, p.y, true))
			sel8.feed(_pt(p.x, p.y, false))
			all_zero = all_zero and got == [0]
	_check(all_zero, "8 items, all but slot 0 blocked: every point of slot 0's hit box grabs slot 0")


func _test_help_serve_activity() -> void:
	print("\n[M2-6: the serving activity's hint grows with each wrong try]")
	var cfg = GameConfigCls.new()
	cfg.set_overrides({"hint_glow": "off"})
	var act = _serve_started(SEED, 10, cfg)
	var m: ShopModel = act.model()
	var seen: Array = []
	for k in 3:
		act.place((m.order_slot() + 1 + k) % m.items_on_shelf, 0)
		seen.append(int(act.hint().get("strength")))
	_check(seen == [1, 2, 3], "three wrong placements: strength 1, 2, 3 (got %s)" % str(seen))
	act.place(m.order_slot(), 0)
	_check(int(act.hint().get("strength")) == 0, "a correct one: the next turn starts at 0")
	var act2 = _serve_started(SEED, 10, GameConfigCls.new())
	act2.place(act2.model().order_slot(), 0)
	_check(int(act2.hint().get("strength")) == 1, "inside hint_rounds the next turn starts at 1")


func _test_help_config() -> void:
	print("\n[M2-6: help_clear_after]")
	_check(GameConfigCls.new().help_clear_after == 3, "defaults to 3")
	_check(GameConfigCls.new().load_from("res://config.cfg").help_clear_after == 3, "res://config.cfg says 3")
	var tmp := "user://test_help_config.cfg"
	for pair in [[1, 2], [9, 5], [4, 4]]:
		var w := ConfigFile.new()
		w.set_value("session", "help_clear_after", pair[0])
		w.save(tmp)
		_check(GameConfigCls.new().load_from(tmp).help_clear_after == pair[1], "from a file: %d → %d" % pair)
		_check(GameConfigCls.new().set_overrides({"help_clear_after": pair[0]}).help_clear_after == pair[1],
			"from set_overrides: %d → %d" % pair)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func _test_help_shop_quiet() -> void:
	print("\n[M2-6 shop: quiet asks again, then the right thing wiggles; a touch ends it]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	var sp: StepProvider = ctx[1]
	var fake: FakeSpeech = ctx[2]
	shop.set_process(false)
	fake.finish()
	var item: String = shop.model().order_item()
	var slot: int = shop.model().order_slot()
	var pulses: int = shop.bubble().pulse_count()
	await _help_step(shop, 7.75, fake)
	_check(_slugs(shop).size() == 1, "7.75 quiet seconds: still only the order")
	await _help_step(shop, 0.25, null, false)
	var said := _slugs(shop)
	_check(said.size() == 2 and said[1] == "order_" + item and shop.bubble().pulse_count() == pulses + 1
		and shop._held_slot == -1, "8 quiet seconds: the order once more, the bubble pulses, nothing grabbed")
	fake.finish()
	await _help_step(shop, 8.0, fake)
	var look: Dictionary = shop.help_look()
	_check(bool(look.get("wiggle")) and int(look.get("glow")) == 1 and int(look.get("source")) == slot,
		"16 quiet seconds: the right thing wiggles and glows softly")
	ViewClockCls.freeze(0.0)
	shop._process(0.0)
	_check(is_equal_approx(shop.shelf_sprite(slot).rotation, 0.12), "with the clock frozen at 0 it is turned 0.12")
	_check(_slugs(shop).size() == 2, "the wiggle said nothing")
	_help_touch(shop, sp, 0.5, 0.02, true)
	_check(not bool(shop.help_look().get("wiggle")) and shop.shelf_sprite(slot).rotation == 0.0
		and shop.shelf_sprite(slot).modulate == Color.WHITE, "a press on empty space ends the wiggle at once")
	_help_touch(shop, sp, 0.5, 0.02, false)
	ViewClockCls.unfreeze()
	_drop_fixture(shop)


func _test_help_shop_not_counting() -> void:
	print("\n[M2-6 shop: quiet does not count while a line is spoken or a thing is held]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	var sp: StepProvider = ctx[1]
	var fake: FakeSpeech = ctx[2]
	shop.set_process(false)
	await _help_step(shop, 30.0, fake, false)
	_check(_slugs(shop).size() == 1 and shop._help.quiet_step() == 0, "30 s while she is speaking: nothing counted")
	fake.finish()
	var c: Vector2 = shop._zones.slot_center(shop.model().order_slot())
	_help_touch(shop, sp, c.x, c.y, true)
	_check(shop._select.held_slot() >= 0, "the right thing is held")
	await _help_step(shop, 30.0, fake)
	_check(_slugs(shop).size() == 1 and shop._help.quiet_step() == 0, "30 s while she holds it: nothing counted")
	_help_touch(shop, sp, c.x, c.y, false)
	_drop_fixture(shop)


func _test_help_shop_three_wrong() -> void:
	print("\n[M2-6 shop: three wrong tries leave only the right thing]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	var sp: StepProvider = ctx[1]
	var fake: FakeSpeech = ctx[2]
	fake.finish()
	var m: ShopModel = shop.model()
	var right: int = m.order_slot()
	var obs0: Dictionary = shop.bot_observe()
	var none_blocked := true
	for s in obs0["sources"]:
		none_blocked = none_blocked and s.has("blocked") and not bool(s["blocked"])
	_check(none_blocked, "bot_observe: no source is blocked at the start of a turn")
	var third := -1
	for k in 3:
		var w: int = (right + 1 + k) % m.items_on_shelf
		third = w
		shop._on_item_grabbed(w)
		shop._on_item_moved(Vector2(0.15, 0.6))
		shop._on_item_released(w, 0)
		fake.finish()
		fake.finish()
		if k < 2:
			_check((shop.help_look()["blocked"] as PackedInt32Array).is_empty(), "after wrong try %d nothing is blocked" % (k + 1))
		await _idle(0.45)
	var blocked: PackedInt32Array = shop.help_look()["blocked"]
	var want := PackedInt32Array()
	for i in m.items_on_shelf:
		if i != right:
			want.append(i)
	_check(blocked == want, "after the third every source but the right one is blocked (%s)" % str(blocked))
	var obs: Dictionary = shop.bot_observe()
	var obs_ok := true
	for s in obs["sources"]:
		obs_ok = obs_ok and bool(s["blocked"]) == (int(s["slot"]) != right)
	_check(obs_ok, "bot_observe: every source but the right one is blocked")
	await _idle(0.8)
	var base: Vector2 = shop._item_scale()
	var spr: Sprite2D = shop.shelf_sprite(third)
	var home: Vector2 = shop._slot_home(third)
	_check(spr.scale.is_equal_approx(base * 0.6), "the thing offered third shrinks to 0.6 (%s)" % str(spr.scale / base))
	_check(absf(spr.position.y - (home.y - 30.0)) <= 6.5, "…and rises 30 px (%.1f)" % (home.y - spr.position.y))
	_check(is_equal_approx(spr.modulate.a, 0.4), "…and fades to 0.4 (%.2f)" % spr.modulate.a)
	_check(shop.shelf_shadow(third).modulate.a < shop.shelf_shadow(right).modulate.a, "…and its shadow is fainter than the right thing's")
	_check(shop.shelf_sprite(right).scale.is_equal_approx(base), "the right thing keeps its full size")
	var cb: Vector2 = shop._zones.slot_center(third)
	await _feed(sp, cb.x, cb.y, true)
	_check(shop._select.held_slot() == -1 and shop._held_slot == -1, "a press on a stepped-back thing grabs nothing")
	await _feed(sp, cb.x, cb.y, false)
	shop._on_item_grabbed(right)
	shop._on_item_moved(Vector2(0.15, 0.6))
	shop._on_item_released(right, 0)
	_check(shop._busy, "delivering the right one works")
	var gone := false
	var came_back := false
	var frames := 0
	while shop._busy and frames < 600:
		await process_frame
		frames += 1
		fake.finish()
		if shop._busy:
			var a: float = shop.shelf_sprite(right).modulate.a
			if a < 0.01:
				gone = true
			elif gone:
				came_back = true
	_check(gone and not came_back, "the thing she gave ends at alpha 0 and stays there through the hand-over")
	var all_back := (shop.help_look()["blocked"] as PackedInt32Array).is_empty()
	for i in m.items_on_shelf:
		var s2: Sprite2D = shop.shelf_sprite(i)
		all_back = all_back and s2.scale.is_equal_approx(base) and s2.rotation == 0.0 and s2.modulate == Color.WHITE
	_check(all_back, "the next turn: nothing blocked, every source at normal size, upright, full colour")
	_check(_only_kind_words(_slugs(shop)), "every spoken line is an order, an oops or a thanks (%s)" % ",".join(_slugs(shop)))
	_drop_fixture(shop)


func _test_help_shop_attract() -> void:
	print("\n[M2-6 shop: the attract pause counts only quiet seconds; waking asks again]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	var sp: StepProvider = ctx[1]
	var fake: FakeSpeech = ctx[2]
	shop.set_process(false)
	shop._attract.notice_activity()
	await _help_step(shop, 60.0, fake, false)
	_check(not shop._attract.is_attracting(), "60 s while she is speaking: no attract pause")
	fake.finish()
	await _help_step(shop, 19.75, fake)
	_check(not shop._attract.is_attracting(), "19.75 quiet seconds: not yet")
	await _help_step(shop, 0.25, fake)
	_check(shop._attract.is_attracting(), "20 quiet seconds: the attract pause")
	var n: int = _slugs(shop).size()
	var pulses: int = shop.bubble().pulse_count()
	var c: Vector2 = shop._zones.slot_center((shop.model().order_slot() + 1) % shop.model().items_on_shelf)
	_help_touch(shop, sp, c.x, c.y, true)
	var said := _slugs(shop)
	_check(not shop._attract.is_attracting() and said.size() == n + 1 and said[-1] == "order_" + shop.model().order_item()
		and shop.bubble().pulse_count() == pulses + 1, "waking says the order once more and the bubble pulses")
	_check(shop._held_slot == -1 and shop._select.held_slot() == -1, "the waking touch grabbed nothing")
	_check(not bool(shop.help_look().get("wiggle")), "the wiggle is over")
	_help_touch(shop, sp, c.x, c.y, false)
	fake.finish()
	shop._busy = true
	shop._attract.notice_absent()
	n = _slugs(shop).size()
	_help_touch(shop, sp, c.x, c.y, true)
	_help_touch(shop, sp, c.x, c.y, false)
	_check(_slugs(shop).size() == n, "waking during the hand-over says nothing")
	shop._busy = false
	_drop_fixture(shop)

	var ctx2: Array = await _help_shop({"hint_glow": "off", "idle_repeat_seconds": 12})
	var shop2 = ctx2[0]
	var fake2: FakeSpeech = ctx2[2]
	shop2.set_process(false)
	shop2._attract.notice_activity()
	fake2.finish()
	await _help_step(shop2, 23.75, fake2)
	var before: bool = bool(shop2.help_look().get("wiggle"))
	await _help_step(shop2, 0.25, fake2)
	_check(not before and bool(shop2.help_look().get("wiggle")), "idle_repeat_seconds 12: the wiggle at 24 s")
	await _help_step(shop2, 5.75, fake2)
	var early: bool = shop2._attract.is_attracting()
	await _help_step(shop2, 0.25, fake2)
	_check(not early and shop2._attract.is_attracting(), "…and the attract pause at 30 s, not at 20")
	_drop_fixture(shop2)


func _test_help_no_dead_end() -> void:
	print("\n[M2-6: no dead end — the worst helper still finishes every session]")
	var TH = _turn_help_cls()
	var all_ok := true
	var worst := 0
	for seed_val in range(1, 11):
		var cfg = GameConfigCls.new()
		var ses = _session_of(load(SESSION_PATH).default_plan(cfg), seed_val, cfg)
		var z = ZonesCls.new(cfg.items_on_shelf, cfg.hit_box_size, cfg.drop_zone_size)
		var sel = SelectCls.new(z, "drag")
		var results: Array = []
		sel.item_released.connect(func(s: int, d: int) -> void: results.append(ses.place(s, d)))
		var wrong_this_turn := 0
		var steps := 0
		var drop: Vector2 = z.customer_zone().get_center()
		while not ses.is_closing() and steps < 500:
			steps += 1
			var act = ses.current()
			var h: Dictionary = act.hint()
			var src := int(h.get("source", -1))
			if TH.shown(int(h.get("strength", 0)), 0)["block_others"]:
				var bl := PackedInt32Array()
				for s in act.sources():
					if int(s["slot"]) != src:
						bl.append(int(s["slot"]))
				sel.set_blocked(bl)
			var pick := src
			for s in act.sources():
				var i := int(s["slot"])
				if i != src and not sel.is_blocked(i):
					pick = i
					break
			var at: Vector2 = z.slot_center(pick)
			results.clear()
			sel.feed(_pt(at.x, at.y, true))
			sel.feed(_pt(drop.x, drop.y, true))
			sel.feed(_pt(drop.x, drop.y, false))
			if results.is_empty():
				all_ok = false
				break
			if results[0] == "correct":
				sel.set_blocked(PackedInt32Array())
				wrong_this_turn = 0
			else:
				wrong_this_turn += 1
				worst = maxi(worst, wrong_this_turn)
		all_ok = all_ok and ses.is_closing()
	_check(all_ok, "seeds 1..10: the session reaches closing")
	_check(worst <= GameConfigCls.new().help_clear_after, "no turn takes more than help_clear_after wrong tries (%d)" % worst)


func _test_help_follower() -> void:
	print("\n[M2-6: watching the hint is enough to finish a session]")
	var ctx: Array = await _help_shop({"hint_glow": "off", "rounds_per_session": 3})
	var shop = ctx[0]
	var fake: FakeSpeech = ctx[2]
	var turns := 0
	var saw_help := true
	for k in 3:
		shop.set_process(false)
		fake.finish()
		await _help_step(shop, 16.0, fake)
		var look: Dictionary = shop.help_look()
		saw_help = saw_help and (bool(look.get("wiggle")) or int(look.get("glow")) > 0)
		# Hand it over with a real drag (the touches also wake the attract clock).
		var at: Vector2 = shop._zones.slot_center(int(look["source"]))
		_help_touch(shop, ctx[1], at.x, at.y, true)
		_help_touch(shop, ctx[1], 0.15, 0.6, true)
		_help_touch(shop, ctx[1], 0.15, 0.6, false)
		shop.set_process(true)
		var frames := 0
		while frames < 600 and (shop._busy if k < 2 else not shop.session().is_closing()):
			await process_frame
			frames += 1
			fake.finish()
		turns += 1
	_check(saw_help and shop.session().is_closing() and shop.session().till() == 3,
		"three turns finished by quiet time and the hint alone")
	_check(_only_kind_words(_slugs(shop)), "every spoken line is an order, an oops or a thanks")
	_drop_fixture(shop)


func _test_help_bot() -> void:
	print("\n[M2-6: the bot never picks a blocked source]")
	var right_at := Vector2(0.6, 0.3)
	var free_at := Vector2(0.8, 0.3)
	var mk := func(blocked_free: bool, with_keys: bool) -> Dictionary:
		var srcs: Array = [{"slot": 0, "sprite": "item_a", "at": right_at},
			{"slot": 1, "sprite": "item_b", "at": free_at}, {"slot": 2, "sprite": "item_c", "at": Vector2(0.6, 0.7)}]
		if with_keys:
			srcs[0]["blocked"] = false
			srcs[1]["blocked"] = blocked_free
			srcs[2]["blocked"] = true
		return {"screen": "shop", "busy": false, "attracting": false, "mode": "drag", "held": -1,
			"prompt": ["item_a"], "sources": srcs, "dest_at": Vector2(0.15, 0.55)}
	var b1 = _bot_brain(7, 0.5)
	var always_right := true
	for k in 200:
		always_right = always_right and b1.next_action(mk.call(true, true))["from"] == right_at
	_check(always_right, "every wrong source blocked: always the right one")
	var b2 = _bot_brain(7, 0.5)
	var on_free := true
	var mistakes := 0
	for k in 200:
		var f: Vector2 = b2.next_action(mk.call(false, true))["from"]
		if f != right_at:
			mistakes += 1
			on_free = on_free and f == free_at
	_check(on_free and mistakes > 0, "one unblocked wrong source: every mistake lands on it (%d)" % mistakes)
	var b3 = _bot_brain(7, 0.5)
	var b4 = _bot_brain(7, 0.5)
	var same := true
	for k in 200:
		var nk: Dictionary = mk.call(false, false)
		var wk: Dictionary = mk.call(false, true)
		(wk["sources"] as Array)[2]["blocked"] = false
		same = same and b3.next_action(nk) == b4.next_action(wk)
	_check(same, "observations without blocked keys play as before")
	var p: Dictionary = DevArgsCls.parse(PackedStringArray(["--bot", "--bot-log-speech"]))
	_check(p.get("bot_log_speech", false) == true and not DevArgsCls.parse(PackedStringArray(["--bot"])).has("bot_log_speech"),
		"--bot-log-speech is parsed; without it the key is absent")


func _test_help_fixtures() -> void:
	print("\n[M2-6: the help fixtures]")
	ViewClockCls.freeze(0.0)
	var one := _add_fixture("shop_help_1")
	await process_frame
	var r: int = one.model().order_slot()
	var others_white := true
	for i in one.model().items_on_shelf:
		if i != r:
			others_white = others_white and one.shelf_sprite(i).modulate == Color.WHITE and one.shelf_sprite(i).rotation == 0.0
	_check(one.shelf_sprite(r).modulate == HELP_SOFT and one.shelf_sprite(r).rotation == 0.0 and others_white,
		"shop_help_1: soft glow on the right thing only, upright")
	_drop_fixture(one)

	var three := _add_fixture("shop_help_3")
	await process_frame
	r = three.model().order_slot()
	var base: Vector2 = three._item_scale()
	var back_ok := true
	for i in three.model().items_on_shelf:
		if i != r:
			var s: Sprite2D = three.shelf_sprite(i)
			back_ok = back_ok and three._select.is_blocked(i) and s.scale.is_equal_approx(base * 0.6) and is_equal_approx(s.modulate.a, 0.4)
	_check(back_ok and not three._select.is_blocked(r) and three.shelf_sprite(r).scale.is_equal_approx(base),
		"shop_help_3: the others blocked, small and faded at once; the right thing full size")
	_drop_fixture(three)

	var q := _add_fixture("shop_quiet_2")
	await process_frame
	r = q.model().order_slot()
	others_white = true
	for i in q.model().items_on_shelf:
		if i != r:
			others_white = others_white and q.shelf_sprite(i).modulate == Color.WHITE and q.shelf_sprite(i).rotation == 0.0
	_check(q.shelf_sprite(r).modulate == HELP_SOFT and is_equal_approx(q.shelf_sprite(r).rotation, 0.12) and others_white,
		"shop_quiet_2: the right thing glows softly and is turned 0.12; the others are normal")
	_drop_fixture(q)
	ViewClockCls.unfreeze()
	await create_timer(0.25).timeout


func _test_till() -> void:
	print("\n[M2-12: the till shows a coin and a count, and no coin covers it]")
	ViewClockCls.freeze(0.0)
	for n in ["shop_full_till", "shop_bubble_narrow", "shop_bubble_wide"]:
		var shop := _add_fixture(n)
		await process_frame
		while shop._coins_root.get_child_count() < 10:
			shop._spawn_coin(false)
		var plate: Rect2 = shop._till_plate.get_rect()
		var counter: Rect2 = shop._zones.counter_rect()
		var clear := true
		var inside := true
		for c in shop._coins_root.get_children():
			var half := Vector2.ONE * 48.0
			var box := Rect2(c.position - half, half * 2.0)
			clear = clear and not box.intersects(plate)
			inside = inside and box.position.x >= counter.position.x * 1920.0 - 0.5
		_check(clear and inside, "%s: ten coins on the counter, none over the count" % n)
		_check(plate.end.x <= counter.end.x * 1920.0, "%s: the plate stays on the counter" % n)
		if n == "shop_full_till":
			_check(shop._till_label.text == "9" and shop._till_icon.texture != null, "a coin picture and plain digits, no currency sign (got '%s')" % shop._till_label.text)
			shop._till_label.text = "10"
			_check(shop._till_label.get_minimum_size().x <= shop._till_plate.size.x - 80.0, "two digits fit beside the coin")
		_drop_fixture(shop)
	ViewClockCls.unfreeze()
	await create_timer(0.25).timeout


## M3-15: the shop does not close over the last thank-you.
func _close_shop() -> Array:
	var ctx: Array = await _help_shop({"rounds_per_session": 1})
	var shop = ctx[0]
	var fake: FakeSpeech = ctx[2]
	fake.finish()                                   # the order has been said
	var right: int = shop.model().order_slot()
	shop._on_item_grabbed(right)
	shop._on_item_moved(Vector2(0.15, 0.6))
	shop._on_item_released(right, 0)
	return ctx


func _test_close_waits_for_thanks() -> void:
	print("\n[M3-15 the shop waits for the last thank-you before it closes]")
	# 1. The line is still in the air when the happy move ends: no closing yet.
	var ctx: Array = await _close_shop()
	var shop = ctx[0]
	var fake: FakeSpeech = ctx[2]
	await _idle(2.0)
	_check(shop.audio().is_speaking(), "the thank-you is still being said after the happy move")
	_check(not shop.closing_asked(), "the shop has not asked for the closing screen while she is thanked")
	fake.finish()
	await process_frame
	await process_frame
	_check(shop.closing_asked(), "it asks as soon as the line ends")
	_check(fake.stopped == 0, "the line was never stopped")
	shop.queue_free()
	await process_frame
	# 2. A line that never ends cannot hold the shop open: 3 s at most.
	ctx = await _close_shop()
	shop = ctx[0]
	fake = ctx[2]
	await _idle(2.0)
	_check(not shop.closing_asked(), "held line: not yet")
	_help_step(shop, shop.CLOSE_SPEECH_LIMIT + 0.25, fake, false)
	_check(shop.closing_asked(), "a line that never ends: the shop closes after CLOSE_SPEECH_LIMIT (3 s)")
	shop.queue_free()
	await process_frame
	# 3. Nothing being said (no voice, or a short line): it closes right after the move.
	ctx = await _close_shop()
	shop = ctx[0]
	fake = ctx[2]
	fake.finish()
	await _idle(2.0)
	_check(shop.closing_asked(), "with the line already over the shop closes after the happy move")
	_check(is_equal_approx(shop.CLOSE_SPEECH_LIMIT, 3.0), "CLOSE_SPEECH_LIMIT is 3 s")
	shop.queue_free()
	await process_frame
	print("  end of M3-15")


func _test_m14b() -> void:
	print("\n[M1-4b coin, shopkeeper, bubble]")
	var art = load(SPRITE_ART_PATH)
	# 1. Drawings exist and stay inside their boxes.
	var coin: Array = art.coin_parts()
	var keeper: Array = art.shopkeeper_parts()
	var coin_in := true
	for p in coin:
		var pts: PackedVector2Array = p["pts"] if p.has("pts") else p["line"]
		for v in pts:
			coin_in = coin_in and absf(v.x) <= 1.05 and absf(v.y) <= 1.05
	_check(not coin.is_empty() and coin_in, "the coin is drawn, every point within -1.05..1.05")
	var r := Rect2()
	var first := true
	for p in keeper:
		var pts: PackedVector2Array = p["pts"] if p.has("pts") else p["line"]
		var grow: float = 0.0 if p.has("pts") else float(p["w"]) * 0.5
		for v in pts:
			var box := Rect2(v - Vector2(grow, grow), Vector2(grow, grow) * 2.0)
			r = box if first else r.merge(box)
			first = false
	_check(not keeper.is_empty() and r.position.x >= -0.88 - 0.0001 and r.end.x <= 0.88 + 0.0001 and r.position.y >= -2.50 - 0.0001 and r.end.y <= 0.03 + 0.0001,
		"the shopkeeper lies within x ±0.88, y -2.50..0.03 (spans %s)" % str(r))
	_check(r.position.y <= -2.30, "the shopkeeper reaches y -2.30 or higher (tops at %.2f)" % r.position.y)
	# 2. Main colours.
	var coin_main: Color = art.main_color_of(coin)
	_check(Palette.nearest_name(coin_main) == "yellow" and coin_main == Palette.color("yellow"), "the coin is mostly the palette's yellow")
	_check(art.main_color("apple") == art.main_color_of(art.item_parts("apple")), "main_color(id) is main_color_of(item_parts(id))")
	_check(art.main_color_of([]) == Color.TRANSPARENT, "main_color_of([]) is transparent")
	# 3. Not a customer.
	var three_of := func(parts: Array) -> Array:
		var areas: Dictionary = art.colour_areas(parts)
		var cols: Array = areas.keys()
		cols.sort_custom(func(a, b): return areas[a] > areas[b])
		var t: Array = cols.slice(0, 3).map(func(c): return (c as Color).to_html())
		t.sort()
		return t
	var mine: Array = three_of.call(keeper)
	var same := PackedStringArray()
	for id in art.customer_ids():
		if three_of.call(art.customer_parts(id)) == mine:
			same.append(str(id))
	_check(same.is_empty(), "the shopkeeper's three largest colours are no customer's (%s)" % ", ".join(same))
	var has_white := false
	for p in keeper:
		has_white = has_white or p["col"] == Palette.color("white")
	_check(has_white, "the shopkeeper wears the palette's white (her apron)")
	# 4. The tool's arguments.
	var o: Dictionary = load("res://scripts/dev/gen_sprites.gd").parse(PackedStringArray(["--extras", "--only=coin", "--force"]))
	_check(o["extras"] == true and o["only"] == PackedStringArray(["coin"]) and o["force"] == true and o["out"] == "res://assets/sprites",
		"gen_sprites --extras --only=coin --force parses")
	# 5. The files.
	for f in [["coin", Vector2i(96, 96)], ["shopkeeper", Vector2i(300, 420)]]:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/%s.png" % f[0]))
		var ok: bool = img != null and img.get_size() == f[1]
		if ok:
			img.convert(Image.FORMAT_RGBA8)
			var w := img.get_width() - 1
			var h := img.get_height() - 1
			ok = img.get_pixel(0, 0).a == 0.0 and img.get_pixel(w, 0).a == 0.0 and img.get_pixel(0, h).a == 0.0 and img.get_pixel(w, h).a == 0.0
			var solid := false
			for y in range(0, h + 1, 2):
				for x in range(0, w + 1, 2):
					if img.get_pixel(x, y).a >= 1.0:
						solid = true
						break
				if solid:
					break
			ok = ok and solid
		_check(ok, "%s.png is %dx%d, clear in the corners, solid somewhere" % [f[0], f[1].x, f[1].y])
	# 6. The asset list.
	var csv := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/assets.csv").simplify_path())
	var has_coin := false
	var has_keeper := false
	for line in csv.split("\n"):
		has_coin = has_coin or line.begins_with("coin,sprites,")
		has_keeper = has_keeper or line.begins_with("shopkeeper,sprites,")
	_check(has_coin and has_keeper, "tools/assets.csv has coin and shopkeeper rows")
	# 7. The bubble's outline and shadow.
	ViewClockCls.freeze(0.0)
	var shop := _add_fixture("shop_order")
	await process_frame
	var b: OrderBubble = shop.bubble()
	_check(OrderBubbleCls.OUTLINE == Style.OUTLINE and is_equal_approx(OrderBubbleCls.OUTLINE_PX, 6.0), "the bubble's outline is the guide's brown, 6 px")
	var blobs := []
	for c in b.get_children():
		if c is Sprite2D and (c as Sprite2D).texture == SoftBlob.shadow_texture():
			blobs.append(c)
	var sh: Sprite2D = b.shadow()
	_check(blobs.size() == 1 and blobs[0] == sh and b.get_child(0) == sh and sh.show_behind_parent and sh.visible,
		"one shadow, child 0, behind the bubble, visible")
	_check(sh.position.is_equal_approx(Vector2(10, 28)) and (sh.scale * 128.0).is_equal_approx(Vector2(560, 400)) and is_equal_approx(sh.modulate.a, 1.0),
		"the shadow sits (10, 28) off, 560 by 400, full strength (got %s, %s)" % [str(sh.position), str(sh.scale * 128.0)])
	_check(b.shown_sprites().size() == 1, "the shadow is not counted as a picture")
	var gs := sh.global_scale
	b.hold_at_peak()
	_check(sh.global_scale.is_equal_approx(gs * 1.12), "the shadow swells with the pulse")
	b.clear()
	_check(not sh.visible, "clear() hides the shadow")
	b.show_prompt(shop._prompt)
	_check(sh.visible and b.get_child(0) == sh, "show_prompt() shows it again, still child 0")
	_drop_fixture(shop)
	# 8. Narrow bubble.
	var narrow := _add_fixture("shop_bubble_narrow")
	await process_frame
	var nb: OrderBubble = narrow.bubble()
	_check(is_equal_approx(nb.shadow().scale.x * 128.0, nb.body_size().x + 120.0), "on a narrow strip the shadow is the body's width plus 120")
	_drop_fixture(narrow)
	# 9. A large painted coin is drawn 96 px tall.
	var till := _add_fixture("shop_full_till")
	await process_frame
	var big := ImageTexture.create_from_image(Image.create(480, 480, false, Image.FORMAT_RGBA8))
	AssetLibraryCls._tex_cache[AssetLibraryCls.sprite_path("coin")] = big
	till._spawn_coin(false)
	var newest: Sprite2D = till._coins_root.get_child(till._coins_root.get_child_count() - 1)
	var oldest: Sprite2D = till._coins_root.get_child(0)
	_check(is_equal_approx(newest.scale.y * 480.0, 96.0) and oldest.scale.is_equal_approx(Vector2.ONE), "a 480 px coin is drawn 96 px tall; today's 96 px coin at scale 1")
	AssetLibraryCls.reset_cache()
	_drop_fixture(till)
	ViewClockCls.unfreeze()
	await create_timer(0.25).timeout


## M2-7: an exported build without the data filter has no shops (M2-8).
func _test_export_presets() -> void:
	print("\n[M2-7 export presets carry the data and leave the tests out]")
	var cf := ConfigFile.new()
	_check(cf.load("res://export_presets.cfg") == OK, "export_presets.cfg is in the project")
	var names := PackedStringArray()
	var bad := PackedStringArray()
	for sec in cf.get_sections():
		if sec.ends_with(".options"):
			continue
		var n := str(cf.get_value(sec, "name", ""))
		names.append(n)
		if str(cf.get_value(sec, "include_filter", "")) != "data/*.json,config.cfg" or str(cf.get_value(sec, "exclude_filter", "")) != "test/*,addons/*":
			bad.append(n)
	_check(names.has("Windows Desktop") and names.has("Linux"), "Windows Desktop and Linux presets exist (%s)" % ", ".join(names))
	_check(bad.is_empty(), "every preset includes data/*.json,config.cfg and excludes test/*,addons/* (%s)" % ", ".join(bad))


# ================================ M3-2 counting ================================
# docs/specs/M3-2.md. New rules classes are loaded by path, so a missing file
# fails the tests and not the parse.
const TURN_PATH := "res://scripts/turn.gd"
const TURN_MAKER_PATH := "res://scripts/turn_maker.gd"
const SKILL_MIX_PATH := "res://scripts/skill_mix.gd"


func _m32_run() -> void:
	print("\n== M3-2 counting ==")
	var ok := ResourceLoader.exists(TURN_PATH) and ResourceLoader.exists(TURN_MAKER_PATH) and ResourceLoader.exists(SKILL_MIX_PATH)
	_check(ok, "turn.gd, turn_maker.gd and skill_mix.gd exist")
	if not ok:
		return
	_test_count_data()
	_test_count_texts()
	_test_count_lines_in_step()
	_test_count_turn_maker()
	_test_count_turn_place()
	_test_count_one()
	_test_count_others()
	_test_count_refill()
	_test_count_prompt_and_hint()
	_test_skill_mix()
	_test_count_serve_activity()
	_test_count_activity_hint()
	_test_count_session()
	_test_count_bubble_layout()
	_test_count_order_bubble()
	_test_count_audio_keep()
	await _test_count_shop_three()
	await _test_count_shop_fast_hands()
	await _test_count_shop_customer_stays()
	await _test_count_shop_plain_chain()
	await _test_count_shop_help_lasts()
	await _test_count_shop_halo()
	await _test_count_shop_empty_place()
	await _test_count_shop_slot_count()
	await _test_count_shop_gap()
	_test_count_config()
	_test_count_rules_plain()
	await _test_count_words()
	_check(true, "M3-2 section ran to its end")


func _tm():
	return load(TURN_MAKER_PATH)


func _rng_of(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


## Copies of `key` on a Turn's shelf.
func _copies(t, key: String) -> int:
	var n := 0
	for e in t.shelf:
		if not (e as Dictionary).is_empty() and e["key"] == key:
			n += 1
	return n


## The lowest slot holding `key`, -1 when none.
func _slot_of(t, key: String) -> int:
	for i in t.shelf.size():
		if not (t.shelf[i] as Dictionary).is_empty() and t.shelf[i]["key"] == key:
			return i
	return -1


## The built-in tables as plain arrays (items, customers, themes, skills).
func _count_tables() -> Array:
	var b = _content_cls().builtin()
	return [b._items.duplicate(true), b._customers.duplicate(true), b._themes.duplicate(true), b._skills.duplicate(true)]


func _count_problems(edit: Callable) -> PackedStringArray:
	var t := _count_tables()
	edit.call(t)
	return _content_cls().from_tables(t[0], t[1], t[2], t[3]).problems()


# 1
func _test_count_data() -> void:
	print("\n[counting: skills.json and count_items]")
	var c = _content_cls().shared()
	_check(c.source() == "files" and c.problems().is_empty(), "the shipped data has no problems (%s)" % str(c.problems()))
	_check(c.recipe("count", 1) == {"min": 1, "max": 3, "slots": 6, "others": 0}, "recipe(count, 1) is L1 (%s)" % str(c.recipe("count", 1)))
	_check(c.recipe("count", 9) == c.recipe("count", 4) and int(c.recipe("count", 4)["min"]) == 6, "recipe(count, 9) is level 4")
	_check(c.level_count("count") == 4 and c.stretch_from("count") == 4, "four levels, the stretch from level 4")
	_check(c.level_count("nope") == 0 and c.recipe("nope", 1).is_empty() and c.stretch_from("nope") == 0, "an unknown skill has nothing")
	_check(c.skill_ids() == PackedStringArray(["count", "color", "size", "shape", "sort"]), "skill_ids() (%s)" % str(c.skill_ids()))   # M3-4: sort
	for th in c.theme_ids():
		_check(c.theme_list(th, "count_items").size() == 4, "%s has four count_items" % th)
	_check(c.theme_list("nope", "count_items").is_empty(), "an unknown theme has none")
	var once := func(name: String, edit: Callable) -> void:
		var p := _count_problems(edit)
		_check(p.size() == 1, "%s: one problem (%s)" % [name, str(p)])
	_check(_count_problems(func(_t): pass).is_empty(), "the built-in tables have no problems")
	once.call("skill without levels", func(t): t[3]["count"] = {"stretch_from": 0})
	once.call("stretch_from past the levels", func(t): t[3]["count"]["stretch_from"] = 9)
	once.call("min below 1", func(t): t[3]["count"]["levels"][0]["min"] = 0)
	once.call("max above 10", func(t): t[3]["count"]["levels"][0]["max"] = 11)
	once.call("min above max", func(t): t[3]["count"]["levels"][1]["min"] = 5; t[3]["count"]["levels"][1]["max"] = 4)
	once.call("slots below 2", func(t): t[3]["count"]["levels"][0]["slots"] = 1)
	once.call("slots above 8", func(t): t[3]["count"]["levels"][0]["slots"] = 9)
	once.call("others not below slots", func(t): t[3]["count"]["levels"][2]["others"] = 8)
	once.call("a count item the shop does not sell", func(t): t[2][0]["count_items"] = ["apple", "cookie"])
	once.call("a count item with no plural", func(t): t[2][0]["count_items"] = ["apple", "bread"])
	once.call("too few items and a bad count list", func(t): t[2][0]["items"] = ["apple"]; t[2][0]["count_items"] = ["bread"])
	var tables := _count_tables()
	_check(_content_cls().from_tables(tables[0], tables[1], tables[2]).recipe("count", 2) == c.recipe("count", 2), "from_tables with no skills uses the built-in skills")
	var b = _content_cls().builtin()
	var same: bool = b.level_count("count") == c.level_count("count") and b.stretch_from("count") == c.stretch_from("count")
	for lv in range(1, 5):
		same = same and b.recipe("count", lv) == c.recipe("count", lv)
	_check(same, "the built-in skills equal skills.json, level by level")
	_check(b.theme_list("corner_shop", "count_items") == c.theme_list("corner_shop", "count_items"), "the built-in corner shop counts the same things")


# 2
func _test_count_texts() -> void:
	print("\n[counting: the words]")
	var c = _content_cls().shared()
	_check(c.count_phrase("apple", 1) == "one apple", "one apple")
	_check(c.count_phrase("apple", 3) == "three apples", "three apples")
	_check(c.count_phrase("bread", 2) == "", "bread has no plural: nothing")
	_check(c.count_phrase("apple", 0) == "" and c.count_phrase("apple", 11) == "", "outside 1..10: nothing")
	_check(c.count_order_text("fish", 2) == "Can I have two fish, please?", "Can I have two fish, please?")
	_check(c.counted_text("apple", 3) == "Three! Three apples!", "Three! Three apples!")
	_check(c.counted_text("apple", 1) == "One! One apple!", "One! One apple!")


# 3
func _test_count_lines_in_step() -> void:
	print("\n[counting: every line in the table, in step]")
	var c = _content_cls().shared()
	LinesCls.load_table()
	var all: Dictionary = c.all_lines()
	var digit := RegEx.create_from_string("[0-9]")
	var word := RegEx.create_from_string("[A-Za-z']+")
	var same := true
	var no_digit := true
	var short := true
	for slug in all:
		if LinesCls.text(slug) != all[slug]:
			same = false
			print("    %s: %s / %s" % [slug, LinesCls.text(slug), all[slug]])
		if digit.search(all[slug]) != null:
			no_digit = false
		if slug.begins_with("order_"):
			var words: int = word.search_all(all[slug]).size()
			if words > (10 if slug.contains("_and_") else 8):
				short = false
	_check(same, "every line the data implies has its text in lines.json")
	_check(no_digit, "no line has a digit")
	_check(short, "every order is at most 8 words")
	_check(all.size() == 2 * c.item_ids().size() + c.theme_ids().size() + 370 + 244, "all_lines() has %d lines" % all.size())
	_check(all.has("count_1") and all["count_1"] == "One..." and all["count_10"] == "Ten...", "count_1 .. count_10")
	_check(all.get("order_apple_x3", "") == "Can I have three apples, please?" and all.get("counted_fish_x2", "") == "Two! Two fish!", "the counted lines")
	var sync = load(SYNC_PATH)
	var root := ProjectSettings.globalize_path("res://").path_join("../tools/").simplify_path()
	var m: Dictionary = sync.missing_rows(c, FileAccess.get_file_as_string(root.path_join("assets.csv")), FileAccess.get_file_as_string(root.path_join("voice_lines.csv")))
	_check(m["assets"].is_empty() and m["voice"].is_empty(), "the manifests miss nothing (voice %d)" % m["voice"].size())


# 4
func _test_count_turn_maker() -> void:
	print("\n[counting: TurnMaker builds a turn from a recipe]")
	var c = _content_cls().shared()
	var ok_n := true
	var ok_shelf := true
	var ok_others := true
	var ok_pic := true
	var ok_same := true
	var ok_avoid := true
	for th in c.theme_ids():
		var items: PackedStringArray = c.theme_items(th)
		for lv in range(1, 5):
			var r: Dictionary = c.recipe("count", lv)
			for s in range(1, 31):
				var t = _tm().make("count", lv, c, th, _rng_of(s))
				if t == null:
					ok_n = false
					continue
				var want: Dictionary = t.wants[0]
				var n := int(want["count"])
				var id := String(want["key"])
				ok_n = ok_n and n >= int(r["min"]) and n <= int(r["max"]) and c.theme_list(th, "count_items").has(id)
				ok_shelf = ok_shelf and t.shelf.size() == int(r["slots"]) and _copies(t, id) == int(r["slots"]) - int(r["others"])
				var seen := {}
				for e in t.shelf:
					if e["key"] != id:
						ok_others = ok_others and not seen.has(e["key"]) and items.has(e["key"]) and e["oops"] == "oops_" + e["key"]
						seen[e["key"]] = true
				ok_pic = ok_pic and t.pictures[0]["count"] == n and t.order_line == "order_%s_x%d" % [id, n] and want["done_line"] == "counted_%s_x%d" % [id, n]
				ok_pic = ok_pic and t.base_hint == (lv == 1) and t.level == lv and t.skill == "count"
				var t2 = _tm().make("count", lv, c, th, _rng_of(s))
				ok_same = ok_same and t2.shelf == t.shelf and t2.wants == t.wants
				if int(r["min"]) < int(r["max"]):
					var t3 = _tm().make("count", lv, c, th, _rng_of(s), {"avoid_n": n})
					ok_avoid = ok_avoid and int(t3.wants[0]["count"]) != n
	_check(ok_n, "n is within the recipe and the thing is a count item")
	_check(ok_shelf, "the shelf has `slots` places, `slots - others` of them copies")
	_check(ok_others, "the others are different, from the shop, and not the thing asked for")
	_check(ok_pic, "pictures, order line, counted line, glow at L1")
	_check(ok_same, "the same seed gives the same turn")
	_check(ok_avoid, "avoid_n is kept when the range allows")
	_check(not _tm().can_make("nope", c, "fruit_stand") and _tm().make("nope", 1, c, "fruit_stand", _rng_of(1)) == null, "an unknown skill makes nothing")


# 5
func _test_count_turn_place() -> void:
	print("\n[counting: three apples from a pile of six]")
	var c = _content_cls().shared()
	var t = _tm().make("count", 1, c, "fruit_stand", _rng_of(1), {"item": "apple", "n": 3})
	_check(t.shelf.size() == 6 and _copies(t, "apple") == 6, "six apples")
	var answers := []
	var lines := []
	for k in 3:
		answers.append(t.place(_slot_of(t, "apple")))
		lines.append(t.step_line())
	_check(answers == ["more", "more", "correct"], "more, more, correct (%s)" % str(answers))
	_check(lines == ["count_1", "count_2", "counted_apple_x3"], "count_1, count_2, counted_apple_x3 (%s)" % str(lines))
	var empty := 0
	for e in t.shelf:
		if (e as Dictionary).is_empty():
			empty += 1
	_check(empty == 3 and t.wrong_tries() == 0 and t.is_done(), "three places empty, no wrong try, done")
	var before: Array = t.shelf.duplicate(true)
	_check(t.place(_slot_of(t, "apple")) == "again" and t.shelf == before and t.wrong_tries() == 0, "a finished turn answers again and changes nothing")


# 6
func _test_count_one() -> void:
	print("\n[counting: one apple]")
	var t = _tm().make("count", 1, _content_cls().shared(), "fruit_stand", _rng_of(2), {"item": "apple", "n": 1})
	_check(t.place(_slot_of(t, "apple")) == "correct" and t.step_line() == "counted_apple_x1", "the first apple is correct: One! One apple!")


# 7
func _test_count_others() -> void:
	print("\n[counting: a wrong thing at L3 is kind and changes nothing]")
	var t = _tm().make("count", 3, _content_cls().shared(), "fruit_stand", _rng_of(3), {"item": "orange", "n": 4})
	var other := -1
	for i in t.shelf.size():
		if t.shelf[i]["key"] != "orange":
			other = i
			break
	var key: String = t.shelf[other]["key"]
	_check(t.place(other) == "again" and t.wrong_tries() == 1, "another fruit: again, one wrong try")
	_check(t.again_lines(other) == PackedStringArray(["oops_" + key]), "the customer names it (%s)" % str(t.again_lines(other)))
	_check(int(t.wants[0]["got"]) == 0 and t.shelf[other]["key"] == key, "nothing handed over, it is still on the shelf")
	var s := _slot_of(t, "orange")
	_check(t.place(s) == "more" and (t.shelf[s] as Dictionary).is_empty(), "an orange is taken; its place is empty")
	_check(t.place(s) == "again" and t.wrong_tries() == 1 and t.again_lines(s).is_empty(), "an empty place: again, no wrong try, nothing said")


# 8
func _test_count_refill() -> void:
	print("\n[counting: ten from a pile of eight]")
	var t = _tm().make("count", 4, _content_cls().shared(), "fruit_stand", _rng_of(4), {"item": "strawberry", "n": 10})
	var always_one := true
	var refills := []
	var owed_ok := true
	var last := ""
	for k in 10:
		always_one = always_one and _copies(t, "strawberry") >= 1
		var s := _slot_of(t, "strawberry")
		last = t.place(s)
		refills.append(not (t.shelf[s] as Dictionary).is_empty())
		if k >= 2:
			owed_ok = owed_ok and _copies(t, "strawberry") == 10 - (k + 1)
	_check(refills[0] and refills[1], "the first two places are filled again")
	_check(not refills.slice(2).has(true) and owed_ok, "from the third on a place stays empty; the pile is what is still owed")
	_check(always_one, "there was always one to hand over")
	_check(last == "correct" and _copies(t, "strawberry") == 0, "the tenth is correct and none is left")


# 9
func _test_count_prompt_and_hint() -> void:
	print("\n[counting: the prompt and the hint]")
	var t = _tm().make("count", 1, _content_cls().shared(), "fruit_stand", _rng_of(5), {"item": "apple", "n": 3})
	t.place(_slot_of(t, "apple"))
	var p = t.prompt(4)
	_check(p.line_slug == "order_apple_x3" and p.speaker == 4, "the order line and who says it")
	_check(p.pictures.size() == 1 and int(p.pictures[0]["got"]) == 1 and int(p.pictures[0]["count"]) == 3 and p.pictures[0]["fill"], "three pictures, one filled")
	var copies := PackedInt32Array()
	for i in t.shelf.size():
		if not (t.shelf[i] as Dictionary).is_empty():
			copies.append(i)
	_check(t.hint_slots() == copies, "hint_slots() lists every apple left (%s)" % str(t.hint_slots()))
	_check(t.sources().size() == 5 and t.sources()[0].has("scale"), "sources() lists the places that are not empty")


# 10
func _test_skill_mix() -> void:
	print("\n[counting: SkillMix]")
	var sm = load(SKILL_MIX_PATH)
	var six := PackedStringArray(["find", "a", "b", "c", "d", "e"])
	var b1: PackedStringArray = sm.block(10, six, 1)
	_check(b1[1] == "b" and b1[3] == "c" and b1[5] == "d" and b1[7] == "e" and b1[9] == "find", "offset 1: b c d e on turns 1, 3, 5, 7 (%s)" % str(b1))
	_check(sm.block(10, six, 6) == b1, "offset 6 is offset 1")
	_check(sm.block(10, PackedStringArray(["find", "count"])) == PackedStringArray(["find", "count", "find", "count", "find", "count", "find", "count", "find", "find"]), "f c f c f c f c f f")
	var ten_find := PackedStringArray()
	for i in 10:
		ten_find.append("find")
	_check(sm.block(10, PackedStringArray(["find"])) == ten_find, "find alone: ten find")
	_check(sm.block(1, PackedStringArray(["find", "count"])) == PackedStringArray(["find"]), "one turn: find")
	var ab: PackedStringArray = sm.block(10, PackedStringArray(["find", "a", "b"]))
	_check(ab[1] == "a" and ab[3] == "b" and ab[5] == "a" and ab[7] == "b", "a b a b on turns 1, 3, 5, 7")
	var apart := true
	for n in range(1, 21):
		var row: PackedStringArray = sm.block(n, six, n)
		for i in range(1, row.size()):
			apart = apart and not (row[i] != "find" and row[i - 1] != "find")
	_check(apart, "no skill but find on two turns that follow each other")


func _count_activity(skills: Array, seed_val: int = 5, theme: String = "corner_shop", overrides: Dictionary = {}):
	var act = ServeActivity.new()
	var cfg = GameConfigCls.new().set_overrides(overrides)
	act.start({"content": _content_cls().shared(), "config": cfg, "seed": seed_val, "theme_id": theme,
		"turns": skills.size(), "skills": PackedStringArray(skills)})
	return act


# 11
func _test_count_serve_activity() -> void:
	print("\n[counting: ServeActivity plays find and count turns]")
	var c = _content_cls().shared()
	var act = _count_activity(["find", "count", "find", "count", "find"])
	var ref = ShopModelCls.new(GameConfigCls.new(), 5, c, "corner_shop")
	ref.rounds_total = 3
	ref.start()
	var finds_same := true
	var slots_ok := true
	var turn_ok := true
	var customers := []
	for k in 5:
		customers.append(int(act.model().customer_id()))
		_check(act.turn() == k, "turn %d begins (turn() %d)" % [k, act.turn()])
		if k % 2 == 0:
			slots_ok = slots_ok and act.slot_count() == 0 and act.current_turn() == null
			var sprites := []
			for s in act.sources():
				sprites.append(s["sprite"])
			var want := []
			for id in ref.shelf:
				want.append("item_" + id)
			finds_same = finds_same and sprites == want and act.prompt().line_slug == ref.current_prompt().line_slug
			var slot: int = act.model().order_slot()
			_check(act.place(slot, 0) == "correct", "find turn %d: the right thing is correct" % k)
			ref.deliver(ref.order_slot())
		else:
			var t = act.current_turn()
			slots_ok = slots_ok and t != null and act.slot_count() == 6 and act.turn_skill() == "count"
			var r := ""
			var guard := 0
			while r != "correct" and guard < 20:
				guard += 1
				r = act.place(t.hint_slots()[0], 0)
				if r == "more":
					turn_ok = turn_ok and act.turn() == k
	_check(finds_same, "the find turns show the shelves and orders of a three-turn ShopModel")
	_check(slots_ok, "slot_count() is the recipe's on count turns and 0 on find turns")
	_check(turn_ok, "turn() rises only on correct")
	_check(act.is_done() and act.turn() == 5 and act.progress() == Vector2i(5, 5), "done after five")
	var differ := true
	for i in range(1, customers.size()):
		differ = differ and customers[i] != customers[i - 1]
	_check(differ, "a different customer each turn (%s)" % str(customers))


# 12
func _test_count_activity_hint() -> void:
	print("\n[counting: the hint on a count turn]")
	var c = _content_cls().shared()
	var act = _count_activity(["find", "find", "find"])
	act.force_turn(_tm().make("count", 1, c, "corner_shop", _rng_of(7), {"item": "apple", "n": 3}))
	var h: Dictionary = act.hint()
	var t = act.current_turn()
	_check(t != null and act.turn_skill() == "count" and act.model().rounds_total == 2, "force_turn makes the turn a count turn")
	_check(int(h["strength"]) == 1 and int(h["source"]) == t.hint_slots()[0], "L1: soft glow on the first apple")
	_check(PackedInt32Array(h.get("also", [])).size() == 5, "also holds the other five apples")
	var act3 = _count_activity(["find", "find", "find"])
	act3.force_turn(_tm().make("count", 3, c, "corner_shop", _rng_of(7), {"item": "apple", "n": 3}))
	var t3 = act3.current_turn()
	var other := -1
	for i in t3.shelf.size():
		if t3.shelf[i]["key"] != "apple":
			other = i
	for k in 3:
		act3.place(other, 0)
	var h3: Dictionary = act3.hint()
	_check(int(h3["strength"]) == 3 and PackedInt32Array(h3["also"]).size() == _copies(t3, "apple") - 1, "three wrong at L3: strength 3, also still the other apples")


# 13
func _test_count_session() -> void:
	print("\n[counting: Session passes more through]")
	var c = _content_cls().shared()
	var cfg = GameConfigCls.new()
	var ses = load(SESSION_PATH).new([{"activity": "serve", "turns": 3, "skills": ["find", "count", "find"]}], c, cfg, 7, "corner_shop")
	ses.start()
	var act = ses.current()
	_check(ses.place(act.model().order_slot(), 0) == "correct" and ses.till() == 1 and ses.steps() == 1, "a find turn: till 1, one step")
	act.force_turn(_tm().make("count", 1, c, "corner_shop", _rng_of(8), {"item": "apple", "n": 3}))
	var t = act.current_turn()
	_check(ses.place(t.hint_slots()[0], 0) == "more" and ses.till() == 1 and ses.wrong_total == 0 and ses.steps() == 2, "a more: till and wrong_total unchanged, one more step")
	ses.place(t.hint_slots()[0], 0)
	_check(ses.place(t.hint_slots()[0], 0) == "correct" and ses.till() == 2 and ses.steps() == 4, "three apples: three steps and one coin")
	var empty_slot := -1
	for i in t.shelf.size():
		if (t.shelf[i] as Dictionary).is_empty():
			empty_slot = i
	_check(ses.default_plan(cfg)[0]["skills"] == PackedStringArray(["find", "find", "find", "find", "find", "find", "find", "find", "find", "find"]), "default plan with find alone")
	var cfg2 = GameConfigCls.new().set_overrides({"order_skills": "find,count"})
	_check(ses.default_plan(cfg2)[0]["skills"] == load(SKILL_MIX_PATH).block(10, PackedStringArray(["find", "count"])), "default plan follows order_skills")


# 14
func _test_count_bubble_layout() -> void:
	print("\n[counting: six to ten pictures in the bubble]")
	var sizes := true
	var inside := true
	var apart := true
	for n in range(1, 11):
		var pts := BubbleLayoutCls.picture_centers(n)
		sizes = sizes and pts.size() == n
		for i in pts.size():
			inside = inside and pts[i].x >= 0.0 and pts[i].x <= 1.0 and pts[i].y >= 0.0 and pts[i].y <= 1.0
			if n >= 6:
				for j in range(i + 1, pts.size()):
					apart = apart and pts[i].distance_to(pts[j]) >= 0.19
	_check(sizes and BubbleLayoutCls.picture_centers(12).size() == 10, "n centres for 1..10; twelve gives ten")
	_check(inside, "every centre inside the unit square")
	_check(apart, "six to ten: no two centres closer than 0.19")
	_check(is_equal_approx(BubbleLayoutCls.picture_scale(8), 0.30) and is_equal_approx(BubbleLayoutCls.picture_scale(3), 0.55), "picture_scale(8) is 0.30")
	var eight := BubbleLayoutCls.picture_centers(8)
	_check(eight[0].is_equal_approx(Vector2(0.1, 0.3)) and eight[5].is_equal_approx(Vector2(0.1, 0.7)), "two rows of five places, the top row first")


# 15
func _test_count_order_bubble() -> void:
	print("\n[counting: the bubble fills in]")
	var b := OrderBubbleCls.new()
	var p := PromptCls.new()
	p.line_slug = "order_apple_x3"
	p.pictures = [{"sprite": "item_apple", "count": 3, "fill": true, "got": 1, "want": 0}]
	b.show_prompt(p)
	_check(b.shown_sprites().size() == 3 and b.shown_got() == 1 and b.fills(), "three pictures, one full, it fills")
	var pulses := b.pulse_count()
	p.pictures[0]["got"] = 2
	b.update_prompt(p)
	_check(b.shown_got() == 2 and b.pulse_count() == pulses and b.shown_sprites().size() == 3, "update_prompt: two full, no pulse")
	var pale := 0
	for spr in b._pictures:
		if spr.modulate.a < 0.5:
			pale += 1
	_check(pale == 1, "one pale picture left")
	b.fill_all()
	_check(b.shown_got() == 3, "fill_all: every picture full")
	b.show_prompt(PromptCls.single("order_apple", "item_apple", 1))
	var full := true
	for spr in b._pictures:
		full = full and is_equal_approx(spr.modulate.a, 1.0)
	_check(full and not b.fills() and b.shown_got() == 0, "a plain order draws as before and does not fill")
	b.clear()
	_check(not b.fills(), "a cleared bubble does not fill")
	b.free()


# 16d
func _test_count_audio_keep() -> void:
	print("\n[counting: a counted number is never dropped from the queue]")
	var fake := FakeSpeech.new()
	var a := _speech_audio(fake)
	a.say("order_apple")
	a.say("count_1", -1, true)
	for s in ["oops_apple", "oops_ball", "oops_bell", "oops_bone"]:
		a.say(s)
	_check(a.waiting_count() == 3, "three wait (%d)" % a.waiting_count())
	for k in 6:
		fake.finish()
	var slugs := []
	for e in a.spoken_log():
		slugs.append(e["slug"])
	_check(slugs.size() >= 2 and slugs[1] == "count_1", "count_1 is still said, in its place (%s)" % str(slugs))
	_check(not slugs.has("oops_apple") and not slugs.has("oops_ball"), "plain lines were dropped instead")
	a.free()


## A drag shop on a forced count turn. Returns [shop, StepProvider, FakeSpeech].
func _count_shop(level: int = 1, item: String = "apple", n: int = 3, auto := true, overrides: Dictionary = {}) -> Array:
	var made: Array = await _depth_shop("drag", overrides)
	var shop = made[0]
	var fake := FakeSpeech.new()
	fake.auto = auto
	var audio: ShopAudio = shop.audio()
	audio.set_clip_lookup(_no_clips)
	audio.set_speech_backend(fake)
	var t = _tm().make("count", level, _content_cls().shared(), shop.session().theme_id(), _rng_of(SEED), {"item": item, "n": n})
	shop.session().current().force_turn(t)
	audio.stop_speech()
	audio.clear_spoken_log()
	shop._show_turn()
	return [shop, made[1], fake]


func _count_turn(shop):
	return shop.session().current().current_turn()


## Hand slot over and wait, a frame at a time, while the shop is busy (at most `limit` s).
func _count_hand(shop, slot: int, limit := 4.0) -> float:
	shop._on_item_released(slot, 0)
	var waited := 0.0
	while shop._busy and waited < limit:
		await process_frame
		waited += get_root().get_process_delta_time()
	return waited


## Wait real seconds a frame at a time.
func _count_wait(seconds: float) -> void:
	var waited := 0.0
	while waited < seconds:
		await process_frame
		waited += get_root().get_process_delta_time()


# 16
func _test_count_shop_three() -> void:
	print("\n[counting, shop: three apples handed over]")
	var made := await _count_shop()
	var shop = made[0]
	var first: int = shop.model().customer_id()
	var confetti_between := false
	for k in 3:
		var t = _count_turn(shop)
		await _count_hand(shop, t.hint_slots()[0])
		if k < 2:
			confetti_between = confetti_between or shop._confetti.emitting
	var log := _log_slugs(shop)
	_check(log.slice(0, 5) == ["order_apple_x3", "count_1", "count_2", "counted_apple_x3", "thanks"] and log.size() >= 6 and String(log[5]).begins_with("order_"),
		"said: the order, one, two, three apples, thank you, the next order (%s)" % str(log))
	_check(shop.session().till() == 1 and shop._till_label.text == "1" and shop._coins_root.get_child_count() == 1, "one coin for three apples")
	_check(shop.model().customer_id() != first, "the next customer is a different one")
	_check(not confetti_between, "no confetti between hand-overs")
	_drop_scene(shop)
	await _idle(0.1)


# 16b
func _test_count_shop_fast_hands() -> void:
	print("\n[counting, shop: fast hands wait for the count to catch up]")
	var made := await _count_shop(1, "apple", 3, false)
	var shop = made[0]
	var sp: StepProvider = made[1]
	var fake: FakeSpeech = made[2]
	var t = _count_turn(shop)
	await _count_hand(shop, t.hint_slots()[0], 1.0)
	_check(not shop._busy, "the first is taken (one line waits)")
	await _count_hand(shop, t.hint_slots()[0], 1.0)
	_check(shop._busy and shop.audio().waiting_count() == 2, "after the second, two lines wait and input is held")
	var at: Vector2 = shop._zones.slot_center(t.hint_slots()[0])
	await _feed(sp, at.x, at.y, true)
	_check(shop._select.held_slot() < 0, "a third press grabs nothing")
	await _feed(sp, at.x, at.y, false)
	fake.finish()
	await process_frame
	await process_frame
	_check(not shop._busy, "a line ends: input is back")
	shop._on_item_released(t.hint_slots()[0], 0)
	var waited := 0.0
	while shop._busy and waited < 6.0:
		await process_frame
		waited += get_root().get_process_delta_time()
		fake.finish()
	var texts := []
	for u in fake.utterances:
		texts.append(u[0])
	var want := ["Can I have three apples, please?", "One...", "Two...", "Three! Three apples!", LinesCls.text("thanks")]
	_check(texts.size() >= 6 and texts.slice(0, 5) == want and String(texts[5]).begins_with("Can I have"), "every line said, in order (%s)" % str(texts))
	_drop_scene(shop)
	await _idle(0.1)


# 16e
func _test_count_shop_customer_stays() -> void:
	print("\n[counting, shop: the customer stays for the whole count]")
	var made := await _count_shop(1, "apple", 3, false)
	var shop = made[0]
	var fake: FakeSpeech = made[2]
	var cust: Sprite2D = shop._customer
	var who: int = shop.model().customer_id()
	var face: Texture2D = cust.texture
	for k in 2:
		var t = _count_turn(shop)
		var slot: int = t.hint_slots()[0]
		shop._on_item_released(slot, 0)
		await _count_wait(0.5)
		_check(shop.model().customer_id() == who and cust.texture == face, "hand-over %d: the same customer" % (k + 1))
		_check(cust.position.distance_to(shop._stand_pos()) < 0.5 and is_equal_approx(cust.modulate.a, 1.0) and absf(cust.rotation) < 0.001, "hand-over %d: she stands at rest" % (k + 1))
		_check(shop._delivered_slot == -1 and shop.shelf_sprite(slot).texture == null and not shop.shelf_sprite(slot).visible, "hand-over %d: the apple is gone and its place is empty" % (k + 1))
		_check(shop.bubble().shown_got() == k + 1 and shop._coins_root.get_child_count() == 0, "hand-over %d: %d full pictures, no coin" % [k + 1, k + 1])
		var guard := 0
		while shop._busy and guard < 10:
			fake.finish()
			await process_frame
			await process_frame
			guard += 1
	var t3 = _count_turn(shop)
	var last: int = t3.hint_slots()[0]
	shop._on_item_released(last, 0)
	var waited := 0.0
	while shop._coins_root.get_child_count() == 0 and waited < 2.0:
		await process_frame
		waited += get_root().get_process_delta_time()
	_check(shop.bubble().visible and shop.bubble().shown_got() == 3, "the coin: three full pictures stay up")
	_check(shop.shelf_sprite(last).position.distance_to(shop._customer_pos()) < 1.0, "the last apple is in her hands")
	await _count_wait(1.5)
	_check(cust.position.distance_to(shop._stand_pos()) < 0.5 and is_equal_approx(cust.modulate.a, 1.0) and shop.bubble().shown_got() == 3 and shop._busy,
		"1.5 s later she is still there, waiting for the count")
	var min_x := 1e9
	waited = 0.0
	while shop._busy and waited < 4.0:
		if shop.audio().waiting_count() > 0 or shop.audio().is_speaking():
			fake.finish()
		await process_frame
		waited += get_root().get_process_delta_time()
		min_x = minf(min_x, cust.position.x)
	_check(min_x < shop.SLIDE_OFF_X + 60.0, "then she slides off (min x %.0f)" % min_x)
	_check(not shop._busy and shop.model().customer_id() != who and cust.position.distance_to(shop._stand_pos()) < 0.5, "the next one stands at the counter")
	_check(shop.bubble().visible and not shop.bubble().shown_sprites().is_empty(), "the bubble shows the next order")
	_drop_scene(shop)
	await _idle(0.1)


# 16f
func _test_count_shop_plain_chain() -> void:
	print("\n[counting, shop: a plain order hands over as before]")
	var made := await _depth_shop()
	var shop = made[0]
	_check(not shop.bubble().fills(), "a plain order does not fill")
	shop._on_item_released(shop.model().order_slot(), 0)
	var waited := 0.0
	while shop._coins_root.get_child_count() == 0 and waited < 2.0:
		await process_frame
		waited += get_root().get_process_delta_time()
	_check(not shop.bubble().visible, "the bubble is hidden from the moment the thing lands")
	_drop_scene(shop)
	await _idle(0.5)


# 16g
func _test_count_shop_help_lasts() -> void:
	print("\n[counting, shop: help lasts the whole turn]")
	var made := await _count_shop(3, "apple", 3)
	var shop = made[0]
	var t = _count_turn(shop)
	var others := []
	for i in t.shelf.size():
		if t.shelf[i]["key"] != "apple":
			others.append(i)
	for k in 3:
		shop._on_item_released(others[0], 0)
		await _count_wait(0.5)
	_check(shop.help_look()["block_others"], "three wrong tries: only the apples are left")
	var stayed := true
	shop._on_item_released(t.hint_slots()[0], 0)
	var waited := 0.0
	var after := -1.0
	while waited < 3.0:
		await process_frame
		waited += get_root().get_process_delta_time()
		for o in others:
			stayed = stayed and shop.shelf_sprite(o).modulate.a < 0.99
		if not shop._busy and after < 0.0:
			after = waited
		if after >= 0.0 and waited - after > 0.5:
			break
	var blocked: PackedInt32Array = shop.help_look()["blocked"]
	var all_blocked := true
	for o in others:
		all_blocked = all_blocked and blocked.has(o)
	_check(stayed, "the others never came forward")
	_check(all_blocked, "they are still blocked")
	var free := true
	for s in t.hint_slots():
		free = free and not blocked.has(s)
	_check(free and not t.hint_slots().is_empty(), "the apples left can still be picked up")
	_drop_scene(shop)
	await _idle(0.1)


# 16c
func _test_count_shop_halo() -> void:
	print("\n[counting, shop: the hint is a halo, the thing keeps its colour]")
	var made := await _count_shop(1, "apple", 3)
	var shop = made[0]
	shop._animate_idle(0.0)
	var src: int = shop.help_look()["source"]
	var halo: Sprite2D = shop._halos[src]
	var shown := 0
	for h in shop._halos:
		if h.visible:
			shown += 1
	_check(shop.shelf_sprite(src).modulate == Color.WHITE, "the hinted apple is not tinted")
	_check(halo.visible and shown == 1 and halo.texture == SoftBlob.halo_texture(), "one halo, behind it, on the halo texture")
	_check(absf(halo.modulate.a - Style.HINT_HALO_SOFT) < 0.01, "soft at L1 (%.2f)" % halo.modulate.a)
	var last_shadow := 0
	for sh in shop._shadows:
		last_shadow = maxi(last_shadow, sh.get_index())
	var first_sprite := 1 << 30
	for spr in shop._shelf_sprites:
		first_sprite = mini(first_sprite, spr.get_index())
	var order_ok := true
	for h in shop._halos:
		order_ok = order_ok and h.get_index() > last_shadow and h.get_index() < first_sprite
	_check(order_ok, "halos are drawn after the shadows and before the things")
	_drop_scene(shop)
	await _idle(0.1)
	var m3 := await _count_shop(3, "apple", 3)
	var s3 = m3[0]
	var t3 = _count_turn(s3)
	var other := -1
	for i in t3.shelf.size():
		if t3.shelf[i]["key"] != "apple":
			other = i
	for k in 3:
		s3._on_item_released(other, 0)
		await _count_wait(0.5)
	s3._animate_idle(0.0)
	var src3: int = s3.help_look()["source"]
	_check(absf(s3._halos[src3].modulate.a - Style.HINT_HALO_STRONG) < 0.01, "strong after three wrong tries")
	_check(s3.shelf_sprite(other).scale.is_equal_approx(s3._item_scale()), "the stepped-back things keep their size")
	_drop_scene(s3)
	await _idle(0.1)
	var pm := await _depth_shop("drag", {"hint_glow": true})
	var plain = pm[0]
	plain._animate_idle(0.0)
	var any_halo := false
	for h in plain._halos:
		any_halo = any_halo or h.visible
	var ps: int = plain.help_look()["source"]
	_check(not any_halo and plain.shelf_sprite(ps).modulate == plain.HINT_SOFT, "a plain order: no halo, the tint as before")
	_drop_scene(plain)
	await _idle(0.1)


# 17
func _test_count_shop_empty_place() -> void:
	print("\n[counting, shop: an empty place cannot be grabbed]")
	var made := await _count_shop()
	var shop = made[0]
	var sp: StepProvider = made[1]
	var t = _count_turn(shop)
	var slot: int = t.hint_slots()[0]
	await _count_hand(shop, slot)
	var at: Vector2 = shop._zones.slot_center(slot)
	await _feed(sp, at.x, at.y, true)
	_check(shop._select.held_slot() < 0, "a press on the empty place grabs nothing")
	await _feed(sp, at.x, at.y, false)
	for k in 2:
		await _count_hand(shop, _count_turn(shop).hint_slots()[0])
	var free := true
	for i in shop._shelf_sprites.size():
		free = free and not shop._select.is_blocked(i) and shop.shelf_sprite(i).texture != null
	_check(free and shop._shelf_sprites.size() == 6, "the next turn: every place can be picked up")
	_drop_scene(shop)
	await _idle(0.1)


# 18
func _test_count_shop_slot_count() -> void:
	print("\n[counting, shop: the shelf follows the turn, 6 → 8 → 6]")
	var made := await _depth_shop("drag", {"order_skills": "find,count", "fixed_level": 3})
	var shop = made[0]
	var sizes := [shop._shelf_sprites.size()]
	await _count_hand(shop, shop.model().order_slot())
	var counted := [shop._shelf_sprites.size(), shop._shadows.size(), shop._halos.size(), shop._places()]
	var t = _count_turn(shop)
	_check(t != null and t.level == 3, "turn 1 is a counting turn at L3")
	var big := true
	for i in shop._shelf_sprites.size():
		big = big and shop._zones.slot_rect(i).size.x >= shop._config.hit_box_size - 0.0001
	var guard := 0
	while _count_turn(shop) != null and guard < 12:
		guard += 1
		await _count_hand(shop, _count_turn(shop).hint_slots()[0])
	sizes.append(counted[0])
	sizes.append(shop._shelf_sprites.size())
	_check(sizes == [6, 8, 6], "six, eight, six places (%s)" % str(sizes))
	_check(counted == [8, 8, 8, 8], "sprites, shadows and halos all number eight (%s)" % str(counted))
	_check(big, "every hit box is at least hit_box_size wide")
	_drop_scene(shop)
	await _idle(0.1)


# 18b
func _test_count_shop_gap() -> void:
	print("\n[counting, shop: a gap on the shelf]")
	var made := await _count_shop()
	var shop = made[0]
	var slot: int = _count_turn(shop).hint_slots()[0]
	await _count_hand(shop, slot)
	shop._animate_depth(0.0)
	_check(shop.shelf_sprite(slot).texture == null and shop.shelf_shadow(slot).modulate.a < 0.001, "the empty place has no picture and no shadow")
	var right := true
	for s in shop.session().current().sources():
		right = right and shop.shelf_sprite(int(s["slot"])).texture == AssetLibraryCls.texture(String(s["sprite"]))
	_check(right, "every other place shows its own thing")
	_drop_scene(shop)
	await _idle(0.1)


# 19
func _test_count_config() -> void:
	print("\n[counting: the knobs]")
	var d = GameConfigCls.new()
	_check(d.order_skills == PackedStringArray(["find"]) and d.fixed_level == 0, "defaults: find alone, fixed_level 0")
	var f = GameConfigCls.new().load_from("res://config.cfg")
	_check(f.order_skills == PackedStringArray(["find", "count", "color", "size", "shape"]) and f.fixed_level == 0, "config.cfg: find,count,color,size,shape (%s)" % str(f.order_skills))
	var o = GameConfigCls.new().set_overrides({"order_skills": "count,nope,color", "fixed_level": 9})
	_check(o.order_skills == PackedStringArray(["find", "count", "color"]) and o.fixed_level == 4, "unknown names dropped, find always there, level clamped (%s)" % str(o.order_skills))
	var a = GameConfigCls.new().set_overrides({"order_skills": ["find", "count"]})
	_check(a.order_skills == PackedStringArray(["find", "count"]), "an array works too")
	_check(Array(GameConfigCls.ORDER_SKILLS) == ["find", "count", "color", "size", "shape", "two_part"], "ORDER_SKILLS")


# 21
func _test_count_rules_plain() -> void:
	print("\n[counting: the rules stay plain]")
	var clean := true
	for path in [TURN_PATH, TURN_MAKER_PATH, SKILL_MIX_PATH]:
		var src := FileAccess.get_file_as_string(path)
		for needle in ["extends Node", "Texture", "Sprite", "get_tree"]:
			if src.find(needle) >= 0:
				clean = false
				print("    %s mentions %s" % [path, needle])
	_check(clean, "turn.gd, turn_maker.gd, skill_mix.gd: no nodes, textures or sprites")


# 22
func _test_count_words() -> void:
	print("\n[counting: only the lines a counting customer says]")
	var made := await _count_shop(3, "apple", 3)
	var shop = made[0]
	var fake: FakeSpeech = made[2]
	var t = _count_turn(shop)
	var other := -1
	for i in t.shelf.size():
		if t.shelf[i]["key"] != "apple":
			other = i
	shop._on_item_released(other, 0)
	await _count_wait(0.5)
	_help_step(shop, 9.0, fake)
	for k in 3:
		await _count_hand(shop, _count_turn(shop).hint_slots()[0])
		_help_step(shop, 9.0, fake)
	var ok := true
	for s in _log_slugs(shop):
		var good := false
		for p in ["order_", "oops_", "count_", "counted_", "thanks"]:
			good = good or String(s).begins_with(p)
		if not good:
			ok = false
			print("    said %s" % s)
	_check(ok and _log_slugs(shop).size() >= 6, "every line is an order, an oops, a count, a counted total or a thanks")
	_drop_scene(shop)
	await _idle(0.1)


# ============================= M3-3 attributes ===============================
# docs/specs/M3-3.md, "Tests to write first": colour, size and shape orders.
const M33_TABLE := {
	"corner_shop": [["balloon", "flower"], ["teddy", "cake", "hat", "fish"]],
	"fruit_stand": [["flower"], ["watermelon", "pineapple", "pear", "peach"]],
	"bakery": [["cupcake", "donut"], ["cake", "pie", "cookie", "pretzel"]],
	"toy_shop": [["balloon", "ball", "car"], ["teddy", "drum", "kite", "train"]],
	"pet_shop": [["bowl", "yarn"], ["turtle", "snail", "hamster", "bird"]],
}


func _m33_run() -> void:
	print("\n== M3-3 attributes ==")
	_test_attr_data()
	_test_attr_variant_sprite()
	_test_attr_texts()
	_test_attr_lines()
	_test_attr_pictures()
	_test_attr_colours_true()
	_test_attr_shapes()
	_test_attr_color_turns()
	_test_attr_size_turns()
	_test_attr_shape_turns()
	_test_attr_one_hand_over()
	_test_attr_bubble_layout()
	_test_attr_order_bubble()
	await _test_attr_hints_never_recolour()
	await _test_attr_small_stands()
	_test_attr_bot()
	await _test_attr_bot_observe_plain()
	await _test_attr_shop_per_skill()
	_test_attr_skill_mix()
	_check(true, "M3-3 section ran to its end")


func _attr_problems(edit: Callable) -> PackedStringArray:
	return _count_problems(edit)


# 1
func _test_attr_data() -> void:
	print("\n[attributes: the data]")
	var c := Content.shared()
	_check(c.source() == "files" and c.problems().is_empty(), "the shipped data has no problems (%s)" % str(c.problems()))
	var lists_ok := true
	for th in M33_TABLE:
		lists_ok = lists_ok and Array(c.theme_list(th, "color_items")) == M33_TABLE[th][0] and Array(c.theme_list(th, "size_items")) == M33_TABLE[th][1]
	_check(lists_ok, "the theme lists are the spec's table")
	var with_colors := []
	var all_ten := true
	for id in c.item_ids():
		var cols: Array = c.item(id).get("colors", [])
		if not cols.is_empty():
			with_colors.append(id)
			all_ten = all_ten and cols == Content.COLORS and String(c.item(id).get("variant_subject", "")).contains("{color}")
	_check(with_colors.size() == 8 and all_ten, "exactly eight things come in colours, each in all ten (%s)" % str(with_colors))
	var once := func(name: String, edit: Callable) -> void:
		var p := _attr_problems(edit)
		_check(p.size() == 1, "%s: one problem (%s)" % [name, str(p)])
	_check(_attr_problems(func(_t): pass).is_empty(), "the built-in tables have no problems")
	once.call("a colour outside the ten", func(t): t[0][3]["colors"] = ["red", "teal"])
	once.call("a variant_subject without {color}", func(t): t[0][3]["variant_subject"] = "a balloon")
	once.call("an unknown colour item", func(t): t[2][0]["color_items"] = ["balloon", "nope"])
	once.call("a colour item that has no colours", func(t): t[2][0]["color_items"] = ["apple"])
	once.call("a size item not sold", func(t): t[2][0]["size_items"] = ["teddy", "cookie"])
	once.call("a size item that is 'some'", func(t): t[2][0]["size_items"] = ["bread"])
	once.call("too few items and bad lists", func(t): t[2][0]["items"] = ["apple"]; t[2][0]["size_items"] = ["bread"]; t[2][0]["color_items"] = ["apple"])
	once.call("a colour name outside the ten", func(t): t[3]["color"]["levels"][0]["colors"] = ["red", "teal", "blue"])
	once.call("a bad form", func(t): t[3]["color"]["levels"][0]["form"] = "odd")
	once.call("same: more slots than colours", func(t): t[3]["color"]["levels"][0]["slots"] = 4)
	once.call("same: red and green count as one", func(t): t[3]["color"]["levels"][0]["colors"] = ["red", "green", "blue"])
	once.call("mixed: slots below 3", func(t): t[3]["color"]["levels"][2]["slots"] = 2)
	once.call("mixed: fewer than 2 colours", func(t): t[3]["color"]["levels"][2]["colors"] = ["red", "green"])
	once.call("size: fewer than 2 scales", func(t): t[3]["size"]["levels"][0]["scales"] = [1.0])
	once.call("size: too close", func(t): t[3]["size"]["levels"][0]["scales"] = [0.8, 1.0])
	once.call("size: slots not scales and other", func(t): t[3]["size"]["levels"][0]["slots"] = 3)
	once.call("a shape outside the six", func(t): t[3]["shape"]["levels"][0]["shapes"] = ["circle", "blob", "square"])
	once.call("shape: more slots than shapes", func(t): t[3]["shape"]["levels"][0]["slots"] = 4)
	once.call("slots above 8", func(t): t[3]["shape"]["levels"][2]["slots"] = 9)
	once.call("a level that is not a recipe", func(t): t[3]["shape"]["levels"][0] = 5)
	# M3-4: "sort" is checked now (its own rules); a skill no item has built yet stands in.
	_check(_attr_problems(func(t): t[3]["later"] = {"stretch_from": 0, "levels": [{"kinds": 2}]}).is_empty(), "a later skill without slots is not checked for them")
	var t := _count_tables()
	t[0].append({"id": "rocket", "name": "rocket", "plural": "rockets", "article": "a", "color": "", "shape": "", "subject": "a toy rocket"})
	var cc = Content.from_tables(t[0], t[1], t[2], t[3])
	_check(cc.problems().is_empty() and cc.item("rocket")["colors"] == [] and cc.item("rocket")["variant_subject"] == "", "a row with neither new key is sound and reads [] and \"\"")


# 2
func _test_attr_variant_sprite() -> void:
	print("\n[attributes: variant_sprite]")
	var c := Content.shared()
	_check(c.variant_sprite("balloon", "blue") == "item_balloon", "the balloon's own blue is its base picture")
	_check(c.variant_sprite("balloon", "red") == "item_balloon_red", "item_balloon_red")
	_check(c.variant_sprite("balloon", "") == "item_balloon" and c.variant_sprite("apple", "blue") == "item_apple", "no colour, or a thing without colours: the base")
	_check(c.variant_sprite("cupcake", "pink") == "item_cupcake_pink", "the cupcake has no colour of its own")


# 3
func _test_attr_texts() -> void:
	print("\n[attributes: the words]")
	var c := Content.shared()
	_check(c.color_order_text("balloon", "red") == "Can I have the red balloon, please?", "Can I have the red balloon, please?")
	_check(c.color_oops_text("balloon", "blue") == "Hee hee, that's the blue balloon!", "Hee hee, that's the blue balloon!")
	_check(c.size_order_text("teddy", "big") == "Can I have the big teddy, please?", "Can I have the big teddy, please?")
	_check(c.size_oops_text("teddy", "small") == "Hee hee, that's the small teddy!", "Hee hee, that's the small teddy!")
	_check(c.shape_order_text("star") == "Can I have a star, please?", "Can I have a star, please?")
	_check(c.shape_oops_text("square") == "Hee hee, that's a square!", "Hee hee, that's a square!")
	_check(c.color_order_text("yarn", "red") == "Can I have the red yarn, please?", "the red yarn")
	_check(c.size_order_text("bread", "big") == "" and c.color_order_text("apple", "blue") == "" and c.shape_order_text("blob") == "" and c.size_order_text("teddy", "middle") == "", "what it cannot say is \"\"")


# 4
func _test_attr_lines() -> void:
	print("\n[attributes: lines and manifests in step]")
	var c := Content.shared()
	var keys: Array = c.all_lines().keys()
	_check(keys.size() == 701 and LinesCls.load_table() == 705, "all_lines() 701, lines.json 705 (%d)" % keys.size())   # M3-4: two more by hand
	_check(keys.find("order_balloon_red") == 457 and keys.find("order_teddy_big") == 617 and keys.find("order_shape_circle") == 689,
		"the new rows in order (%d, %d, %d)" % [keys.find("order_balloon_red"), keys.find("order_teddy_big"), keys.find("order_shape_circle")])
	var root := ProjectSettings.globalize_path("res://").path_join("../tools/").simplify_path()
	var assets_csv := FileAccess.get_file_as_string(root.path_join("assets.csv"))
	var n := 0
	var re := RegEx.create_from_string("(?m)^(item_[a-z]+_(red|blue|yellow|green|orange|purple|pink|brown|black|white)|shape_[a-z]+),sprites,")
	n = re.search_all(assets_csv).size()
	_check(n == 80, "one assets.csv row per new variant and shape (%d)" % n)
	var sync = load(SYNC_PATH)
	var m: Dictionary = sync.missing_rows(c, "slug,dir,subject\n", "slug,voice,speed,text\n")
	var rows: PackedStringArray = m["assets"]
	_check(rows.has('item_ball_orange,sprites,"a single orange toy ball, one object, isolated on a plain flat background"'), "a variant row is worded from variant_subject")
	var own := false
	for r in rows:
		own = own or r.begins_with("item_ball_red,")
	_check(not own, "no row for a thing's own colour")
	var b := Content.builtin()
	var same := b.theme_list("corner_shop", "color_items") == c.theme_list("corner_shop", "color_items") and b.theme_list("corner_shop", "size_items") == c.theme_list("corner_shop", "size_items")
	for id in ["balloon", "flower"]:
		same = same and b.item(id)["colors"] == c.item(id)["colors"] and b.item(id)["variant_subject"] == c.item(id)["variant_subject"]
	for sk in ["color", "size", "shape"]:
		same = same and b.level_count(sk) == c.level_count(sk) and b.stretch_from(sk) == c.stretch_from(sk)
		for lv in range(1, c.level_count(sk) + 1):
			same = same and b.recipe(sk, lv) == c.recipe(sk, lv)
	_check(same, "Content.builtin() equals the files for the new lists, fields and skills")


# 5
func _test_attr_pictures() -> void:
	print("\n[attributes: a picture for every variant and shape]")
	var c := Content.shared()
	var slugs := []
	for id in SpriteArt.VARIANT_IDS:
		for col in Content.COLORS:
			slugs.append(c.variant_sprite(id, col))
	for sh in Content.SHAPES:
		slugs.append("shape_" + sh)
	var ok := slugs.size() == 86
	for sl in slugs:
		var tex := AssetLibrary.texture(sl)
		if AssetLibrary.sprite_path(sl) == "" or tex == null:
			ok = false
			print("    missing %s" % sl)
			continue
		var img := tex.get_image()
		if img.get_width() != 256 or img.get_height() != 256 or img.get_pixel(0, 0).a > 0.01:
			ok = false
			print("    %s is not 256 px square with a clear corner" % sl)
	_check(ok, "86 pictures, each 256 px square with a clear corner")
	var r: Dictionary = AssetCheckCls.report(Content.from_dir(Content.DIR))
	_check(r["sprites_wanted"] == 146 and r["sprites_found"] == 146, "AssetCheck wants and finds 146 sprites (133 after M3-3, 13 props with M3-4) (%d/%d)" % [r["sprites_found"], r["sprites_wanted"]])


func _parts_inside(parts: Array, lim: float) -> bool:
	for p in parts:
		var pts: PackedVector2Array = p["pts"] if p.has("pts") else PackedVector2Array(p["line"])
		for q in pts:
			if absf(q.x) > lim or absf(q.y) > lim:
				return false
	return true


# 6
func _test_attr_colours_true() -> void:
	print("\n[attributes: colours are true]")
	var ok := true
	var inside := true
	for id in SpriteArt.VARIANT_IDS:
		for col in Content.COLORS:
			var parts := SpriteArt.variant_parts(id, col)
			if SpriteArt.main_color_of(parts) != Palette.color(col) or Palette.nearest_name(SpriteArt.main_color_of(parts)) != col:
				ok = false
				print("    %s %s: main colour %s" % [id, col, SpriteArt.main_color_of(parts).to_html()])
			inside = inside and _parts_inside(parts, 1.05)
	_check(ok, "every one of the 80 is mainly its palette colour")
	_check(inside, "every part inside -1.05..1.05")
	var base := {"balloon": "blue", "ball": "red", "car": "orange", "flower": "pink", "bowl": "red", "yarn": "purple"}
	var base_ok := true
	for id in base:
		base_ok = base_ok and SpriteArt.main_color(id) == Palette.color(base[id])
	base_ok = base_ok and SpriteArt.main_color("cupcake") == SpriteArt.ICING and SpriteArt.main_color("donut") == SpriteArt.TAN
	_check(base_ok, "the base drawings answer main_color as before")
	var with_colors := []
	for id in Content.shared().item_ids():
		if not (Content.shared().item(id).get("colors", []) as Array).is_empty():
			with_colors.append(id)
	_check(with_colors == SpriteArt.VARIANT_IDS and SpriteArt.SHAPE_IDS == Content.SHAPES, "VARIANT_IDS are the items with colours; SHAPE_IDS are Content.SHAPES")
	_check(SpriteArt.variant_parts("apple", "blue").is_empty() and SpriteArt.variant_parts("balloon", "teal").is_empty(), "no variant for a thing without colours or an unknown colour")


# 7
func _test_attr_shapes() -> void:
	print("\n[attributes: the wooden pieces]")
	var ok := true
	for sh in Content.SHAPES:
		var parts := SpriteArt.shape_parts(sh)
		if parts.size() != 1 or parts[0]["col"] != SpriteArt.SHAPE_WOOD or bool(parts[0].get("bare", false)) or bool(parts[0].get("shine", false)):
			ok = false
			print("    %s: %s" % [sh, str(parts)])
			continue
		var box := BakeoffArtCls.bounds(parts[0]["pts"])
		ok = ok and _parts_inside(parts, 1.05) and absf(box.end.y - SpriteArt.SHAPE_FOOT) < 0.001
	_check(ok, "each piece is one plain part of SHAPE_WOOD, inside the box, standing at SHAPE_FOOT")
	var sq := BakeoffArtCls.bounds(SpriteArt.shape_parts("square")[0]["pts"])
	var re := BakeoffArtCls.bounds(SpriteArt.shape_parts("rectangle")[0]["pts"])
	_check(absf(sq.size.x - 1.5) < 0.01 and absf(sq.size.y - 1.5) < 0.01 and re.size.x >= 1.6 * re.size.y, "the square is 1.5 by 1.5, the rectangle at least 1.6 times wider than tall")
	_check(SpriteArt.shape_parts("nope").is_empty(), "an unknown shape has no parts")


func _keys_of(t) -> Array:
	return t.shelf.map(func(e): return e["key"])


# 8
func _test_attr_color_turns() -> void:
	print("\n[attributes: colour turns]")
	var c := Content.shared()
	var ok := true
	var no_rg := true
	var mixed_ok := true
	var same_ok := true
	for th in c.theme_ids():
		for lv in range(1, 5):
			var r := c.recipe("color", lv)
			for sd in range(1, 41):
				var t := TurnMaker.make("color", lv, c, th, _rng_of(sd))
				if t == null:
					ok = false
					continue
				var cols := []
				var things := {}
				for e in t.shelf:
					var k := String(e["key"])
					if k.contains("/"):
						cols.append(k.get_slice("/", 1))
						things[k.get_slice("/", 0)] = true
				no_rg = no_rg and not (cols.has("red") and cols.has("green"))
				var match_n := 0
				var sprite_ok := false
				for e in t.shelf:
					if e["key"] == t.wants[0]["key"]:
						match_n += 1
						sprite_ok = e["sprite"] == t.pictures[0]["sprite"]
				ok = ok and t.shelf.size() == int(r["slots"]) and match_n == 1 and sprite_ok and t.skill == "color" and t.base_hint == (lv == 1)
				if String(r["form"]) == "same":
					var distinct := {}
					for col in cols:
						distinct[col] = true
					var from_list := true
					for col in cols:
						from_list = from_list and (r["colors"] as Array).has(col)
					same_ok = same_ok and things.size() == 1 and cols.size() == t.shelf.size() and distinct.size() == cols.size() and from_list
				else:
					var others := 0
					for e in t.shelf:
						if not String(e["key"]).contains("/"):
							others += 1
							mixed_ok = mixed_ok and e["key"] != "orange" and c.theme_items(th).has(e["key"])
					mixed_ok = mixed_ok and cols.size() == 2 and cols[0] != cols[1] and others == 2
				var t2 := TurnMaker.make("color", lv, c, th, _rng_of(sd))
				same_ok = same_ok and t2.shelf == t.shelf and t2.wants == t.wants
	_check(ok, "shelf size is slots; exactly one entry matches; the bubble shows it")
	_check(no_rg, "never red and green on one shelf")
	_check(same_ok, "same: one thing, all colours different and from the recipe; same seed, same turn")
	_check(mixed_ok, "mixed: two of the thing in two colours, two other things of the shop, never the orange")
	var f := TurnMaker.make("color", 2, c, "toy_shop", _rng_of(3), {"item": "car", "color": "purple"})
	_check(f.wants[0]["key"] == "car/purple" and f.order_line == "order_car_purple" and f.pictures[0]["sprite"] == "item_car_purple", "forced item and colour are kept")
	var g := TurnMaker.make("color", 1, c, "toy_shop", _rng_of(3), {"item": "teddy", "color": "teal"})
	_check(g != null and ["balloon", "ball", "car"].has(String(g.wants[0]["key"]).get_slice("/", 0)), "a pin it cannot use is ignored")


# 9
func _test_attr_size_turns() -> void:
	print("\n[attributes: size turns]")
	var c := Content.shared()
	var ok := true
	var bubble_ok := true
	var other_ok := true
	for th in c.theme_ids():
		for lv in range(1, 4):
			var r := c.recipe("size", lv)
			var scales: Array = (r["scales"] as Array).duplicate()
			scales.sort()
			for sd in range(1, 41):
				var t := TurnMaker.make("size", lv, c, th, _rng_of(sd))
				if t == null:
					ok = false
					continue
				var key := String(t.wants[0]["key"])
				var size := key.get_slice("/", 1)
				ok = ok and (size == "big" or size == "small") and t.order_line == "order_%s_%s" % [key.get_slice("/", 0), size]
				var shelf_scales := []
				var others := 0
				for e in t.shelf:
					if String(e["key"]).contains("/"):
						shelf_scales.append(float(e["scale"]))
					else:
						others += 1
						other_ok = other_ok and is_equal_approx(float(e["scale"]), 0.8)
				shelf_scales.sort()
				ok = ok and shelf_scales == scales
				other_ok = other_ok and others == (1 if bool(r["other"]) else 0)
				var full := 0
				var pic_scales := []
				for pic in t.pictures:
					pic_scales.append(float(pic["scale"]))
					if not pic["faded"]:
						full += 1
						bubble_ok = bubble_ok and is_equal_approx(float(pic["scale"]), scales[-1] if size == "big" else scales[0])
				bubble_ok = bubble_ok and full == 1 and pic_scales == scales
				for i in t.shelf.size():
					if String(t.shelf[i]["key"]).ends_with("/middle"):
						ok = ok and t.again_lines(i).is_empty()
	_check(ok, "the scales are the recipe's; the want is big or small; the middle one has no naming line")
	_check(bubble_ok, "the bubble: one entry per scale, smallest first, only the wanted one full")
	_check(other_ok, "with other: one different thing at 0.8")


func _square_rect_ok(t) -> bool:
	var sq := _slot_of(t, "shape/square")
	var re := _slot_of(t, "shape/rectangle")
	if sq < 0 or re < 0:
		return true
	var z := ZonesCls.new(t.shelf.size(), 0.22, 0.33)
	return is_equal_approx(z.slot_center(sq).y, z.slot_center(re).y) and absi(sq - re) == 1


# 10
func _test_attr_shape_turns() -> void:
	print("\n[attributes: shape turns]")
	var c := Content.shared()
	var ok := true
	var l1 := true
	var side := true
	for lv in range(1, 4):
		var r := c.recipe("shape", lv)
		for sd in range(1, 41):
			var t := TurnMaker.make("shape", lv, c, "bakery", _rng_of(sd))
			var seen := {}
			for e in t.shelf:
				var sh := String(e["key"]).get_slice("/", 1)
				ok = ok and not seen.has(sh) and (r["shapes"] as Array).has(sh) and e["sprite"] == "shape_" + sh
				seen[sh] = true
			ok = ok and t.shelf.size() == int(r["slots"]) and seen.has(String(t.wants[0]["key"]).get_slice("/", 1))
			if lv == 1:
				var ks := seen.keys()
				ks.sort()
				l1 = l1 and ks == ["circle", "square", "triangle"]
			if lv == 3:
				var sq := _slot_of(t, "shape/square")
				side = side and _slot_of(t, "shape/rectangle") == (sq ^ 1)
	_check(ok, "shapes distinct, from the recipe, and the wanted one is on the shelf")
	_check(l1, "L1 is always circle, square, triangle")
	_check(side, "L3: the square and the rectangle in s and s ^ 1")
	var tb := _count_tables()
	var five := true
	for n in [3, 5, 7]:
		tb = _count_tables()
		tb[3]["shape"]["levels"][2]["slots"] = n
		tb[3]["shape"]["levels"][2]["shapes"] = ["circle", "square", "triangle", "star", "heart", "rectangle", "square", "circle"].slice(0, 6)
		if n == 7:
			continue   # six shapes cannot fill seven places
		var cc = Content.from_tables(tb[0], tb[1], tb[2], tb[3])
		for sd in range(1, 81):
			var t := TurnMaker.make("shape", 3, cc, "corner_shop", _rng_of(sd), {"shape": "square"})
			five = five and _square_rect_ok(t)
	_check(five, "with three or five places the square and the rectangle still stand side by side in one row")


# 11
func _test_attr_one_hand_over() -> void:
	print("\n[attributes: one hand-over ends each]")
	var c := Content.shared()
	var ok := true
	for sk in ["color", "size", "shape"]:
		var act = _count_activity(["find", "find", "find"])
		var t := TurnMaker.make(sk, 1, c, "corner_shop", _rng_of(11))
		act.force_turn(t)
		var right := _slot_of(t, String(t.wants[0]["key"]))
		var wrong := -1
		for i in t.shelf.size():
			if i != right:
				wrong = i
		var oops := String(t.shelf[wrong]["oops"])
		ok = ok and act.place(wrong, 0) == "again" and (oops == "" or act.again_lines(wrong) == PackedStringArray([oops]))
		act.place(wrong, 0)
		act.place(wrong, 0)
		ok = ok and int(act.hint()["strength"]) == 3
		ok = ok and act.place(right, 0) == "correct"
		if not ok:
			print("    %s failed" % sk)
	_check(ok, "wrong: again with its own oops, three wrong bring strength 3; right: correct")
	var one := false
	for sd in range(100, 140):
		var act = _count_activity(["find", "color", "count", "find"], sd, "corner_shop", {"fixed_level": 1})
		var guard := 0
		while act.turn() < 2 and guard < 40:
			guard += 1
			var t = act.current_turn()
			if t == null:
				act.place(act.model().order_slot(), 0)
			else:
				act.place(t.hint_slots()[0], 0)
		var ct = act.current_turn()
		if ct != null and ct.skill == "count" and int(ct.wants[0]["count"]) == 1:
			one = true
	_check(one, "after a colour turn, counting may ask for one")


# 12
func _test_attr_bubble_layout() -> void:
	print("\n[attributes: BubbleLayout.place]")
	var p3 := BubbleLayout.place([{"sprite": "a", "count": 3}])
	var ok := p3.size() == 3
	for i in p3.size():
		ok = ok and (p3[i]["center"] as Vector2).is_equal_approx(BubbleLayout.picture_centers(3)[i]) and is_equal_approx(p3[i]["size"], BubbleLayout.picture_scale(3))
	_check(ok, "one entry of three is today's pattern")
	var p8 := BubbleLayout.place([{"sprite": "a", "count": 8}])
	_check(p8.size() == 8 and (p8[5]["center"] as Vector2).is_equal_approx(Vector2(0.1, 0.7)) and is_equal_approx(p8[0]["size"], 0.30), "one entry of eight is the ten-pattern")
	var two := BubbleLayout.place([{"sprite": "a", "scale": 0.6}, {"sprite": "a", "scale": 1.0}])
	_check(two.size() == 2 and is_equal_approx(two[0]["center"].x, 0.25) and is_equal_approx(two[1]["center"].x, 0.75) and is_equal_approx(two[0]["size"], 0.62 * 0.6) and is_equal_approx(two[1]["size"], 0.62), "two entries: x 0.25 and 0.75, 0.62 x scale")
	var three := BubbleLayout.place([{"sprite": "a", "scale": 0.5}, {"sprite": "a", "scale": 0.75}, {"sprite": "a"}])
	_check(three.size() == 3 and is_equal_approx(three[0]["center"].x, 1.0 / 6.0) and is_equal_approx(three[1]["center"].x, 0.5) and is_equal_approx(three[2]["center"].x, 5.0 / 6.0) and is_equal_approx(three[2]["size"], 0.48), "three entries: x 1/6, 1/2, 5/6, 0.48 x scale")
	var st := BubbleLayout.place([{"sprite": "a", "count": 2}, {"sprite": "b", "count": 1}])
	_check(st.size() == 3 and (st[0]["center"] as Vector2).is_equal_approx(Vector2(0.25, 0.25)) and (st[1]["center"] as Vector2).is_equal_approx(Vector2(0.25, 0.75)) and (st[2]["center"] as Vector2).is_equal_approx(Vector2(0.75, 0.5)), "two stacked on the left, one in the middle right")
	_check(BubbleLayout.place([]).is_empty(), "no entries: nothing")


# 13
func _test_attr_order_bubble() -> void:
	print("\n[attributes: the bubble draws sizes and colours]")
	var c := Content.shared()
	var b := OrderBubbleCls.new()
	var t := TurnMaker.make("size", 1, c, "toy_shop", _rng_of(1), {"item": "teddy", "size": "big"})
	b.show_prompt(t.prompt(1))
	var pics := b.shown_pictures()
	_check(pics.size() == 2 and is_equal_approx(pics[0]["alpha"], 0.3) and is_equal_approx(pics[1]["alpha"], 1.0), "the small one pale, the big one full (%s)" % str(pics))
	_check(pics.size() == 2 and absf(pics[0]["size"] / pics[1]["size"] - 0.6) < 0.01 and b.shown_got() == 0 and not b.fills(), "sizes in the ratio of the scales; nothing counts as got")
	b.show_prompt(TurnMaker.make("color", 1, c, "toy_shop", _rng_of(1)).prompt(1))
	_check(b.shown_pictures().size() == 1 and is_equal_approx(b.shown_pictures()[0]["alpha"], 1.0), "a colour order: one full picture")
	b.setup(Vector2(200, 200), Vector2(0, 150))
	b.show_prompt(TurnMaker.make("size", 3, c, "pet_shop", _rng_of(1), {"item": "turtle", "size": "small"}).prompt(1))
	var col := (200.0 - 2.0 * OrderBubbleCls.INSET_PX) / 3.0
	var narrow_ok := true
	var p3 := b.shown_pictures()
	for p in p3:
		narrow_ok = narrow_ok and p["size"] <= 0.9 * col + 0.01
	_check(p3.size() == 3 and narrow_ok and absf(p3[0]["size"] / p3[2]["size"] - 0.5) < 0.01, "a narrow bubble: no picture wider than 0.9 of a column, ratio kept")
	b.free()


func _attr_shop(skill: String, level: int, forced: Dictionary, auto := true) -> Array:
	var made: Array = await _depth_shop("drag")
	var shop = made[0]
	var fake := FakeSpeech.new()
	fake.auto = auto
	var audio: ShopAudio = shop.audio()
	audio.set_clip_lookup(_no_clips)
	audio.set_speech_backend(fake)
	var t := TurnMaker.make(skill, level, Content.shared(), shop.session().theme_id(), _rng_of(SEED), forced)
	shop.session().current().force_turn(t)
	audio.stop_speech()
	audio.clear_spoken_log()
	shop._show_turn()
	return [shop, made[1], fake, t]


# 13b
func _test_attr_hints_never_recolour() -> void:
	print("\n[attributes: hints never recolour]")
	var made := await _attr_shop("color", 1, {"item": "balloon", "color": "red"})
	var shop = made[0]
	var t = made[3]
	shop._animate_idle(0.0)
	var src: int = shop.help_look()["source"]
	_check(shop.shelf_sprite(src).modulate == Color.WHITE, "L1: the hinted balloon is white")
	var right := _slot_of(t, "balloon/red")
	var wrong: int = (right + 1) % t.shelf.size()
	var white_after := true
	for k in 3:
		shop._on_item_released(wrong, 0)
		await _count_wait(0.5)
		shop._animate_idle(0.0)
		if k >= 1:
			for i in t.shelf.size():
				var m: Color = shop.shelf_sprite(i).modulate
				white_after = white_after and m.r == 1.0 and m.g == 1.0 and m.b == 1.0
	_check(white_after and shop.shelf_sprite(shop.help_look()["source"]).modulate == Color.WHITE, "after two and three wrong offers every shelf sprite keeps r, g and b at 1")
	_drop_scene(shop)
	await _idle(0.1)
	var ms := await _attr_shop("size", 1, {"item": "teddy", "size": "small"})
	var s2 = ms[0]
	var t2 = ms[3]
	var big := _slot_of(t2, "teddy/big")
	var small := _slot_of(t2, "teddy/small")
	for k in 3:
		s2._on_item_released(big, 0)
		await _count_wait(0.5)
	await _count_wait(0.6)
	s2._animate_idle(0.0)
	_check(s2.shelf_sprite(big).scale.x > s2.shelf_sprite(small).scale.x, "at strength 3 the stepped-back big teddy is still bigger than the small one")
	_drop_scene(s2)
	await _idle(0.1)


# 13c
func _test_attr_small_stands() -> void:
	print("\n[attributes: a small thing stands on its board]")
	var made := await _attr_shop("size", 1, {"item": "teddy", "size": "big"})
	var shop = made[0]
	var t = made[3]
	await _count_wait(0.3)
	ViewClockCls.freeze(0.0)
	shop._animate_idle(0.0)
	shop._animate_depth(0.0)
	var small := _slot_of(t, "teddy/small")
	var big := _slot_of(t, "teddy/big")
	var edge := func(i: int) -> float:
		var spr: Sprite2D = shop.shelf_sprite(i)
		return spr.position.y + spr.texture.get_height() * spr.scale.y * 0.5 - sin(float(i)) * 6.0
	_check(absf(edge.call(small) - edge.call(big)) <= 1.0, "the bottom edges are level (%.1f, %.1f)" % [edge.call(small), edge.call(big)])
	var inside := true
	for i in [small, big]:
		inside = inside and shop._zones.slot_rect(i).has_point(shop.shelf_sprite(i).position / shop.DESIGN)
	_check(inside, "each picture's centre is inside its slot's hit box")
	var sh_s: Sprite2D = shop.shelf_shadow(small)
	var sh_b: Sprite2D = shop.shelf_shadow(big)
	_check(absf(sh_s.position.y - sh_b.position.y) <= 1.5 and sh_s.scale.x < sh_b.scale.x, "the shadows at one height, the small one's narrower")
	var at: Vector2 = shop._zones.slot_center(small)
	_check(shop._zones.slot_at(at) == small if shop._zones.has_method("slot_at") else shop._zones.slot_rect(small).has_point(at), "a press at the slot centre of the small one finds it")
	var carried := func(i: int) -> float:
		shop._held_slot = i
		shop._carry_slot = i
		shop._carry_frozen = true
		shop._carry.snap(true)
		shop._animate_depth(0.0)
		var w: float = shop.shelf_shadow(i).scale.x
		shop._carry.snap(false)
		shop._held_slot = -1
		shop._carry_slot = -1
		return w
	var ws: float = carried.call(small)
	var wb: float = carried.call(big)
	_check(absf(ws / wb - 0.6) < 0.01, "carried, the small teddy's shadow is 0.6 of the big one's (%.3f)" % (ws / wb))
	ViewClockCls.unfreeze()
	_drop_scene(shop)
	await _idle(0.1)


# 14
func _test_attr_bot() -> void:
	print("\n[attributes: the bot sees sizes]")
	var Brain = load(BOT_BRAIN_PATH)
	var obs := {"screen": "shop", "busy": false, "attracting": false, "mode": "drag", "held": -1,
		"prompt": ["item_teddy", "item_teddy"], "wanted": [{"sprite": "item_teddy", "scale": 1.0}],
		"sources": [{"slot": 0, "sprite": "item_teddy", "scale": 0.6, "at": Vector2(0.5, 0.3), "blocked": false},
			{"slot": 1, "sprite": "item_teddy", "scale": 1.0, "at": Vector2(0.7, 0.3), "blocked": false}],
		"dest_at": Vector2(0.15, 0.55)}
	var b = Brain.new(1, 0.0)
	var a: Dictionary = b.next_action(obs)
	_check(a.get("kind") == "drag" and (a["from"] as Vector2).is_equal_approx(Vector2(0.7, 0.3)), "the brain carries the big teddy")
	var wrong := false
	var b2 = Brain.new(3, 0.5)
	for k in 40:
		var a2: Dictionary = b2.next_action(obs)
		wrong = wrong or (a2.get("kind") == "drag" and (a2["from"] as Vector2).is_equal_approx(Vector2(0.5, 0.3)))
	_check(wrong, "with mistakes it sometimes offers the other size")
	var old := obs.duplicate(true)
	old.erase("wanted")
	old["prompt"] = ["item_teddy"]
	var b3 = Brain.new(1, 0.0)
	_check(b3.next_action(old).get("kind") == "drag", "an observation without wanted behaves as before")


func _test_attr_bot_observe_plain() -> void:
	print("\n[attributes: bot_observe on a plain turn]")
	var made: Array = await _depth_shop("drag")
	var shop = made[0]
	var o: Dictionary = shop.bot_observe()
	var ok := true
	for s in o["sources"]:
		ok = ok and is_equal_approx(float(s["scale"]), 1.0)
	_check(ok and o["wanted"].size() == 1 and o["wanted"][0]["sprite"] == shop.bubble().shown_sprites()[0], "every source at 1.0, wanted is the one bubble picture")
	_drop_scene(shop)
	await _idle(0.1)


# 15
func _test_attr_shop_per_skill() -> void:
	print("\n[attributes: the shop plays each kind]")
	var forced := {"color": {"item": "balloon", "color": "red"}, "size": {"item": "teddy", "size": "small"}, "shape": {"shape": "star"}}
	for sk in ["color", "size", "shape"]:
		var made := await _attr_shop(sk, 1, forced[sk])
		var shop = made[0]
		var t = made[3]
		var right := _slot_of(t, String(t.wants[0]["key"]))
		var wrong: int = (right + 1) % t.shelf.size()
		var scales_ok := true
		for i in t.shelf.size():
			scales_ok = scales_ok and is_equal_approx(shop._drawn_scale_at(i), float(t.shelf[i]["scale"]))
		_check(scales_ok, "%s: shelf sprites have the entry scales" % sk)
		var o: Dictionary = shop.bot_observe()
		_check(o["wanted"].size() == 1 and o["wanted"][0]["sprite"] == t.shelf[right]["sprite"] and is_equal_approx(float(o["wanted"][0]["scale"]), float(t.shelf[right]["scale"])), "%s: bot_observe wants the right one" % sk)
		var oops := String(t.shelf[wrong]["oops"])
		shop._on_item_released(wrong, 0)
		await _count_wait(0.5)
		var log := _log_slugs(shop)
		_check(log.size() >= 2 and log[0] == t.order_line and log[-2] == oops and log[-1] == t.order_line, "%s: a wrong one says its oops, then the order again (%s)" % [sk, str(log)])
		shop.audio().clear_spoken_log()
		await _count_hand(shop, right)
		log = _log_slugs(shop)
		_check(log.size() >= 1 and log[0] == "thanks", "%s: the right one is thanked (%s)" % [sk, str(log)])
		var back: bool = shop.session().current().current_turn() == null and shop._shelf_sprites.size() == 6
		for i in shop._shelf_sprites.size():
			back = back and is_equal_approx(shop._drawn_scale_at(i), 1.0)
		_check(back, "%s: after the turn the plain shelf of six is back at full size" % sk)
		_drop_scene(shop)
		await _idle(0.1)


# 16
func _test_attr_skill_mix() -> void:
	print("\n[attributes: the shipped mix]")
	var cfg = GameConfigCls.new().load_from("res://config.cfg")
	var b := SkillMix.block(10, cfg.order_skills)
	_check(b[1] == "count" and b[3] == "color" and b[5] == "size" and b[7] == "shape", "turns 1, 3, 5, 7: count, color, size, shape (%s)" % str(b))


# ============================ M5-2a tablet manners ============================
# docs/specs/M5-2a.md, built early (its section 0): no panel halves.
const AWAKE_CLOCK_PATH := "res://input/awake_clock.gd"


func _m52a_run() -> void:
	print("\n== M5-2a tablet manners ==")
	var ok := ResourceLoader.exists(AWAKE_CLOCK_PATH)
	_check(ok, "awake_clock.gd exists")
	if not ok:
		return
	_test_tablet_project()
	_test_tablet_hub_signals()
	_test_tablet_release_all()
	_test_tablet_hub_touch()
	await _test_tablet_shop_carry()
	await _test_tablet_shop_came_back()
	await _test_tablet_shop_clocks()
	await _test_tablet_shop_back()
	await _test_tablet_shop_counting()
	await _test_tablet_shop_hand_over()
	await _test_tablet_shop_closing_wait()
	await _test_tablet_title_closing()
	_test_tablet_awake()
	_test_tablet_voice_looks()
	_test_tablet_pick_voice()
	_test_tablet_source()
	await _test_tablet_title_waits_for_voice()
	print("  end of M5-2a")


func _test_tablet_project() -> void:
	print("\n[M5-2a 1 project settings]")
	var o = ProjectSettings.get_setting("display/window/handheld/orientation")
	_check(typeof(o) == TYPE_INT and o == 4, "orientation is the int 4 (got %s of type %d)" % [str(o), typeof(o)])
	_check(o == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "4 is SCREEN_SENSOR_LANDSCAPE")
	_check(ProjectSettings.get_setting("application/config/quit_on_go_back") == false, "quit_on_go_back is false")
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility", "rendering_method is gl_compatibility")
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile") == "gl_compatibility", "rendering_method.mobile is gl_compatibility")
	_check(ProjectSettings.get_setting("audio/general/text_to_speech", false) == true, "text_to_speech is still true")
	_check(quit_on_go_back == false, "the running tree does not quit on Back")


func _test_tablet_hub_signals() -> void:
	print("\n[M5-2a 2 hub: back, away, back again]")
	InputHubCls.shutdown()
	var hub = InputHubCls.install(self, StepProvider.new())
	var n := {"back": 0, "away": 0, "came": 0}
	hub.back_pressed.connect(func() -> void: n["back"] += 1)
	hub.went_away.connect(func() -> void: n["away"] += 1)
	hub.came_back.connect(func() -> void: n["came"] += 1)
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(n["came"] == 0 and not hub.is_away(), "RESUMED with no pause before it emits nothing")
	hub.notify_for_test(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check(n["back"] == 1 and n["away"] == 0 and n["came"] == 0, "GO_BACK emits back_pressed once and nothing else")
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(n["away"] == 1 and hub.is_away(), "PAUSED then FOCUS_OUT: went_away once, is_away()")
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_check(n["came"] == 1 and not hub.is_away(), "RESUMED then FOCUS_IN: came_back once")
	InputHubCls.shutdown()


func _test_tablet_release_all() -> void:
	print("\n[M5-2a 3 TouchProvider.release_all]")
	var tp := TouchProviderCls.new(Vector2(1000, 1000))
	tp.start()
	tp.release_all()
	_check(tp.poll() == null, "with nothing down: nothing")
	tp.feed_event(_touch(0, Vector2(400, 500), true))
	tp.poll()
	tp.release_all()
	var lift = tp.poll()
	_check(lift != null and not lift.down and is_equal_approx(lift.x, 0.4) and is_equal_approx(lift.y, 0.5), "finger 0 down at (0.4, 0.5): one lift there")
	_check(tp.poll() == null, "then null")
	tp.feed_event(_drag(0, Vector2(600, 500)))
	_check(tp.poll() == null, "a drag of finger 0 after that gives nothing")
	tp.feed_event(_touch(0, Vector2(600, 500), false))
	_check(tp.poll() == null, "its real lift gives nothing either")
	tp.feed_event(_touch(0, Vector2(300, 300), true))
	var press = tp.poll()
	_check(press != null and press.down and is_equal_approx(press.x, 0.3), "a new press of finger 0 gives a press")
	# After a drag the lift is where the finger was last.
	tp.feed_event(_drag(0, Vector2(700, 200)))
	tp.release_all()
	tp.poll()
	var lift2 = tp.poll()
	_check(lift2 != null and not lift2.down and is_equal_approx(lift2.x, 0.7) and is_equal_approx(lift2.y, 0.2), "after a drag the lift is at the last position")
	# Call: a finger that stayed down through release_all and then presses again
	# without lifting cannot happen (Android sends a press only after a lift).


func _test_tablet_hub_touch() -> void:
	print("\n[M5-2a 4 hub + touch: PAUSED lifts the finger]")
	InputHubCls.shutdown()
	var tp := TouchProviderCls.new(Vector2(1000, 1000))
	var hub = InputHubCls.install(self, tp)
	tp.feed_event(_touch(0, Vector2(400, 500), true))
	hub.drain()
	_check(hub.last().down, "a finger is down")
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	var got: Array = hub.drain()
	_check(got.size() == 1 and not got[0].down, "draining gives a lift")
	# The same through a Recorder.
	InputHubCls.shutdown()
	var tp2 := TouchProviderCls.new(Vector2(1000, 1000))
	var hub2 = InputHubCls.install(self, RecorderCls.new(tp2, "user://m52a_test.jsonl"))
	tp2.feed_event(_touch(0, Vector2(400, 500), true))
	hub2.drain()
	hub2.notify_for_test(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var got2: Array = hub2.drain()
	_check(got2.size() == 1 and not got2[0].down, "wrapped in a Recorder: a lift too")
	InputHubCls.shutdown()


func _test_tablet_shop_carry() -> void:
	print("\n[M5-2a 5 shop: Home while carrying]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	var sp: StepProvider = ctx[1]
	var fake: FakeSpeech = ctx[2]
	shop.set_process(false)
	var slot: int = shop.model().order_slot()
	var c: Vector2 = shop._zones.slot_center(slot)
	var cust := _customer_point(shop._zones)
	_help_touch(shop, sp, c.x, c.y, true)
	_help_touch(shop, sp, cust.x, cust.y, true)
	_check(shop._select.held_slot() == slot and shop._held_slot == slot, "she is carrying the right thing over the customer")
	shop.audio().say("thanks", 1)   # something waiting behind the order
	var till: int = shop.session().till()
	var n := _slugs(shop).size()
	var cues: int = shop.audio().cue_log().size()
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(shop._select.held_slot() == -1 and shop._held_slot == -1, "went_away: nothing is held")
	_check(shop.session().till() == till, "the till is unchanged")
	_check(not shop.audio().is_speaking() and shop.audio().waiting_count() == 0 and fake.stopped >= 1, "the spoken queue is empty and the voice was stopped")
	_check(not Array(shop.audio().cue_log().slice(cues)).has("boing"), "no boing was asked for")
	_help_touch(shop, sp, cust.x, cust.y, false)
	_check(shop.session().till() == till and shop.model().wrong_attempts() == 0, "the lift that follows delivers nothing")
	_check(_slugs(shop).size() == n, "and repeats nothing")
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	# The thing floats home and settles upright.
	await _idle(0.6)
	shop._process(0.25)
	shop._process(0.25)
	_check(shop.shelf_sprite(slot).position.distance_to(shop._rest_pos(slot)) < 12.0 and is_zero_approx(shop.shelf_sprite(slot).rotation) and shop._carry_slot == -1,
		"the thing is back on the shelf, upright")
	fake.finish()
	_help_touch(shop, sp, c.x, c.y, true)
	_check(shop._select.held_slot() == slot, "after the lift while away, her first press grabs it")
	_help_touch(shop, sp, c.x, c.y, false)
	_drop_fixture(shop)

	# No finger down at went_away.
	ctx = await _help_shop({"hint_glow": "off"})
	shop = ctx[0]
	sp = ctx[1]
	fake = ctx[2]
	shop.set_process(false)
	slot = shop.model().order_slot()
	c = shop._zones.slot_center(slot)
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_help_touch(shop, sp, c.x, c.y, true)
	_check(shop._select.held_slot() == slot, "no finger down at went_away: her first press after came_back grabs the thing")
	_drop_fixture(shop)

	# A finger down through the whole time away (a provider that is not touch).
	ctx = await _help_shop({"hint_glow": "off"})
	shop = ctx[0]
	sp = ctx[1]
	shop.set_process(false)
	slot = shop.model().order_slot()
	c = shop._zones.slot_center(slot)
	_help_touch(shop, sp, c.x, c.y, true)
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	_help_touch(shop, sp, c.x, c.y, true)
	_check(shop._select.held_slot() == -1, "a finger still down at came_back grabs nothing")
	_help_touch(shop, sp, c.x, c.y, false)
	_help_touch(shop, sp, c.x, c.y, true)
	_check(shop._select.held_slot() == slot, "after it lifts, a new press grabs")
	_drop_fixture(shop)

	# tap_tap: a thing held between taps goes home too.
	var pair: Array = await _depth_shop("tap_tap", {"hint_glow": "off"})
	shop = pair[0]
	sp = pair[1]
	shop.set_process(false)
	slot = shop.model().order_slot()
	c = shop._zones.slot_center(slot)
	_help_touch(shop, sp, c.x, c.y, true)
	_help_touch(shop, sp, c.x, c.y, false)
	_check(shop._select.held_slot() == slot, "tap_tap: a thing is held between taps")
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(shop._select.held_slot() == -1 and shop._held_slot == -1, "tap_tap: went_away sends it home")
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	_drop_fixture(shop)


func _test_tablet_shop_came_back() -> void:
	print("\n[M5-2a 6 shop: coming back says the order again]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	var fake: FakeSpeech = ctx[2]
	shop.set_process(false)
	fake.finish()
	var hub = shop._hub
	var n := _slugs(shop).size()
	var pulses: int = shop.bubble().pulse_count()
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(_slugs(shop).size() == n, "went_away says nothing")
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	var said := _slugs(shop)
	_check(said.size() == n + 1 and said[-1] == "order_" + shop.model().order_item(), "came_back: the current order once more")
	_check(shop.bubble().pulse_count() == pulses + 1, "and the bubble pulsed")
	# Calls where the spec is silent: nothing is said into a hand-over or the attract pause.
	fake.finish()
	shop._busy = true
	n = _slugs(shop).size()
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(_slugs(shop).size() == n, "during a hand-over came_back says nothing")
	shop._busy = false
	shop._attract.notice_absent()
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(_slugs(shop).size() == n, "in the attract pause came_back says nothing (the waking touch will)")
	get_root().remove_child(shop)
	_check(hub.went_away.get_connections().is_empty() and hub.came_back.get_connections().is_empty(), "a shop that left the tree no longer listens to the hub")
	shop.free()
	InputHubCls.shutdown()


func _test_tablet_shop_clocks() -> void:
	print("\n[M5-2a 7 shop: no clock runs while away]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	var fake: FakeSpeech = ctx[2]
	shop.set_process(false)
	fake.finish()
	shop._attract.notice_activity()
	var n := _slugs(shop).size()
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _help_step(shop, 60.0, fake)
	_check(not shop._attract.is_attracting(), "60 s away: no attract pause")
	_check(_slugs(shop).size() == n and shop._help.quiet_step() == 0, "no quiet repeat, no wiggle")
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	fake.finish()
	# The first frame back carries the time away as its delta (Android).
	shop._process(300.0)
	_check(not shop._attract.is_attracting() and shop._help.quiet_step() == 0, "the first frame back does not count the time away")
	await _help_step(shop, 7.75, fake)
	var m := _slugs(shop).size()
	# Home just before the quiet repeat was due: back, the order is said once, not twice.
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	fake.finish()
	await _help_step(shop, 1.0, fake)
	_check(_slugs(shop).size() == m + 1, "back just before a quiet repeat was due: the order once, not twice")
	await _help_step(shop, 8.0, fake)
	_check(shop._help.quiet_step() >= 1 and _slugs(shop).size() == m + 2, "after that the quiet clock runs again")
	_drop_fixture(shop)


func _test_tablet_shop_back() -> void:
	print("\n[M5-2a 8 shop: Back does nothing]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	shop.set_process(false)
	var n := _slugs(shop).size()
	var cues: int = shop.audio().cue_log().size()
	var speaking: bool = shop.audio().is_speaking()
	shop._hub.notify_for_test(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	shop._process(0.25)
	_check(_slugs(shop).size() == n and shop.audio().cue_log().size() == cues and shop.audio().is_speaking() == speaking,
		"back_pressed: nothing said, no sound, the order goes on")
	_check(not shop.closing_asked() and shop.is_inside_tree(), "the shop is still there")
	_drop_fixture(shop)


func _test_tablet_title_closing() -> void:
	print("\n[M5-2a 9 title and closing]")
	SessionState.theme_id = ""
	var b := _first_button()
	var sp := StepProvider.new()
	var title := _hub_scene("res://scenes/title.tscn", sp)
	await process_frame
	title.set_process(false)
	var hub = title._hub
	hub.notify_for_test(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	title._process(0.1)
	_check(title.requested_scene == "" and title._chosen == -1 and title.is_inside_tree(), "title: back_pressed leaves the title where it is")
	sp.samples = [_pt(0.5, 0.98, true)]
	sp.start()
	title._process(0.1)
	_check(title._chosen == -1, "a press off any button chooses nothing")
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(not title.audio().is_speaking(), "title: went_away stops the invitation")
	var said: int = title.audio().spoken_log().size()
	for i in 40:
		title._process(0.5)
	_check(title.audio().spoken_log().size() == said, "title: 20 s away, the invitation is not said again")
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	sp.samples = [_pt(b.x, b.y, true)]
	sp.start()
	title._process(0.1)
	title._process(0.1)
	_check(title._chosen == -1 and SessionState.theme_id == "", "title: a press from before went_away, still down at came_back, starts nothing when it slides onto a button")
	sp.samples = [_pt(b.x, b.y, false)]
	sp.start()
	title._process(0.1)
	sp.samples = [_pt(b.x, b.y, true)]
	sp.start()
	title._process(0.1)
	_check(title._chosen == 0, "title: after a lift, a new press chooses")
	_drop_scene(title)

	var sp2 := StepProvider.new()
	var closing := _hub_scene("res://scenes/closing.tscn", sp2)
	await process_frame
	closing.set_process(false)
	hub = closing._hub
	hub.notify_for_test(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	closing._process(0.1)
	_check(closing.requested_scene == "", "closing: back_pressed leaves the closing screen where it is")
	# On the closing screen every press but one in the grown-up corner replays,
	# so the press "from before" begins there.
	sp2.samples = [_pt(0.97, 0.03, true)]
	sp2.start()
	closing._process(0.1)
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	sp2.samples = [_pt(0.5, 0.6, true)]
	sp2.start()
	closing._process(0.1)
	closing._process(0.1)
	_check(closing.requested_scene == "", "closing: a press from before went_away starts nothing when it slides onto the replay target")
	_drop_scene(closing)


func _test_tablet_awake() -> void:
	print("\n[M5-2a 10 AwakeClock and the hub's screen keeper]")
	var AC = load(AWAKE_CLOCK_PATH)
	var c = AC.new(180)
	_check(c.keep_on(), "on at 0 s")
	c.tick(179.0)
	_check(c.keep_on(), "on at 179 s")
	c.tick(2.0)
	_check(not c.keep_on(), "off at 181 s")
	c.touched()
	_check(c.keep_on(), "touched: on")
	var never = AC.new(0)
	never.tick(100000.0)
	_check(never.keep_on(), "AwakeClock(0) never turns off")
	var short = AC.new(5)
	short.tick(29.0)
	_check(short.keep_on(), "5 is clamped up to 30")
	_check(is_equal_approx(GameConfigCls.new().load_from("res://config.cfg").screen_awake_seconds, 180.0), "the knob screen_awake_seconds is 180")

	InputHubCls.shutdown()
	var sp := StepProvider.new()
	var hub = InputHubCls.install(self, sp)
	hub._awake = AC.new(180)
	var calls: Array = []
	hub._screen_keeper = func(v: bool) -> void: calls.append(v)
	hub._force_mobile = true
	for i in 179:
		hub._process(1.0)
		hub.drain()
	_check(calls.is_empty(), "179 quiet seconds: the keeper was not called")
	hub._process(1.0)
	hub._process(1.0)
	_check(calls == [false], "181 quiet seconds: called once with false")
	for i in 60:
		hub._process(1.0)
		hub.drain()
	_check(calls == [false], "never again while quiet")
	sp.samples = [_pt(0.5, 0.5, true)]
	sp.start()
	hub.drain()
	_check(calls == [false, true], "the next touch: called once with true")
	for i in 30:
		hub._process(1.0)
	_check(calls == [false, true], "and not again")
	InputHubCls.shutdown()

	var hub2 = InputHubCls.install(self, StepProvider.new())
	hub2._awake = AC.new(180)
	var calls2: Array = []
	hub2._screen_keeper = func(v: bool) -> void: calls2.append(v)
	for i in 400:
		hub2._process(1.0)
	_check(calls2.is_empty(), "without _force_mobile the keeper is never called")
	InputHubCls.shutdown()


class FakeVoices extends RefCounted:
	var now := 0.0
	var looks: Array = []      # the times of every look
	var answer: Array = []
	func clock() -> float:
		return now
	func voices() -> Array:
		looks.append(now)
		return answer


func _fake_device(fv: FakeVoices, tablet: bool) -> ShopAudio.DeviceSpeech:
	var d := ShopAudio.DeviceSpeech.new("", 80)
	d._clock = fv.clock
	d._voices = fv.voices
	d._is_tablet = tablet
	return d


func _test_tablet_voice_looks() -> void:
	print("\n[M5-2a 11 DeviceSpeech looks again on a tablet]")
	var fv := FakeVoices.new()
	var d := _fake_device(fv, true)
	_check(fv.looks.is_empty(), "_init does not look")
	fv.now = 1.0
	var a1 := d.available()
	fv.now = 3.0
	var a3 := d.available()
	_check(not a1 and not a3 and fv.looks.is_empty(), "asked at 1 s and 3 s: no look at all")
	fv.now = 4.0
	_check(not d.available() and fv.looks == [4.0], "4 s: the first look, no voice")
	fv.now = 5.0
	_check(not d.available() and fv.looks.size() == 1, "a call 1 s later does not look")
	fv.now = 6.0
	_check(not d.available() and fv.looks == [4.0, 6.0], "2 s later: the second look, no voice")
	fv.answer = [{"id": "en-us-x-iob-local", "name": "en-us-x-iob-local", "language": "en_US"}]
	fv.now = 7.0
	_check(not d.available(), "a voice that arrived is not seen before the next look is due")
	fv.now = 8.0
	_check(d.available() and fv.looks.size() == 3, "third look: the voice is found")
	fv.now = 20.0
	_check(d.available() and fv.looks.size() == 3 and d._callbacks_set == 1, "never looks again; the callbacks were set once")

	fv = FakeVoices.new()
	d = _fake_device(fv, true)
	var t := 0.0
	while t <= 100.0:
		fv.now = t
		d.available()
		t += 0.25
	_check(fv.looks.size() == 15, "never any voice: exactly 15 looks over 100 s (got %d)" % fv.looks.size())
	_check(fv.looks[0] == 4.0 and fv.looks[-1] == 32.0, "from 4 s to 32 s")
	var before := fv.looks.size()
	d.stop()
	d.speak("hello", 1.0, 1.0, Callable())
	_check(fv.looks.size() == before, "stop() and speak() with no voice: no look")

	fv = FakeVoices.new()
	d = _fake_device(fv, false)
	d.stop()
	d.speak("hello", 1.0, 1.0, Callable())
	_check(fv.looks.is_empty(), "desktop: stop() and speak() do not look either")
	fv.now = 0.1
	d.available()
	_check(fv.looks == [0.1], "not a tablet: one look at the first ask, however early")
	t = 0.0
	while t <= 100.0:
		fv.now = t
		d.available()
		t += 0.5
	_check(fv.looks.size() == 1, "and exactly one, whatever is asked later")
	_check(ShopAudio.DeviceSpeech.VOICE_RETRY_SECONDS == 2.0 and ShopAudio.DeviceSpeech.VOICE_RETRY_LIMIT == 15
		and ShopAudio.DeviceSpeech.FIRST_LOOK_AFTER_SECONDS == 4.0, "2 s apart, 15 looks, none before 4 s")


func _v(id: String, lang: String) -> Dictionary:
	return {"id": id, "name": id, "language": lang}


func _test_tablet_pick_voice() -> void:
	print("\n[M5-2a 12 _pick_voice: offline, the same one every time]")
	var DS = ShopAudio.DeviceSpeech
	var list := [_v("en-gb-x-rjs-local", "en_GB"), _v("en-us-x-sfg-network", "en_US"), _v("en-us-x-tpf-local", "en_US"),
		_v("en-us-x-iob-local", "en_US"), _v("es-es-x-eea-local", "es_ES")]
	_check(DS._pick_voice(list, "") == "en-us-x-iob-local", "the first local en_US voice by id")
	var rev := list.duplicate()
	rev.reverse()
	_check(DS._pick_voice(rev, "") == "en-us-x-iob-local", "the list reversed: the same answer")
	_check(DS._pick_voice([_v("en-gb-x-aaa-network", "en_GB"), _v("en-us-x-sfg-network", "en_US"), _v("en-us-x-abc-network", "en_US")], "") == "en-us-x-abc-network",
		"only network voices: the first en_US one by id")
	_check(DS._pick_voice(list, "rjs") == "en-gb-x-rjs-local", "hint rjs")
	_check(DS._pick_voice(list, "RJS ") == "en-gb-x-rjs-local", "the hint in any case")
	_check(DS._pick_voice(list, "nosuch") == "en-us-x-iob-local", "a hint that matches nothing is ignored")
	_check(DS._pick_voice([_v("fr-fr-x-b-local", "fr_FR"), _v("es-es-x-a-local", "es_ES")], "") == "es-es-x-a-local", "no English at all: the first by id")
	_check(DS._pick_voice([], "") == "", "empty list: nothing")
	_check(DS._pick_voice([_v("b", "en-US"), _v("a", "EN-gb"), _v("c", "en")], "") == "b", "en-US with a hyphen, any case, ranks first")


func _test_tablet_source() -> void:
	print("\n[M5-2a 13 source: only audio.gd talks to the speech engine; screens hear the window from the hub]")
	var files: Array = []
	_collect_gd("res://scripts", files)
	var tts: Array = []
	var keep: Array = []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		if text.contains("DisplayServer.tts_") and path != "res://scripts/audio.gd":
			tts.append(path)
		if text.contains("screen_set_keep_on"):
			keep.append(path)
	_check(files.size() > 10, "read %d scripts under scripts/" % files.size())
	_check(tts.is_empty(), "none but audio.gd contains DisplayServer.tts_ (%s)" % ", ".join(tts))
	_check(keep.is_empty(), "none contains screen_set_keep_on (%s)" % ", ".join(keep))
	for f in ["shop", "title", "closing"]:
		var text := FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
		_check(not text.contains("NOTIFICATION_APPLICATION") and not text.contains("NOTIFICATION_WM_GO_BACK"), "%s.gd hears the window from the hub" % f)


func _test_tablet_shop_counting() -> void:
	print("\n[M5-2a shop: Home in the middle of a counting order]")
	var made := await _count_shop(1, "apple", 3, false)
	var shop = made[0]
	var sp: StepProvider = made[1]
	var fake: FakeSpeech = made[2]
	var t = _count_turn(shop)
	await _count_hand(shop, t.hint_slots()[0], 1.0)
	await _count_hand(shop, t.hint_slots()[0], 1.0)
	_check(shop._busy and shop.audio().waiting_count() == 2, "two of three given, the count is behind, input is held")
	var steps: int = shop.session().steps()
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(shop.audio().waiting_count() == 0 and not shop.audio().is_speaking(), "went_away: the count stops")
	await _idle(0.3)
	_check(shop._busy, "while away the shop stays as it was")
	var n := _log_slugs(shop).size()
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	var log := _log_slugs(shop)
	print("    back, said: %s busy=%s" % [str(log.slice(n)), str(shop._busy)])
	_check(not shop._busy, "came_back: input is back at once")
	_check(log.size() == n + 1 and log[-1] == "order_apple_x3", "and the order is said again")
	_check(shop.session().steps() == steps and shop.session().till() == 0, "the two she gave still count; nothing else changed")
	fake.auto = true
	fake.finish()
	await _count_hand(shop, _count_turn(shop).hint_slots()[0])
	_check(shop.session().till() == 1, "the third finishes the order")
	_drop_scene(shop)
	await _idle(0.1)


func _test_tablet_shop_closing_wait() -> void:
	print("\n[M5-2a shop: Home while the shop waits for the last thank-you]")
	var ctx: Array = await _close_shop()
	var shop = ctx[0]
	var fake: FakeSpeech = ctx[2]
	await _idle(2.0)
	_check(shop.audio().is_speaking() and not shop.closing_asked(), "the shop is waiting for the thank-you")
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _idle(0.3)
	_check(not shop.closing_asked(), "away: the shop does not close behind her back")
	var n := _slugs(shop).size()
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_RESUMED)
	await process_frame
	await process_frame
	_check(shop.closing_asked() and _slugs(shop).size() == n, "back: it closes, and nothing is said again")
	shop.queue_free()
	await process_frame
	InputHubCls.shutdown()


func _test_tablet_shop_hand_over() -> void:
	print("\n[M5-2a shop: Home while a right thing is flying to the customer]")
	var ctx: Array = await _help_shop({"hint_glow": "off"})
	var shop = ctx[0]
	var fake: FakeSpeech = ctx[2]
	fake.auto = true
	fake.finish()
	var right: int = shop.model().order_slot()
	shop._on_item_grabbed(right)
	shop._on_item_moved(Vector2(0.15, 0.6))
	shop._on_item_released(right, 0)
	_check(shop._busy and shop.session().till() == 1, "the hand-over has begun")
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var n := _slugs(shop).size()
	var cues: int = shop.audio().cue_log().size()
	var said: int = fake.utterances.size()
	await _idle(3.0)   # frames go on: a desktop that lost focus, Android between onPause and onStop
	_check(_slugs(shop).size() == n and fake.utterances.size() == said, "3 s away with frames running: nothing is said (%s)" % str(_slugs(shop).slice(n)))
	_check(shop.audio().cue_log().size() == cues, "and no sound is asked for (%s)" % str(shop.audio().cue_log().slice(cues)))
	shop._hub.notify_for_test(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_check(_slugs(shop).size() == n, "came_back in the middle of the hand-over says nothing by itself")
	await _idle(3.0)
	var log := _slugs(shop)
	_check(not shop._busy and log.size() == n + 1 and String(log[-1]).begins_with("order_"), "the hand-over finishes after she is back: the next order, once (%s)" % str(log.slice(n)))
	_drop_fixture(shop)


## A fake voice that may still be warming up (M5-2a §4.4).
class WarmSpeech extends FakeSpeech:
	var warm := true

	func warming() -> bool:
		return warm


func _warm_title(fake: WarmSpeech, sp: InputProvider) -> Node:
	var title = load("res://scenes/title.tscn").instantiate()
	title._no_scene_change = true
	title.set_provider_override(sp)
	title.set_speech_override(fake)
	get_root().add_child(title)
	return title


func _title_slugs(title) -> PackedStringArray:
	var out := PackedStringArray()
	for line in title.audio().spoken_log():
		out.append(str(line["slug"]))
	return out


func _test_tablet_title_waits_for_voice() -> void:
	print("\n[M5-2a 17 the title waits for the voice]")
	SessionState.theme_id = ""
	var fake := WarmSpeech.new()
	fake.auto = true
	var sp := StepProvider.new()
	var title := _warm_title(fake, sp)
	await process_frame
	title.set_process(false)
	_check(_title_slugs(title).is_empty() and title._invite_held, "warming: _ready says nothing and holds the invitation")
	for i in 6:
		title._process(0.5)
	_check(_title_slugs(title).is_empty() and title._invite_held, "frames go by while warming: still nothing said")
	fake.warm = false
	title._process(0.1)
	var said := _title_slugs(title)
	_check(said.size() == 1 and said[0] == "title_pick" and not title._invite_held, "warm over: the next frame says title_pick once (got %s)" % str(said))
	for i in 4:
		title._process(0.5)
	_check(_title_slugs(title).count("title_pick") == 1, "and never again from this path")
	_drop_scene(title)

	var fake2 := WarmSpeech.new()
	fake2.auto = true
	var b := _first_button()
	var sp2 := StepProvider.new()
	var title2 := _warm_title(fake2, sp2)
	await process_frame
	title2.set_process(false)
	sp2.samples = [_pt(b.x, b.y, false)]
	sp2.start()
	title2._process(0.1)
	sp2.samples = [_pt(b.x, b.y, true)]
	sp2.start()
	title2._process(0.1)
	var said2 := _title_slugs(title2)
	_check(title2._chosen == 0 and not title2._invite_held, "warming and a button pressed: the hold is dropped")
	_check(said2.size() >= 1 and said2[said2.size() - 1].begins_with("theme_") and not said2.has("title_pick"),
		"the shop's name was asked for, the invitation was not (got %s)" % str(said2))
	_drop_scene(title2)

	var fv := FakeVoices.new()
	var d := _fake_device(fv, true)
	fv.now = 1.0
	_check(d.warming(), "DeviceSpeech.warming(): tablet at 1 s is true")
	fv.now = 5.0
	_check(not d.warming(), "tablet at 5 s is false")
	var dd := _fake_device(FakeVoices.new(), false)
	_check(not dd.warming(), "desktop at 1 s is false")
	var fv3 := FakeVoices.new()
	fv3.answer = [{"id": "en-us-x-iob-local", "name": "en-us-x-iob-local", "language": "en_US"}]
	var d3 := _fake_device(fv3, true)
	fv3.now = 4.0
	_check(d3.available(), "a voice is found at 4 s")
	fv3.now = 1.0   # a clock that reads early again: the found voice still wins
	_check(not d3.warming(), "after a look found a voice: false")
	_check(fv.looks.is_empty(), "warming() never causes a look")


# ============================ M5-2b android preset ============================
# docs/specs/M5-2b.md, "Tests to write first". The preset file, the project, the
# icon, the plugin and the workflow are read from the project folder; this file
# is excluded from builds, so these run in the project only.
func _m52b_run() -> void:
	print("\n== M5-2b android preset ==")
	var cf := ConfigFile.new()
	_check(cf.load("res://export_presets.cfg") == OK, "export_presets.cfg loads")
	var sec := ""
	for s in cf.get_sections():
		if not s.ends_with(".options") and str(cf.get_value(s, "name", "")) == "Android":
			sec = s
	_check(sec != "", "an Android preset exists")
	if sec == "":
		return
	var opt := sec + ".options"
	var root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var backlog := FileAccess.get_file_as_string(root.path_join("docs/BACKLOG.md"))
	var fallback := backlog.contains("M5-6 [O] Bug: the Android build uses the ready-made template")
	# 1
	_check(str(cf.get_value(sec, "platform", "")) == "Android", "platform is Android")
	var inc := str(cf.get_value(sec, "include_filter", ""))
	_check(inc.contains("data/*.json") and inc.contains("config.cfg"), "include_filter carries data/*.json and config.cfg (%s)" % inc)
	_check(str(cf.get_value(sec, "export_filter", "")) == "all_resources", "export_filter is all_resources")
	# 3
	_check(str(cf.get_value(opt, "package/unique_name", "")) == "io.github.bjharbison.shopkeeper", "package name is io.github.bjharbison.shopkeeper")
	var gradle = cf.get_value(opt, "gradle_build/use_gradle_build", null)
	var min_sdk := str(cf.get_value(opt, "gradle_build/min_sdk", "?"))
	if gradle == true:
		_check(min_sdk == "21", "Gradle build: min_sdk is 21 (got %s)" % min_sdk)
	else:
		_check(gradle == false and fallback, "no Gradle build only in the fallback, with M5-6 in the backlog")
		_check(min_sdk == "", "fallback: min_sdk is empty (got %s)" % min_sdk)
	_check(str(cf.get_value(sec, "exclude_filter", "")) == "test/*,addons/*", "Android exclude_filter is test/*,addons/*")
	_check(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false) == true, "project imports ETC2/ASTC (the Android export needs it)")
	var lossy := PackedStringArray()
	for f in _m52b_files(root.path_join("game/assets")):
		if f.ends_with(".png.import"):
			var ic := ConfigFile.new()
			if ic.load(f) == OK and int(ic.get_value("params", "compress/mode", 0)) != 0:
				lossy.append(f.get_file())
	_check(lossy.is_empty(), "every sprite is imported lossless (%s)" % ", ".join(lossy))
	_check(cf.get_value(opt, "architectures/arm64-v8a", false) == true and cf.get_value(opt, "architectures/armeabi-v7a", false) == true, "both ARM chip families are on")
	_check(cf.get_value(opt, "architectures/x86", true) == false and cf.get_value(opt, "architectures/x86_64", true) == false, "both x86 chip families are off")
	_check(cf.get_value(opt, "screen/immersive_mode", false) == true, "immersive mode is on")
	_check(cf.get_value(opt, "user_data_backup/allow", true) == false, "no cloud backup of her save")
	# 4
	var perm_on := PackedStringArray()
	for k in cf.get_section_keys(opt):
		if k.begins_with("permissions/") and typeof(cf.get_value(opt, k)) == TYPE_BOOL and cf.get_value(opt, k) == true:
			perm_on.append(k)
	var custom = cf.get_value(opt, "permissions/custom_permissions", PackedStringArray())
	_check(perm_on.is_empty() and custom.size() == 0, "The Android build must ask for nothing (CLAUDE.md boundary 8) (%s)" % ", ".join(perm_on))
	# 5
	var secret_keys := PackedStringArray()
	for k in cf.get_section_keys(opt):
		if k.begins_with("keystore/") and str(cf.get_value(opt, k)) != "":
			secret_keys.append(k)
	_check(secret_keys.is_empty(), "no keystore value in the preset (%s)" % ", ".join(secret_keys))
	var keys := PackedStringArray()
	var all := _m52b_files(root, true)
	for f in all:
		if f.ends_with(".keystore") or f.ends_with(".jks"):
			keys.append(f)
	_check(all.size() > 100 and keys.is_empty(), "no keystore file in the repo (%d files walked; %s)" % [all.size(), ", ".join(keys)])
	# 6
	var sizes := {"icon_192.png": 192, "icon_fg_432.png": 432, "icon_bg_432.png": 432}
	var imgs := {}
	for n in sizes:
		var img := Image.load_from_file(root.path_join("game/assets/icon").path_join(n))
		var ok: bool = img != null and not img.is_empty() and img.get_width() == sizes[n] and img.get_height() == sizes[n]
		_check(ok, "%s is %d square" % [n, sizes[n]])
		if ok:
			imgs[n] = img
	if imgs.has("icon_fg_432.png"):
		var fg: Image = imgs["icon_fg_432.png"]
		var corners := true
		for p in [Vector2i(0, 0), Vector2i(431, 0), Vector2i(0, 431), Vector2i(431, 431)]:
			corners = corners and fg.get_pixelv(p).a == 0.0
		_check(corners, "the foreground's corners are transparent")
		var outside := true
		for p in [Vector2i(216 + 99, 216 + 99), Vector2i(216 - 99, 216 + 99), Vector2i(216 + 99, 216 - 99), Vector2i(216 - 99, 216 - 99)]:
			outside = outside and fg.get_pixelv(p).a == 0.0
		_check(outside, "nothing opaque at 140 px from the centre on the diagonals (launchers crop there)")
		_check(fg.get_pixel(216, 240).a > 0.9, "the apple is in the middle of the foreground")
	if imgs.has("icon_bg_432.png"):
		var bg: Image = imgs["icon_bg_432.png"]
		var opaque := true
		for y in range(0, 432, 8):
			for x in range(0, 432, 8):
				opaque = opaque and bg.get_pixel(x, y).a == 1.0
		_check(opaque and bg.get_pixel(431, 431).a == 1.0, "the background has no transparent pixel")
	if imgs.has("icon_192.png"):
		var ic192: Image = imgs["icon_192.png"]
		_check(ic192.get_pixel(0, 0).a == 0.0 and ic192.get_pixel(191, 191).a == 0.0, "icon_192's corners are rounded off")
		_check(ic192.get_pixel(96, 96).a == 1.0, "icon_192 is opaque in the middle")
	# 7
	var plugins = ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())
	_check(plugins is PackedStringArray and plugins.has("res://addons/shopkeeper_android/plugin.cfg"), "project.godot enables the Android plugin")
	_check(str(ProjectSettings.get_setting("application/config/icon", "")) == "res://assets/icon/icon_192.png", "project.godot names the icon")
	for n in ["plugin.cfg", "plugin.gd", "speech_queries.gd"]:
		_check(FileAccess.file_exists("res://addons/shopkeeper_android/" + n), "addons/shopkeeper_android/%s exists" % n)
	var q := FileAccess.get_file_as_string("res://addons/shopkeeper_android/speech_queries.gd")
	_check(q.contains("android.intent.action.TTS_SERVICE") and not q.contains("uses-permission"), "the plugin adds the speech query and no permission")
	# 8
	var gi := FileAccess.get_file_as_string(root.path_join("game/.gitignore"))
	_check(Array(gi.split("\n")).map(func(l): return l.strip_edges()).has("android/"), "game/.gitignore has android/")
	# 9
	var wf_path := root.path_join(".github/workflows/android.yml")
	if not FileAccess.file_exists(wf_path):
		print("  NOTE: .github/workflows/android.yml is absent (M5-2b step 5); workflow checks skipped")
	else:
		var wf := FileAccess.get_file_as_string(wf_path)
		for want in ['aapt2" dump permissions', "TTS_SERVICE", "[apk]", "retention-days", "tools/run_tests.sh", "key sha256", "io.github.bjharbison.shopkeeper"]:
			_check(wf.contains(want), "android.yml contains %s" % want)
		_check(not wf.contains("permissions/internet") and not wf.contains("GODOT_BIN=./godot"), "android.yml has no internet permission and no relative GODOT_BIN")
	print("  end of M5-2b")


func _m52b_files(dir: String, top := false) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.include_hidden = true
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		var p := dir.path_join(n)
		if d.current_is_dir():
			var skip := n == ".git" or n == "." or n == ".."
			if p.ends_with("game/.godot") or p.ends_with("game/android"):
				skip = true
			if top and n == "pb":
				skip = true
			if not skip:
				out.append_array(_m52b_files(p))
		else:
			out.append(p)
		n = d.get_next()
	return out


# ============================ M3-4 restock ============================
# docs/specs/M3-4.md. The numbers in the comments are the spec's test numbers.

const M34_THEMES := ["corner_shop", "fruit_stand", "bakery", "toy_shop", "pet_shop"]
const M34_KINDS := {
	"fruit": ["apple", "banana", "orange", "pear", "strawberry", "lemon", "plum", "watermelon", "pineapple", "peach"],
	"baked": ["bread", "cake", "cookie", "cracker", "cupcake", "donut", "pie", "pretzel", "croissant", "bun"],
	"toy": ["ball", "car", "train", "kite", "drum", "block"],
	"animal": ["fish", "bird", "turtle", "hamster", "snail"],
}
const M34_SORT_KINDS := {
	"corner_shop": ["fruit", "toy", "animal"], "fruit_stand": ["fruit", "toy", "animal"], "bakery": ["baked", "toy", "animal"],
	"toy_shop": ["toy", "fruit", "animal"], "pet_shop": ["animal", "toy", "fruit"],
}


func _m34_run() -> void:
	print("\n== M3-4 restock ==")
	_test_restock_data()
	_test_restock_layout()
	_test_restock_maker_kind()
	_test_restock_maker_color()
	_test_restock_maker_size()
	_test_restock_maker_fallbacks()
	_test_restock_activity_rules()
	_test_restock_hint()
	_test_restock_last_turn_and_playable()
	_test_restock_level()
	_test_restock_session()
	_test_restock_zones()
	_test_restock_no_dead_end()
	_test_restock_hint_is_enough()
	await _test_restock_shop_visit()
	await _test_restock_shop_help()
	await _test_restock_shop_quiet()
	await _test_restock_shop_in_a_plan()
	await _test_restock_shop_sizes()
	_test_restock_bot_brain()
	_test_restock_dev_args()
	_test_restock_config()
	_test_restock_lines_and_pictures()
	_test_restock_rules_plain()
	await _test_restock_fixtures()
	_check(true, "M3-4 section ran to its end")


func _m34_restock():
	return load("res://scripts/activities/restock_activity.gd").new()


## A started restock on the shipped data. `extra` is merged into the ctx.
func _m34_started(level: int, seed_val: int, theme := "fruit_stand", extra := {}, turns := -1):
	var c := Content.shared()
	var cfg = GameConfigCls.new().set_overrides({"fixed_level": level})
	var act = _m34_restock()
	var ctx := {"content": c, "config": cfg, "seed": seed_val, "theme_id": theme,
		"turns": turns if turns > 0 else Session.turns_for("restock", c, level)}
	ctx.merge(extra, true)
	act.start(ctx)
	return act


func _m34_tables(c) -> Array:
	return [c._items.duplicate(true), c._customers.duplicate(true), c._themes.duplicate(true), c._skills.duplicate(true)]


func _m34_theme_row(t: Array, id: String) -> Dictionary:
	for th in t[2]:
		if th["id"] == id:
			return th
	return {}


# 1
func _test_restock_data() -> void:
	print("\n[restock: the data]")
	var c := Content.shared()
	_check(c.source() == "files" and c.problems().is_empty(), "the files load with no problems (%s)" % str(c.problems()))
	var with_kind := 0
	for id in c.item_ids():
		if c.item_kind(id) != "":
			with_kind += 1
	_check(with_kind == 31, "31 items have a kind (%d)" % with_kind)
	var lists_ok := true
	for k in M34_KINDS:
		lists_ok = lists_ok and Array(c.items_of_kind(k)) == _m34_in_file_order(c, M34_KINDS[k])
	_check(lists_ok and Content.KINDS == ["fruit", "baked", "toy", "animal"], "the four lists are the table, in items.json order")
	_check(c.items_of_kind("").is_empty() and c.items_of_kind("nope").is_empty() and c.item_kind("nope") == "" and c.item_kind("teddy") == "",
		"no list for \"\" or an unknown kind; teddy has none")
	var themes_ok := true
	for tid in M34_SORT_KINDS:
		themes_ok = themes_ok and Array(c.theme_list(tid, "sort_kinds")) == M34_SORT_KINDS[tid]
	_check(themes_ok and c.theme_ids().size() == 5, "every theme's sort_kinds is the table")
	_check(c.recipe("sort", 2).get("things") == 5 and c.recipe("sort", 1).get("bins") == 2 and c.recipe("sort", 3).get("bins") == 3
		and c.level_count("sort") == 3 and not c.recipe("sort", 1).has("slots"), "recipe(sort, 2).things == 5; three levels; no slots key")
	# Each new fault is one sentence.
	var faults := {
		"an unknown kind on an item": func(t: Array) -> void: t[0][0]["kind"] = "plant",
		"one sort kind": func(t: Array) -> void: t[2][0]["sort_kinds"] = ["fruit"],
		"an unknown sort kind": func(t: Array) -> void: t[2][0]["sort_kinds"] = ["fruit", "nope"],
		"a kind twice": func(t: Array) -> void: t[2][0]["sort_kinds"] = ["fruit", "toy", "fruit"],
		"fruit and baked together": func(t: Array) -> void: t[2][0]["sort_kinds"] = ["fruit", "baked"],
		"bins 4": func(t: Array) -> void: t[3]["sort"]["levels"][0]["bins"] = 4,
		"things 9": func(t: Array) -> void: t[3]["sort"]["levels"][0]["things"] = 9,
		"an empty by": func(t: Array) -> void: t[3]["sort"]["levels"][0]["by"] = [],
		"an unknown by": func(t: Array) -> void: t[3]["sort"]["levels"][0]["by"] = ["weight"],
		"size with three bins": func(t: Array) -> void: t[3]["sort"]["levels"][2]["by"] = ["kind", "size"]; t[3]["sort"]["levels"][2]["scales"] = [0.6, 1.0],
		"color with no colours": func(t: Array) -> void: t[3]["sort"]["levels"][1].erase("colors"),
		"color with only red and green": func(t: Array) -> void: t[3]["sort"]["levels"][1]["colors"] = ["red", "green"],
		"a colour that is not one": func(t: Array) -> void: t[3]["sort"]["levels"][1]["colors"] = ["red", "blue", "teal"],
		"size with no scales": func(t: Array) -> void: t[3]["sort"]["levels"][1].erase("scales"),
		"scales too close": func(t: Array) -> void: t[3]["sort"]["levels"][1]["scales"] = [0.8, 1.0],
		"three scales": func(t: Array) -> void: t[3]["sort"]["levels"][1]["scales"] = [0.5, 0.75, 1.0],
	}
	for name in faults:
		var t := _m34_tables(c)
		(faults[name] as Callable).call(t)
		var p: PackedStringArray = Content.from_tables(t[0], t[1], t[2], t[3]).problems()
		_check(p.size() == 1, "%s is reported once (%s)" % [name, str(p)])
	# Rows without the new keys are sound.
	var t2 := _m34_tables(c)
	t2[0][0].erase("kind")
	_m34_theme_row(t2, "corner_shop").erase("sort_kinds")
	var c2 = Content.from_tables(t2[0], t2[1], t2[2], t2[3])
	_check(c2.problems().is_empty() and c2.item_kind("apple") == "" and c2.item("apple").has("kind")
		and c2.theme_list("corner_shop", "sort_kinds").is_empty(), "an item with no kind and a theme with no sort_kinds are sound")
	var b = Content.builtin()
	var same := b.theme_list("corner_shop", "sort_kinds") == c.theme_list("corner_shop", "sort_kinds")
	for id in b.item_ids():
		same = same and b.item_kind(id) == c.item_kind(id)
	for lv in range(1, 4):
		same = same and b.recipe("sort", lv) == c.recipe("sort", lv)
	_check(same and b.problems().is_empty() and b.level_count("sort") == 3, "builtin() equals the files for kind, sort_kinds and the sort skill")


func _m34_in_file_order(c, ids: Array) -> Array:
	var out := []
	for id in c.item_ids():
		if ids.has(id):
			out.append(id)
	return out


# 2
func _test_restock_layout() -> void:
	print("\n[restock: the layout]")
	var L = ActivityLayout
	for n in [2, 3]:
		var rects: Array = L.bin_rects(n)
		var ok = rects.size() == n and is_equal_approx(rects[0].position.x, L.BINS.position.x) and is_equal_approx(rects[n - 1].end.x, L.BINS.end.x)
		for i in n:
			ok = ok and is_equal_approx(rects[i].position.y, L.BINS.position.y) and is_equal_approx(rects[i].size.y, L.BINS.size.y)
			ok = ok and is_equal_approx(rects[i].size.x, L.BINS.size.x / n)
			if i > 0:
				ok = ok and is_equal_approx(rects[i].position.x, rects[i - 1].end.x)
		_check(ok, "bin_rects(%d) tile BINS with no gap or overlap" % n)
	_check(L.bin_rects(1).size() == 2 and L.bin_rects(9).size() == 3, "n is clamped to 2..3")
	_check(L.max_bins(0.22) == 3 and L.max_bins(0.23) == 2 and L.max_bins(0.34) == 2 and L.max_bins(0.35) == 0,
		"max_bins: 0.22 → 3, 0.23 → 2, 0.34 → 2, 0.35 → 0")
	var cfg = GameConfigCls.new().load_from("res://config.cfg")
	var z = ZonesCls.new(1, cfg.hit_box_size, cfg.drop_zone_size)
	z.set_dests(L.bin_rects(3))
	_check(z.dests_big_enough(), "three places are big enough at the shipped hit_box_size")
	var z2 = ZonesCls.new(1, 0.30, cfg.drop_zone_size)
	z2.set_dests(L.bin_rects(2))
	_check(z2.dests_big_enough(), "two places are big enough at hit_box_size 0.30")
	var clear := true
	for hb in [0.22, 0.30]:
		var box := Rect2(L.THING - Vector2(hb, hb) * 0.5, Vector2(hb, hb))
		clear = clear and box.position.x >= 0.05 and box.position.y >= 0.05 and box.end.x <= 0.95 and box.end.y <= 0.95
		for r in L.bin_rects(3) + L.bin_rects(2):
			clear = clear and not box.intersects(r)
	_check(clear, "THING's hit box meets no place at 0.22 and 0.30 and lies inside 0.05..0.95")
	var corner_rect := Rect2(0.90, 0.0, 0.10, 0.08)
	var off := true
	for r in L.bin_rects(3) + L.bin_rects(2):
		off = off and not corner_rect.intersects(r)
	var ch = CornerHoldCls.new()
	_check(off and is_equal_approx(ch.corner_x_min, 0.90) and is_equal_approx(ch.corner_y_max, 0.08), "no place meets the grown-up corner")


# 3
func _test_restock_maker_kind() -> void:
	print("\n[restock: the kind job]")
	var c := Content.shared()
	for level in [1, 3]:
		var b := int(c.recipe("sort", level)["bins"])
		var want := int(c.recipe("sort", level)["things"])
		var ok := true
		var why := ""
		var orders := {}
		for tid in M34_THEMES:
			orders[tid] = {}
			for s in range(1, 41):
				var job: Dictionary = BinsMaker.make("restock", level, want, 3, c, tid, _rng_of(s), {"by": "kind"})
				var again: Dictionary = BinsMaker.make("restock", level, want, 3, c, tid, _rng_of(s), {"by": "kind"})
				if job.is_empty() or job != again or job["by"] != "kind":
					ok = false
					why = "%s seed %d: empty, or not the same twice" % [tid, s]
					continue
				var keys := []
				var tags := []
				for bin in job["bins"]:
					keys.append(bin["key"])
					if bin["sprite"] != "bin_shelf" or bin["label"].size() != 2:
						ok = false
						why = "%s seed %d: a bin without two tag pictures" % [tid, s]
					for e in bin["label"]:
						var tag_id := str(e["sprite"]).trim_prefix("item_")
						tags.append(tag_id)
						if c.item_kind(tag_id) != bin["key"] or int(e["count"]) != 1:
							ok = false
							why = "%s seed %d: tag %s is not a %s" % [tid, s, tag_id, bin["key"]]
				orders[tid][",".join(keys)] = true
				var sorted_keys := keys.duplicate()
				sorted_keys.sort()
				var first := Array(c.theme_list(tid, "sort_kinds")).slice(0, b)
				first.sort()
				if sorted_keys != first:
					ok = false
					why = "%s seed %d: bins %s" % [tid, s, str(keys)]
				var seen := {}
				var per_bin := {}
				for th in job["things"]:
					if tags.has(th["key"]) or seen.has(th["key"]) or not keys.has(th["group"]) or c.item_kind(th["key"]) != th["group"]:
						ok = false
						why = "%s seed %d: thing %s" % [tid, s, str(th)]
					if th["sprite"] != "item_" + str(th["key"]) or th["oops"] != "oops_" + str(th["key"]) or not is_equal_approx(th["scale"], 1.0):
						ok = false
						why = "%s seed %d: thing fields %s" % [tid, s, str(th)]
					seen[th["key"]] = true
					per_bin[th["group"]] = int(per_bin.get(th["group"], 0)) + 1
				if job["things"].size() != want or per_bin.size() != b or job["things"][0]["group"] == job["things"][1]["group"]:
					ok = false
					why = "%s seed %d: %d things over %d bins, first two %s" % [tid, s, job["things"].size(), per_bin.size(), job["things"][0]["group"]]
		_check(ok, "L%d, seeds 1..40, every theme: bins, tags and things follow the rules %s" % [level, why])
		var moved := true
		for tid in orders:
			moved = moved and orders[tid].size() >= 2
		_check(moved, "L%d: the bins do not always stand in the same order" % level)


# 4
func _test_restock_maker_color() -> void:
	print("\n[restock: the colour job]")
	var c := Content.shared()
	for level in [2, 3]:
		var b := int(c.recipe("sort", level)["bins"])
		var want := int(c.recipe("sort", level)["things"])
		var ok := true
		var why := ""
		for tid in M34_THEMES:
			var two_colours := false
			for s in range(1, 41):
				var job: Dictionary = BinsMaker.make("restock", level, want, 3, c, tid, _rng_of(s), {"by": "color"})
				if job.is_empty() or job["by"] != "color" or job["bins"].size() != b or job["things"].size() != want:
					ok = false
					why = "%s seed %d: no colour job" % [tid, s]
					continue
				var keys := []
				for bin in job["bins"]:
					keys.append(bin["key"])
					if bin["label"].size() != 1 or bin["label"][0]["sprite"] != "swatch_" + str(bin["key"]):
						ok = false
						why = "%s seed %d: tag %s" % [tid, s, str(bin["label"])]
				if keys.has("red") and keys.has("green"):
					ok = false
					why = "%s seed %d: red and green together" % [tid, s]
				var per_bin := {}
				var colours_of := {}
				for th in job["things"]:
					var id := str(th["key"]).get_slice("/", 0)
					if not keys.has(th["group"]) or th["sprite"] != c.variant_sprite(id, th["group"]) or th["key"] != "%s/%s" % [id, th["group"]]:
						ok = false
						why = "%s seed %d: thing %s" % [tid, s, str(th)]
					if not Array(c.theme_list(tid, "color_items")).has(id) or not (c.item(id)["colors"] as Array).has(th["group"]):
						ok = false
						why = "%s seed %d: %s does not come in %s here" % [tid, s, id, th["group"]]
					if LinesCls.text(th["oops"]) == "" or AssetLibraryCls.sprite_path(th["sprite"]) == "":
						ok = false
						why = "%s seed %d: no line or picture for %s" % [tid, s, th["oops"]]
					per_bin[th["group"]] = int(per_bin.get(th["group"], 0)) + 1
					if not colours_of.has(id):
						colours_of[id] = {}
					colours_of[id][th["group"]] = true
				for k in keys:
					if int(per_bin.get(k, 0)) < 2:
						ok = false
						why = "%s seed %d: bin %s gets %d" % [tid, s, k, int(per_bin.get(k, 0))]
				for id in colours_of:
					two_colours = two_colours or colours_of[id].size() >= 2
				if job["things"][0]["group"] == job["things"][1]["group"]:
					ok = false
					why = "%s seed %d: the first two go to one shelf" % [tid, s]
			if c.theme_list(tid, "color_items").size() >= 2 and not two_colours:
				ok = false
				why = "%s: no thing in two colours" % tid
		_check(ok, "L%d, seeds 1..40, every theme: colours, tags, pictures and lines %s" % [level, why])


# 5
func _test_restock_maker_size() -> void:
	print("\n[restock: the size job]")
	var c := Content.shared()
	var scales: Array = c.recipe("sort", 2)["scales"]
	var ok := true
	var why := ""
	for tid in M34_THEMES:
		for s in range(1, 21):
			var job: Dictionary = BinsMaker.make("restock", 2, 5, 3, c, tid, _rng_of(s), {"by": "size"})
			if job.is_empty() or job["by"] != "size" or job["bins"].size() != 2:
				ok = false
				why = "%s seed %d: no size job" % [tid, s]
				continue
			var keys := [job["bins"][0]["key"], job["bins"][1]["key"]]
			keys.sort()
			var item := str(job["things"][0]["key"]).get_slice("/", 0)
			if keys != ["big", "small"] or not Array(c.theme_list(tid, "size_items")).has(item):
				ok = false
				why = "%s seed %d: bins %s, item %s" % [tid, s, str(keys), item]
			var n := {"small": 0, "big": 0}
			for th in job["things"]:
				var want_scale := float(scales[0]) if th["group"] == "small" else float(scales[1])
				if th["sprite"] != "item_" + item or not is_equal_approx(th["scale"], want_scale) or LinesCls.text(th["oops"]) == "" \
						or th["oops"] != "oops_%s_%s" % [item, th["group"]]:
					ok = false
					why = "%s seed %d: thing %s" % [tid, s, str(th)]
				n[th["group"]] += 1
			if not ((n["small"] == 3 and n["big"] == 2) or (n["small"] == 2 and n["big"] == 3)):
				ok = false
				why = "%s seed %d: %s" % [tid, s, str(n)]
			for bin in job["bins"]:
				var lab: Array = bin["label"]
				var full := 0
				var full_scale := 0.0
				for e in lab:
					if not bool(e.get("faded", false)):
						full += 1
						full_scale = float(e["scale"])
				var bin_scale := float(scales[0]) if bin["key"] == "small" else float(scales[1])
				if lab.size() != 2 or lab[0]["sprite"] != "item_" + item or lab[1]["sprite"] != "item_" + item or float(lab[0]["scale"]) >= float(lab[1]["scale"]) \
						or full != 1 or not is_equal_approx(full_scale, bin_scale):
					ok = false
					why = "%s seed %d: tag %s" % [tid, s, str(lab)]
	_check(ok, "L2, every theme: small and big, one thing in two sizes, three and two, tags smallest first %s" % why)


# 6
func _test_restock_maker_fallbacks() -> void:
	print("\n[restock: what the theme cannot supply]")
	var c := Content.shared()
	var wins := true
	for by in ["color", "size"]:
		for s in range(1, 11):
			wins = wins and BinsMaker.make("restock", 2, 5, 3, c, "toy_shop", _rng_of(s), {"by": by}).get("by") == by
	_check(wins, "forced.by wins when the theme can supply it")
	var both := {}
	for s in range(1, 41):
		both[BinsMaker.make("restock", 2, 5, 3, c, "toy_shop", _rng_of(s)).get("by")] = true
	_check(both.has("color") and both.has("size") and both.size() == 2, "with nothing forced L2 is colour or size, both over 40 seeds (%s)" % str(both.keys()))
	var t := _m34_tables(c)
	_m34_theme_row(t, "fruit_stand").erase("color_items")
	_m34_theme_row(t, "fruit_stand").erase("size_items")
	var bare = Content.from_tables(t[0], t[1], t[2], t[3])
	var fell := true
	for by in ["", "color", "size"]:
		var job: Dictionary = BinsMaker.make("restock", 2, 5, 3, bare, "fruit_stand", _rng_of(3), {"by": by} if by != "" else {})
		fell = fell and job.get("by") == "kind" and job.get("bins", []).size() == 2
	_check(fell, "no color_items and no size_items at L2: kind with two bins, whatever forced.by says")
	var t1 := _m34_tables(c)
	_m34_theme_row(t1, "fruit_stand")["sort_kinds"] = ["fruit"]
	var one = Content.from_tables(t1[0], t1[1], t1[2], t1[3])
	_check(BinsMaker.make("restock", 1, 4, 3, one, "fruit_stand", _rng_of(1)).is_empty() and not BinsMaker.can_make("restock", one, "fruit_stand"),
		"a theme with one sort kind: {} and can_make false")
	var b = Content.builtin()
	_check(BinsMaker.make("restock", 1, 4, 3, b, "corner_shop", _rng_of(1)).is_empty() and not BinsMaker.can_make("restock", b, "corner_shop"),
		"the built-in corner shop cannot restock (too few items of a kind)")
	var can := true
	for tid in M34_THEMES:
		can = can and BinsMaker.can_make("restock", c, tid)
	_check(can, "every shipped theme can")
	_check(BinsMaker.make("restock", 3, 6, 2, c, "pet_shop", _rng_of(1), {"by": "kind"}).get("bins", []).size() == 2, "max_bins 2 at L3 gives two bins")
	_check(BinsMaker.make("restock", 1, 4, 0, c, "pet_shop", _rng_of(1)).is_empty() and BinsMaker.make("nope", 1, 4, 3, c, "pet_shop", _rng_of(1)).is_empty()
		and not BinsMaker.can_make("nope", c, "pet_shop"), "max_bins 0 and an unknown activity give {}")


# 7
func _test_restock_activity_rules() -> void:
	print("\n[restock: the activity's rules]")
	var act = _m34_started(1, 3)
	var job: Dictionary = act.job()
	_check(act.id() == "restock" and act.sources().size() == 1 and act.slot_count() == 1
		and act.slot_centers() == PackedVector2Array([ActivityLayout.THING]) and act.host() == "shopkeeper", "one source, one slot at THING, the shopkeeper hosts")
	var ds: Array = act.dests()
	var rects := ActivityLayout.bin_rects(2)
	_check(ds.size() == 2 and ds[0]["rect"] == rects[0] and ds[1]["rect"] == rects[1] and ds[0]["label"].size() == 2
		and ds[0]["holds"].is_empty() and ds[1]["holds"].is_empty() and ds[0]["sprite"] == "bin_shelf", "two places with rects, labels and nothing held")
	var p = act.prompt()
	_check(p.line_slug == "activity_restock" and p.pictures == [{"sprite": "card_restock", "count": 1}] and p.speaker == 0, "the prompt: activity_restock, card_restock, speaker 0")
	var first: Dictionary = job["things"][0]
	var right: int = act.hint()["dest"]
	var other := 1 - right
	_check(act.sources()[0]["sprite"] == first["sprite"] and act.sources()[0]["item"] == first["key"] and is_equal_approx(act.sources()[0]["scale"], 1.0), "the source is the first thing")
	_check(act.place(0, other) == "again" and act.wrong_tries() == 1 and act.again_lines(0) == PackedStringArray([first["oops"]]) and act.turn() == 0,
		"the other place: again, one wrong try, the thing's own oops line")
	_check(act.place(0, 7) == "again" and act.place(3, right) == "again" and act.place(0, -1) == "again" and act.wrong_tries() == 1, "a place or a source that is not there: again, no wrong try counted")
	_check(act.place(0, right) == "correct" and act.turn() == 1 and act.wrong_tries() == 0, "the right place: correct")
	_check(act.dests()[right]["holds"] == [{"sprite": first["sprite"], "scale": 1.0}] and act.dests()[other]["holds"].is_empty(), "it is held there")
	_check(act.sources()[0]["item"] == job["things"][1]["key"] and act.thanks_line() == "", "the next thing is out; nothing is said yet")
	var never_more := true
	while not act.is_done():
		never_more = never_more and act.place(0, act.hint()["dest"]) == "correct"
	_check(never_more and act.turn() == 4 and act.progress() == Vector2i(4, 4), "four things put away, never \"more\"")
	_check(act.sources().is_empty() and act.thanks_line() == "done_restock" and act.place(0, 0) == "again" and act.turn() == 4
		and act.hint() == {"source": -1, "dest": -1, "strength": 0} and act.again_lines(0).is_empty(), "done: no source, done_restock, one more place is again")
	var m: Dictionary = act.manners()
	_check(m == {"say_each_turn": false, "say_after_again": false, "celebrate": "light", "source_is_coin": false}, "its manners are the quiet ones")
	var base = load(ACTIVITY_PATH).new()
	_check(base.manners() == {"say_each_turn": true, "say_after_again": true, "celebrate": "full", "source_is_coin": false} and base.host() == ""
		and base.slot_centers().is_empty() and base.coins() == 0 and base.playable(Content.shared(), "corner_shop"), "the base activity answers as serving does")
	var sized = _m34_started(2, 5, "toy_shop", {"forced": {"by": "size"}})
	var scales_ok: bool = sized.job()["by"] == "size"
	while not sized.is_done():
		var src: Dictionary = sized.sources()[0]
		var d: int = sized.hint()["dest"]
		sized.place(0, d)
		var held: Array = sized.dests()[d]["holds"]
		scales_ok = scales_ok and is_equal_approx(held[-1]["scale"], src["scale"]) and held[-1]["sprite"] == src["sprite"]
	var big_i := 0 if sized.dests()[0]["holds"][0]["scale"] > 0.9 else 1
	_check(scales_ok and is_equal_approx(sized.dests()[1 - big_i]["holds"][0]["scale"], 0.6), "on a size job the held things carry their scales")
	var empty = _m34_restock()
	empty.start({"content": Content.builtin(), "config": GameConfigCls.new(), "seed": 1, "theme_id": "corner_shop", "turns": 4})
	_check(empty.is_done() and empty.job().is_empty() and empty.dests().is_empty() and empty.sources().is_empty(), "a job of {} is done at once")


# 8
func _test_restock_hint() -> void:
	print("\n[restock: the hint is on a place]")
	var act = _m34_started(1, 3)
	var h: Dictionary = act.hint()
	var right_key: String = act.job()["things"][0]["group"]
	_check(h["on"] == "dest" and h["source"] == 0 and act.job()["bins"][h["dest"]]["key"] == right_key and h["strength"] == 1, "L1: on the right place, strength 1 before any try")
	var other: int = 1 - int(h["dest"])
	for i in 3:
		act.place(0, other)
	_check(act.hint()["strength"] == 3 and act.hint()["dest"] == h["dest"], "three wrong tries: strength 3")
	act.place(0, h["dest"])
	_check(act.hint()["strength"] == 1 and act.wrong_tries() == 0, "the next thing starts again from the base")
	var l2 = _m34_started(2, 3, "toy_shop")
	_check(l2.hint()["strength"] == 0 and l2.hint()["on"] == "dest", "L2: strength 0 before any try")
	l2.place(0, 1 - int(l2.hint()["dest"]))
	_check(l2.hint()["strength"] == 1, "L2: one wrong try, strength 1")


# 9
func _test_restock_last_turn_and_playable() -> void:
	print("\n[restock: last_turn, coins, playable]")
	var act = _m34_started(1, 4)
	var no_coins: bool = act.coins() == 0 and act.last_turn().is_empty()
	var right: int = act.hint()["dest"]
	act.place(0, 1 - right)
	act.place(0, 1 - right)
	act.place(0, right)
	_check(act.last_turn() == {"skill": "sort", "wrong": 2}, "after two wrong tries: { sort, 2 } (%s)" % str(act.last_turn()))
	act.place(0, act.hint()["dest"])
	_check(act.last_turn() == {"skill": "sort", "wrong": 0}, "after a clean one: { sort, 0 }")
	while not act.is_done():
		no_coins = no_coins and act.coins() == 0
		act.place(0, act.hint()["dest"])
	_check(no_coins and act.coins() == 0, "coins() is 0 throughout")
	var shipped = GameConfigCls.new().load_from("res://config.cfg")
	var wide = GameConfigCls.new().load_from("res://config.cfg").set_overrides({"hit_box_size": 0.36})
	var all := true
	var none := true
	for tid in M34_THEMES:
		all = all and _m34_restock().playable(Content.shared(), tid, shipped) and _m34_restock().playable(Content.shared(), tid)
		none = none and not _m34_restock().playable(Content.shared(), tid, wide)
	_check(all, "playable in every shipped theme with the shipped config")
	_check(none, "not playable with hit_box_size 0.36")
	_check(not _m34_restock().playable(Content.builtin(), "corner_shop", shipped), "not playable on the built-in tables")


# 10, 10b
func _test_restock_level() -> void:
	print("\n[restock: the level]")
	var answer := [2]
	var act = _m34_started(1, 3, "toy_shop", {"level_of": func(_skill: String) -> int: return answer[0]})
	_check(act.level() == 2 and act.job()["by"] in ["color", "size"] and act.job()["things"].size() == 4, "a level_of answering 2 gives an L2 job (%s)" % act.job()["by"])
	answer[0] = 3
	act.place(0, act.hint()["dest"])
	_check(act.level() == 2 and act.dests().size() == 2 and act.hint()["strength"] == 0, "the level does not change inside a visit")
	var asked := []
	var probe = _m34_started(1, 3, "toy_shop", {"level_of": func(skill: String) -> int:
		asked.append(skill)
		return 1})
	_check(asked == ["sort"] and probe.level() == 1, "it asks for the level of sort, once")
	var fixed = _m34_started(3, 3, "pet_shop")
	_check(fixed.level() == 3 and fixed.dests().size() == 3, "no level_of and fixed_level 3: L3")
	var bare = _m34_restock()
	bare.start({"content": Content.shared(), "seed": 3, "theme_id": "fruit_stand", "turns": 4})
	_check(bare.level() == 1 and bare.job()["by"] == "kind" and bare.dests().size() == 2, "no level_of and no config: L1")
	var high = _m34_started(1, 3, "pet_shop", {"level_of": func(_skill: String) -> int: return 9})
	_check(high.level() == 3, "a level above the skill's is clamped")
	var cfg = GameConfigCls.new().set_overrides({"fixed_level": 2})
	var ses = Session.new([{"activity": "restock", "turns": 5}], Content.shared(), cfg, 11, "toy_shop")
	ses.start()
	_check(ses.current().id() == "restock" and ses.current().job()["by"] in ["color", "size"], "a Session with fixed_level 2 starts its restock at L2")


func _m34_play(ses) -> Dictionary:
	var out := {"turns": [ses.turns_done()], "closed_early": false, "steps": 0}
	var guard := 0
	while not ses.is_closing() and guard < 200:
		guard += 1
		var h: Dictionary = ses.current().hint()
		var r: String = ses.place(int(h["source"]), int(h["dest"]))
		if r == "again":
			break
		out["turns"].append(ses.turns_done())
	out["steps"] = ses.steps()
	return out


# 11, 12
func _test_restock_session() -> void:
	print("\n[restock: the session]")
	var c := Content.shared()
	var cfg = GameConfigCls.new()
	var visit := {"activity": "restock", "turns": 4}
	var mix: PackedStringArray = SkillMix.block(10, cfg.order_skills)
	var plan: Array = Session.default_plan(cfg, 0, visit)
	_check(plan == [{"activity": "serve", "turns": 5, "skills": mix.slice(0, 5)}, visit, {"activity": "serve", "turns": 5, "skills": mix.slice(5, 10)}],
		"10 rounds: serve 5, restock 4, serve 5 (%s)" % str(plan))
	var one = GameConfigCls.new().set_overrides({"rounds_per_session": 1})
	_check(Session.default_plan(one, 0, visit) == [{"activity": "serve", "turns": 1, "skills": PackedStringArray(["find"])}, visit], "1 round: serve 1, restock 4")
	var seven = GameConfigCls.new().set_overrides({"rounds_per_session": 7})
	var p7: Array = Session.default_plan(seven, 0, visit)
	_check(p7[0]["turns"] == 4 and p7[2]["turns"] == 3, "7 rounds: 4 before, 3 after")
	var counting = GameConfigCls.new().set_overrides({"order_skills": "find,count,color"})
	var cmix: PackedStringArray = SkillMix.block(10, counting.order_skills, 1)
	var cplan: Array = Session.default_plan(counting, 1, visit)
	_check(cplan[0]["skills"] == cmix.slice(0, 5) and cplan[2]["skills"] == cmix.slice(5, 10), "the two blocks' skills are SkillMix.block(10, …) cut in two")
	var given := PackedStringArray(["find", "count", "find", "size", "find", "find", "color", "find", "shape", "find"])
	var gplan: Array = Session.default_plan(counting, 0, visit, given)
	_check(gplan[0]["skills"] == given.slice(0, 5) and gplan[2]["skills"] == given.slice(5, 10), "or the ten skills passed, cut in two")
	_check(Session.default_plan(counting, 0, visit, PackedStringArray(["count"]))[0]["skills"] == SkillMix.block(10, counting.order_skills).slice(0, 5), "a list of the wrong length is ignored")
	_check(Session.default_plan(cfg) == [{"activity": "serve", "turns": 10, "skills": SkillMix.block(10, cfg.order_skills)}]
		and Session.default_plan(counting, 3) == [{"activity": "serve", "turns": 10, "skills": SkillMix.block(10, counting.order_skills, 3)}],
		"default_plan(cfg) and default_plan(cfg, 3) are what they were")
	var keeps := {"activity": "restock", "turns": 4, "forced": {"by": "kind"}}
	_check(Session.default_plan(cfg, 0, keeps)[1] == keeps, "the visit keeps its forced")
	var ses = Session.new(plan, c, cfg, 7, "fruit_stand")
	ses.start()
	_check(ses.turns_total() == 14 and ses.turns_done() == 0 and ses.till() == 0, "turns_total() is 14")
	var played := _m34_play(ses)
	_check(played["turns"] == range(15), "played through: turns_done() runs 0..14 (%s)" % str(played["turns"]))
	_check(ses.till() == 10 and ses.steps() == 14 and ses.is_closing() and ses.wrong_total == 0, "till() ends at 10, steps() at 14, closing at the end")
	var mid = Session.new(plan, c, cfg, 7, "fruit_stand")
	mid.start()
	var ids := []
	var tills := []
	for i in 9:
		ids.append(mid.current().id())
		tills.append(mid.till())
		var h: Dictionary = mid.current().hint()
		mid.place(int(h["source"]), int(h["dest"]))
	_check(ids == ["serve", "serve", "serve", "serve", "serve", "restock", "restock", "restock", "restock"] and tills == [0, 1, 2, 3, 4, 5, 5, 5, 5]
		and mid.current().id() == "serve" and mid.till() == 5 and not mid.is_closing(), "the restock adds no coin")
	var b = Content.builtin()
	var dropped = Session.new([{"activity": "serve", "turns": 2}, {"activity": "restock", "turns": 4}], b, cfg, 1, "corner_shop")
	_check(dropped.turns_total() == 2, "an entry that is not playable in this theme is dropped")
	var only = Session.new([{"activity": "restock", "turns": 4}], b, cfg, 1, "corner_shop")
	only.start()
	_check(only.turns_total() == cfg.rounds_per_session and only.current().id() == "serve", "a plan of only that entry becomes the default plan")
	var wide = GameConfigCls.new().set_overrides({"hit_box_size": 0.36})
	_check(Session.new([{"activity": "serve", "turns": 2}, {"activity": "restock", "turns": 4}], c, wide, 1, "fruit_stand").turns_total() == 2, "and with too wide a hit box")
	var l2 = GameConfigCls.new().set_overrides({"fixed_level": 2})
	var forced_ok := true
	for s in range(1, 9):
		var fs = Session.new([{"activity": "restock", "turns": 5, "forced": {"by": "size"}}], c, l2, s, "toy_shop")
		fs.start()
		forced_ok = forced_ok and fs.current().job()["by"] == "size"
	_check(forced_ok, "an entry's forced reaches the activity")
	_check(Session.turns_for("restock", c, 1) == 4 and Session.turns_for("restock", c, 2) == 5 and Session.turns_for("restock", c, 3) == 6, "turns_for(restock): 4, 5, 6")
	_check(Session.turns_for("nope", c, 1) == 4 and Session.turns_for("serve", c, 1) == 4, "an activity with no skill: 4")
	_check(Session.SKILL_OF == {"restock": "sort"} and Session.KINDS.has("restock") and Session.KINDS.has("serve"), "KINDS and SKILL_OF name restock")


# 13
func _test_restock_zones() -> void:
	print("\n[restock: slot centres set by hand]")
	var T := ActivityLayout.THING
	var z = ZonesCls.new(1, 0.22, 0.33)
	var grid: Vector2 = z.slot_center(0)
	z.set_slot_centers(PackedVector2Array([T]))
	_check(z.slot_center(0) == T and z.item_at(T) == 0 and z.item_at(T + Vector2(0.10, 0.10)) == 0 and z.item_at(Vector2(0.66, 0.5)) == -1, "slot 0 is at THING and its hit box follows")
	_check(z.row_ys().is_empty(), "row_ys() is empty")
	z.set_slot_centers(PackedVector2Array([T, T]))
	_check(z.slot_center(0) == grid and z.row_ys().size() == 1, "a wrong-sized list gives the grid and its row")
	z.set_slot_centers(PackedVector2Array([T]))
	z.set_slot_centers(PackedVector2Array())
	_check(z.slot_center(0) == grid and z.row_ys().size() == 1, "[] gives the grid")
	z.set_slot_centers(PackedVector2Array([T]))
	z.configure(6, 0.22, 0.33)
	_check(z.slot_centers().size() == 6 and z.row_ys().size() == 2 and z.slot_center(0) != T, "configure restores the grid")


## A Session on one restock, with Zones and Select laid out as the controller does.
func _m34_loop(level: int, turns: int, seed_val: int, theme: String, mode: String) -> Array:
	var cfg = GameConfigCls.new().set_overrides({"fixed_level": level})
	var ses = Session.new([{"activity": "restock", "turns": turns}], Content.shared(), cfg, seed_val, theme)
	ses.start()
	var act = ses.current()
	var z = ZonesCls.new(1, cfg.hit_box_size, cfg.drop_zone_size)
	z.set_slot_centers(act.slot_centers())
	var rects: Array = []
	for d in act.dests():
		rects.append(d["rect"])
	z.set_dests(rects)
	return [ses, z, SelectCls.new(z, mode), cfg]


func _m34_carry(sel, mode: String, from: Vector2, to: Vector2) -> void:
	if mode == "drag":
		sel.feed(_pt(from.x, from.y, true))
		sel.feed(_pt(to.x, to.y, true))
		sel.feed(_pt(to.x, to.y, false))
	else:
		sel.feed(_pt(from.x, from.y, true))
		sel.feed(_pt(from.x, from.y, false))
		sel.feed(_pt(to.x, to.y, true))
		sel.feed(_pt(to.x, to.y, false))


# 14
func _test_restock_no_dead_end() -> void:
	print("\n[restock: no dead end]")
	var all_ok := true
	var worst := 0
	var why := ""
	for mode in ["drag", "tap_tap"]:
		for theme in M34_THEMES:
			for seed_val in range(1, 11):
				var made := _m34_loop(3, 6, seed_val, theme, mode)
				var ses = made[0]
				var z = made[1]
				var sel = made[2]
				var act = ses.current()
				var results: Array = []
				var blocked := PackedInt32Array()
				# The controller's rule: a blocked place is the same as nothing.
				sel.item_released.connect(func(s: int, d: int) -> void:
					results.append("home" if d < 0 or blocked.has(d) else ses.place(s, d)))
				var wrong_here := 0
				var steps := 0
				while not ses.is_closing() and steps < 200:
					steps += 1
					var h: Dictionary = act.hint()
					var right := int(h["dest"])
					blocked = PackedInt32Array()
					if TurnHelp.shown(int(h["strength"]), 0)["block_others"]:
						for j in act.dests().size():
							if j != right:
								blocked.append(j)
					var pick := right
					for j in act.dests().size():
						if j != right and not blocked.has(j):
							pick = j
							break
					results.clear()
					_m34_carry(sel, mode, z.slot_center(0), z.dest_rect(pick).get_center())
					if results.size() != 1 or results[0] == "home":
						all_ok = false
						why = "%s %s seed %d: %s" % [mode, theme, seed_val, str(results)]
						break
					if results[0] == "correct":
						wrong_here = 0
					else:
						wrong_here += 1
						worst = maxi(worst, wrong_here)
				if not ses.is_closing() or act.turn() != 6:
					all_ok = false
					why = "%s %s seed %d did not finish" % [mode, theme, seed_val]
	_check(all_ok, "a restock of 6 at L3, seeds 1..10, both modes, every theme: the worst helper finishes %s" % why)
	_check(worst == GameConfigCls.new().help_clear_after, "with at most help_clear_after wrong tries on any thing (%d)" % worst)
	for mode in ["drag", "tap_tap"]:
		var made := _m34_loop(1, 4, 3, "fruit_stand", mode)
		var ses = made[0]
		var z = made[1]
		var sel = made[2]
		var got: Array = []
		sel.item_released.connect(func(s: int, d: int) -> void: got.append([s, d]))
		_m34_carry(sel, mode, z.slot_center(0), Vector2(0.10, 0.50))
		_m34_carry(sel, mode, z.slot_center(0), Vector2(0.50, 0.62))
		_check(got == [[0, -1], [0, -1]] and ses.wrong_total == 0 and ses.turns_done() == 0 and ses.current().wrong_tries() == 0,
			"%s: let go over the strip or over nothing, the thing goes home and nothing changes (%s)" % [mode, str(got)])
		var taps := [0]
		sel.customer_tapped.connect(func() -> void: taps[0] += 1)
		sel.feed(_pt(0.10, 0.50, true))
		sel.feed(_pt(0.10, 0.50, false))
		_check(taps[0] == 1, "%s: a tap on the strip with empty hands still asks again" % mode)


# 15
func _test_restock_hint_is_enough() -> void:
	print("\n[restock: watching the hint is enough]")
	var clean := true
	for theme in M34_THEMES:
		for seed_val in range(1, 6):
			var ses = _m34_loop(1, 4, seed_val, theme, "drag")[0]
			while not ses.is_closing():
				var h: Dictionary = ses.current().hint()
				clean = clean and int(h["strength"]) >= 1 and ses.place(0, int(h["dest"])) == "correct"
			clean = clean and ses.wrong_total == 0
	_check(clean, "L1: a helper that only uses hint().dest finishes with no wrong try, and the hint shows from the start")
	var waited := true
	for theme in M34_THEMES:
		var ses = _m34_loop(2, 5, 4, theme, "drag")[0]
		var guard := 0
		while not ses.is_closing() and guard < 20:
			guard += 1
			var help = TurnHelp.new(8.0)
			var h: Dictionary = ses.current().hint()
			waited = waited and not TurnHelp.shown(int(h["strength"]), help.quiet_step())["wiggle"]
			for k in 64:
				help.tick(0.25, true)
			waited = waited and TurnHelp.shown(int(h["strength"]), help.quiet_step())["wiggle"]
			waited = waited and ses.place(0, int(h["dest"])) == "correct"
		waited = waited and ses.is_closing()
	_check(waited, "L2: nothing shows at first; after 16 quiet seconds the wiggle does, and following it finishes")


## A shop on a plan. Returns [shop, StepProvider, FakeSpeech, the spoken log as it was on ready].
func _m34_shop(plan: Array, theme := "fruit_stand", overrides := {}, mode := "drag") -> Array:
	var sp := StepProvider.new()
	var shop = load("res://scenes/shop.tscn").instantiate()
	var cfg = _plain_shop_config()
	var o := {"interaction_mode": mode}
	o.merge(overrides, true)
	cfg.set_overrides(o)
	shop.set_config_override(cfg)
	shop.set_provider_override(sp)
	shop.set_model_seed(SEED)
	shop.set_theme_override(theme)
	shop.set_plan_override(plan)
	shop._no_scene_change = true
	get_root().add_child(shop)
	await process_frame
	var on_ready: Array = shop.audio().spoken_log()
	var fake := FakeSpeech.new()
	fake.auto = true
	var audio: ShopAudio = shop.audio()
	audio.set_clip_lookup(_no_clips)
	audio.stop_speech()
	audio.set_speech_backend(fake)
	return [shop, sp, fake, on_ready]


## Let go of the thing over a place and wait while the shop is busy (or until it asks to close).
func _m34_drop(shop, dest: int, limit := 5.0) -> void:
	shop._on_item_released(0, dest)
	await _m34_free(shop, limit)


func _m34_free(shop, limit := 6.0) -> void:
	var waited := 0.0
	while shop._busy and not shop.closing_asked() and waited < limit:
		await process_frame
		waited += get_root().get_process_delta_time()


func _m34_right(shop) -> int:
	return int(shop.session().current().hint()["dest"])


func _m34_cues(shop, cue: String) -> int:
	var n := 0
	for c in shop.audio().cue_log():
		if c == cue:
			n += 1
	return n


# 16
func _test_restock_shop_visit() -> void:
	print("\n[restock, shop: a visit of four]")
	SessionState.last_till = 99
	var made: Array = await _m34_shop([{"activity": "restock", "turns": 4}])
	var shop = made[0]
	var on_ready: Array = made[3]
	_check(on_ready.size() == 1 and on_ready[0]["slug"] == "activity_restock" and on_ready[0]["customer"] == 0, "on ready it says activity_restock, with customer 0 (%s)" % str(on_ready))
	_check(shop.bubble().visible and shop.bubble().shown_sprites() == ["card_restock"], "the bubble shows card_restock")
	_check(shop._customer.texture == AssetLibraryCls.texture("shopkeeper") and shop._customer_no == 0, "the shopkeeper hosts, in the helper voice")
	_check(shop.bins().size() == 2 and shop.crate().visible and shop.crate().texture == AssetLibraryCls.texture("crate"), "two places and the crate")
	var crate_h: float = shop.crate().texture.get_height() * shop.crate().scale.y
	_check(is_equal_approx(crate_h, 260.0) and shop.crate().position.is_equal_approx(ActivityLayout.CRATE * shop.DESIGN), "the crate is 260 px high at CRATE")
	var spr: Sprite2D = shop.shelf_sprite(0)
	var want: Vector2 = ActivityLayout.THING * shop.DESIGN
	# The thing bobs 6 px each way about its place (_animate_idle).
	_check(shop._shelf_sprites.size() == 1 and absf(spr.position.x - want.x) <= 1.0 and absf(spr.position.y - want.y) <= 6.5 and spr.visible,
		"one thing, at THING (%s)" % str(spr.position))
	_check(shop.shelf_boards().board_rects().size() == 1, "the counter alone: no shelf board")
	_check(shop.model() == null and shop.session().current().id() == "restock", "model() is null on a restock")
	var tags_ok := true
	for bv in shop.bins():
		tags_ok = tags_ok and bv.label_sprites().size() == 2 and bv.held_count() == 0
	_check(tags_ok, "each place has a tag of two pictures and holds nothing")
	await process_frame
	var right := _m34_right(shop)
	_check(shop.bins()[right].look()["glow"] == 1 and shop.bins()[1 - right].look()["glow"] == 0, "L1: the right place is framed from the start")
	var said := _slugs(shop).size()
	var pulses: int = shop.bubble().pulse_count()
	var first_sprite: String = shop.session().current().sources()[0]["sprite"]
	shop._on_item_released(0, right)
	_check(shop._busy and not shop._confetti.emitting, "a right drop: busy for the flight, no confetti")
	await _m34_free(shop)
	_check(not shop._busy and _slugs(shop).size() == said and not shop._confetti.emitting and _m34_cues(shop, "cheer") == 0, "nothing was said, no cheer, no confetti")
	_check(shop._customer.position.is_equal_approx(shop._stand_pos()) and is_equal_approx(shop._customer.modulate.a, 1.0), "the host has not moved")
	_check(shop.bins()[right].held_count() == 1 and shop.bins()[1 - right].held_count() == 0, "the place holds one thing")
	_check(shop._till_label.text == "0" and shop._coins_root.get_child_count() == 0 and _m34_cues(shop, "coin") == 0, "the till shows 0 and no coin was spawned")
	_check(shop.bubble().visible and shop.bubble().scale == Vector2.ONE and shop.bubble().shown_sprites() == ["card_restock"] and shop.bubble().pulse_count() == pulses,
		"the bubble is still shown and did not pop in again")
	_check(shop.shelf_sprite(0).visible and shop.session().current().turn() == 1 and shop._drawn[0] != "" and first_sprite != "", "the next thing is out")
	# A wrong drop.
	right = _m34_right(shop)
	var oops: String = shop.session().current().again_lines(0)[0]
	shop._on_item_released(0, 1 - right)
	await process_frame
	await process_frame
	var after := _slugs(shop)
	_check(after.size() == said + 1 and after[-1] == oops and shop.audio().spoken_log()[-1]["customer"] == 0, "a wrong drop: exactly the thing's oops line, customer 0, not the invitation again (%s)" % str(after))
	_check(_m34_cues(shop, "giggle") == 1 and shop.bubble().pulse_count() == pulses + 1, "a giggle, and the bubble pulses")
	_check(shop.bins()[right].look()["glow"] >= 1 and shop.session().current().wrong_tries() == 1, "the right place glows, and the wrong drop was counted as one try")
	_check(shop.shelf_sprite(0).modulate == Color.WHITE and shop.shelf_sprite(0).rotation == 0.0, "the thing keeps its plain look")
	await _idle(0.5)
	await _m34_drop(shop, _m34_right(shop))
	await _m34_drop(shop, _m34_right(shop))
	_check(shop.session().current().turn() == 3 and _slugs(shop).size() == said + 1, "three put away, still nothing more said")
	var last := _m34_right(shop)
	shop._on_item_released(0, last)
	_check(shop._confetti.emitting and _m34_cues(shop, "cheer") == 1, "the last thing: the cheer and confetti, once")
	var mid: Vector2 = ActivityLayout.BINS.get_center() * shop.DESIGN
	_check(shop._confetti.position.is_equal_approx(mid), "the confetti is over the places")
	await _m34_free(shop, 8.0)
	_check(_slugs(shop)[-1] == "done_restock" and _slugs(shop).size() == said + 2 and shop.audio().spoken_log()[-1]["customer"] == 0, "it ends with done_restock, customer 0")
	_check(shop.closing_asked() and SessionState.last_till == 0 and shop._coins_root.get_child_count() == 0, "the shop closes with last_till 0")
	var held := 0
	for bv in shop.bins():
		held += bv.held_count()
	_check(held == 4 and not shop.shelf_sprite(0).visible, "all four are on the shelves and nothing is left by the crate")
	_drop_scene(shop)
	SessionState.last_till = 0
	await _idle(0.1)


# 17
func _test_restock_shop_help() -> void:
	print("\n[restock, shop: three wrong tries]")
	var made: Array = await _m34_shop([{"activity": "restock", "turns": 4}])
	var shop = made[0]
	var right := _m34_right(shop)
	var other := 1 - right
	var spr: Sprite2D = shop.shelf_sprite(0)
	await process_frame
	var scale_before: Vector2 = spr.scale
	for i in 3:
		shop._on_item_released(0, other)
		await _idle(0.45)
	await process_frame
	_check(shop.session().current().wrong_tries() == 3 and shop.session().wrong_total == 3, "three wrong tries")
	_check(shop.bins()[other].look()["back"] and not shop.bins()[right].look()["back"] and shop.bins()[right].look()["glow"] == 2, "the other place steps back; the right one is framed strongly")
	_check(shop.bins()[other].scale.x < 0.9 and shop.bins()[other].modulate.a < 0.5 and is_equal_approx(shop.bins()[right].modulate.a, 1.0), "small and pale (scale %.2f, alpha %.2f)" % [shop.bins()[other].scale.x, shop.bins()[other].modulate.a])
	_check(spr.scale.is_equal_approx(scale_before) and is_equal_approx(spr.modulate.a, 1.0) and spr.modulate == Color.WHITE, "the thing's own size and colour are unchanged")
	_check(not shop._select.is_blocked(0) and shop.help_look()["blocked"].is_empty(), "and the thing can still be picked up")
	var o: Dictionary = shop.bot_observe()
	_check(o["dests"][other]["blocked"] == true and o["dests"][right]["blocked"] == false and o["match"] == right, "bot_observe: the other place is blocked, match is the right one")
	var giggles := _m34_cues(shop, "giggle")
	var said := _slugs(shop).size()
	shop._on_item_released(0, other)
	await process_frame
	_check(shop.session().current().wrong_tries() == 3 and shop.session().wrong_total == 3 and _m34_cues(shop, "giggle") == giggles
		and _slugs(shop).size() == said and not shop._busy, "a drop on the blocked place changes nothing: no giggle, no wrong try")
	await _idle(0.45)
	await _m34_drop(shop, right)
	await process_frame
	var none_back := true
	for bv in shop.bins():
		none_back = none_back and not bv.look()["back"] and is_equal_approx(bv.modulate.a, 1.0) and is_equal_approx(bv.scale.x, 1.0)
	var o2: Dictionary = shop.bot_observe()
	_check(shop.session().current().turn() == 1 and none_back and not o2["dests"][0]["blocked"] and not o2["dests"][1]["blocked"], "the right place takes it, and the next thing starts with no place blocked")
	_check(o2["turns_done"] == 1 and o2["rounds_total"] == 4 and o2["till"] == 0 and o2["sources"].size() == 1, "bot_observe: turns_done 1 of 4, till 0")
	_drop_scene(shop)
	await _idle(0.1)


# 18
func _test_restock_shop_quiet() -> void:
	print("\n[restock, shop: quiet time]")
	var made: Array = await _m34_shop([{"activity": "restock", "turns": 5}], "toy_shop", {"fixed_level": 2})
	var shop = made[0]
	var fake: FakeSpeech = made[2]
	shop.set_process(false)
	var right := _m34_right(shop)
	shop._process(0.0)
	_check(shop.bins()[right].look()["glow"] == 0 and _slugs(shop) == PackedStringArray(["activity_restock"]), "L2: no frame before a try")
	var pulses: int = shop.bubble().pulse_count()
	await _help_step(shop, 7.75, fake)
	_check(_slugs(shop).size() == 1, "7.75 quiet seconds: nothing more")
	await _help_step(shop, 0.25, fake)
	_check(_slugs(shop) == PackedStringArray(["activity_restock", "activity_restock"]) and shop.bubble().pulse_count() == pulses + 1
		and shop.audio().spoken_log()[-1]["customer"] == 0, "8 quiet seconds: the invitation once more, in the helper voice")
	await _help_step(shop, 8.0, fake)
	shop._process(0.0)   # the look worked out at the end of a frame is drawn in the next
	_check(shop.bins()[right].look()["wiggle"] and shop.bins()[right].look()["glow"] == 1 and not shop.bins()[1 - right].look()["wiggle"], "16: the right place wiggles and is framed softly")
	ViewClockCls.freeze(0.0)
	shop._process(0.0)
	_check(is_equal_approx(shop.bins()[right].rotation, 0.05) and shop.shelf_sprite(0).rotation == 0.0 and shop.shelf_sprite(0).modulate == Color.WHITE,
		"with the clock frozen at 0 the place is turned 0.05 and the thing is upright")
	ViewClockCls.unfreeze()
	_check(_slugs(shop).size() == 2, "the wiggle said nothing")
	_drop_scene(shop)
	await _idle(0.1)


## One whole carry through the input seam, a frame per sample. `check` runs while the thing is held over `to`.
func _m34_finger(shop, sp: StepProvider, mode: String, from: Vector2, to: Vector2, check: Callable = Callable()) -> void:
	await process_frame   # a caller that waited on a timer is back in step with the frames
	await _feed(sp, from.x, from.y, true)
	if mode == "tap_tap":
		await _feed(sp, from.x, from.y, false)
		await _feed(sp, to.x, to.y, true)
	await _feed(sp, to.x, to.y, true)
	if check.is_valid():
		await _idle(0.25)
		await process_frame
		check.call()
	await _feed(sp, to.x, to.y, false)


# 19
func _test_restock_shop_in_a_plan() -> void:
	print("\n[restock, shop: a visit between customers]")
	for mode in ["drag", "tap_tap"]:
		SessionState.last_till = 99
		var plan := [{"activity": "serve", "turns": 1}, {"activity": "restock", "turns": 4}, {"activity": "serve", "turns": 1}]
		var made: Array = await _m34_shop(plan, "fruit_stand", {}, mode)
		var shop = made[0]
		var sp: StepProvider = made[1]
		var strip: Vector2 = shop._zones.customer_zone().get_center()
		_check(shop.bins().is_empty() and not shop.crate().visible and shop._shelf_sprites.size() == 6 and shop.model() != null, "%s: it opens on a customer, with no places" % mode)
		await _m34_finger(shop, sp, mode, shop._zones.slot_center(shop.model().order_slot()), strip)
		await _m34_free(shop)
		_check(shop.session().current().id() == "restock" and shop._shelf_sprites.size() == 1 and shop.bins().size() == 2 and shop.crate().visible,
			"%s: after the first customer, one thing, the places and the crate" % mode)
		_check(shop._customer.texture == AssetLibraryCls.texture("shopkeeper") and shop._customer.position.is_equal_approx(shop._stand_pos())
			and shop.shelf_boards().board_rects().size() == 1 and _slugs(shop)[-1] == "activity_restock", "%s: the shopkeeper hosts and invites" % mode)
		_check(shop._coins_root.get_child_count() == 1 and shop._till_label.text == "1", "%s: the customer's coin is on the counter" % mode)
		await _idle(0.4)   # the first thing comes out of the crate
		for k in 4:
			var right := _m34_right(shop)
			var at: Vector2 = shop._zones.dest_rect(right).get_center()
			var seen := {}
			var check := func() -> void:
				seen["glow"] = shop.glow().modulate.a
				seen["over"] = shop.bins()[right].look()["over"]
				seen["other"] = shop.bins()[1 - right].look()["over"]
				seen["scale"] = shop.bins()[right].scale.x
			await _m34_finger(shop, sp, mode, ActivityLayout.THING, at, check if k == 0 else Callable())
			if k == 0:
				_check(is_equal_approx(seen.get("glow", -1.0), Style.GLOW_REST) and seen.get("over", false) == true and seen.get("other", true) == false
					and is_equal_approx(seen.get("scale", 0.0), 1.05), "%s: held over a place, the pool of light stays at rest and that place is a touch larger (%s)" % [mode, str(seen)])
			await _m34_free(shop)
			if k == 0:
				_check(not shop.bins()[right].look()["over"] and shop.bins()[right].held_count() == 1, "%s: let go, it is put away and the place is its own size" % mode)
			await _idle(0.35)
		_check(shop.session().current().id() == "serve" and shop.bins().is_empty() and not shop.crate().visible, "%s: after the restock the places and the crate are gone" % mode)
		_check(shop._shelf_sprites.size() == 6 and shop.model() != null and shop._customer.texture != AssetLibraryCls.texture("shopkeeper")
			and shop.shelf_boards().board_rects().size() > 1, "%s: a customer, six things and the shelf boards are back" % mode)
		_check(shop._coins_root.get_child_count() == 1 and shop._till_label.text == "1" and "done_restock" in _slugs(shop), "%s: the restock added no coin" % mode)
		var seen2 := {}
		await _m34_finger(shop, sp, mode, shop._zones.slot_center(shop.model().order_slot()), strip, func() -> void: seen2["glow"] = shop.glow().modulate.a)
		_check(is_equal_approx(seen2.get("glow", -1.0), Style.GLOW_OVER), "%s: a thing held over the strip brightens the pool of light again" % mode)
		await _m34_free(shop, 8.0)
		_check(shop.closing_asked() and SessionState.last_till == 2 and shop.session().turns_done() == 6, "%s: the session closes with last_till 2" % mode)
		_drop_scene(shop)
		await _idle(0.1)
	SessionState.last_till = 0


# 20
func _test_restock_shop_sizes() -> void:
	print("\n[restock, shop: three places]")
	var made: Array = await _m34_shop([{"activity": "restock", "turns": 6, "forced": {"by": "kind"}}], "pet_shop", {"fixed_level": 3})
	var shop = made[0]
	_check(shop.bins().size() == 3 and shop._zones.dest_count() == 3 and shop._zones.dests_big_enough(), "three places, each big enough")
	var inside := true
	var before := []
	for j in 3:
		var col: Rect2 = shop._zones.dest_rect(j)
		var col_px := Rect2(col.position * shop.DESIGN, col.size * shop.DESIGN)
		var pic: Rect2 = shop.bins()[j].picture_rect()
		inside = inside and col_px.encloses(pic) and pic.size.x > 300.0
		before.append([col, pic, shop.bins()[j].global_position - shop.global_position])
	_check(inside, "every place's picture lies inside its column")
	_check(is_equal_approx(shop._zones.slot_rect(0).size.x, shop._config.hit_box_size), "the thing keeps its full hit box")
	shop.fit_to(ScreenFitCls.visible_for_window(Vector2(1280, 800)))
	var same := true
	for j in 3:
		same = same and shop._zones.dest_rect(j) == before[j][0] and shop.bins()[j].picture_rect() == before[j][1] \
			and (shop.bins()[j].global_position - shop.global_position).is_equal_approx(before[j][2])
	_check(same, "fitting a 1280x800 window changes none of it")
	_drop_scene(shop)
	await _idle(0.1)


func _m34_obs(turns_done: int, mode := "drag", held := -1, blocked := [false, false]) -> Dictionary:
	return {"screen": "shop", "busy": false, "attracting": false, "mode": mode, "held": held,
		"prompt": ["card_restock"], "wanted": [{"sprite": "card_restock", "scale": 1.0}],
		"sources": [{"slot": 0, "sprite": "item_banana", "scale": 1.0, "at": Vector2(0.66, 0.76), "blocked": false}],
		"dests": [{"slot": 0, "sprite": "bin_shelf", "at": Vector2(0.47, 0.325), "blocked": blocked[0]},
			{"slot": 1, "sprite": "bin_shelf", "at": Vector2(0.81, 0.325), "blocked": blocked[1]}],
		"dest_at": Vector2(0.165, 0.55), "match": 1, "turns_done": turns_done, "till": 0, "rounds_total": 200, "wrong_total": 0, "steps": turns_done}


# 21
func _test_restock_bot_brain() -> void:
	print("\n[restock: the bot's places rule]")
	var Brain = load(BOT_BRAIN_PATH)
	var b = Brain.new(1, 0.0)
	var a: Dictionary = b.next_action(_m34_obs(0))
	_check(a.get("kind") == "drag" and (a["from"] as Vector2).is_equal_approx(Vector2(0.66, 0.76)) and (a["to"] as Vector2).is_equal_approx(Vector2(0.81, 0.325)),
		"a drag from the source to dests[match]")
	var t = Brain.new(1, 0.0)
	var t1: Dictionary = t.next_action(_m34_obs(0, "tap_tap"))
	var t2: Dictionary = t.next_action(_m34_obs(0, "tap_tap", 0))
	_check(t1.get("kind") == "tap" and (t1["at"] as Vector2).is_equal_approx(Vector2(0.66, 0.76)) and t2.get("kind") == "tap"
		and (t2["at"] as Vector2).is_equal_approx(Vector2(0.81, 0.325)), "tap_tap: a tap on the source, then on the place")
	var m = Brain.new(42, 0.5)
	var wrong := 0
	for i in 200:
		var act: Dictionary = m.next_action(_m34_obs(i))
		if (act["to"] as Vector2).is_equal_approx(Vector2(0.47, 0.325)):
			wrong += 1
	_check(wrong >= 60 and wrong <= 140, "rate 0.5 over 200 fresh things: %d wrong picks (60..140)" % wrong)
	var m2 = Brain.new(7, 0.5)
	var never_twice := true
	var saw := false
	for i in 200:
		var act: Dictionary = m2.next_action(_m34_obs(i))
		if (act["to"] as Vector2).is_equal_approx(Vector2(0.47, 0.325)):
			saw = true
			never_twice = never_twice and (m2.next_action(_m34_obs(i))["to"] as Vector2).is_equal_approx(Vector2(0.81, 0.325))
	_check(saw and never_twice, "the same turns_done after a wrong pick gets the right place")
	var m3 = Brain.new(9, 0.5)
	var on_blocked := false
	for i in 200:
		var act: Dictionary = m3.next_action(_m34_obs(i, "drag", -1, [true, false]))
		on_blocked = on_blocked or (act["to"] as Vector2).is_equal_approx(Vector2(0.47, 0.325))
	_check(not on_blocked, "a wrong pick never lands on a blocked place")
	var m4 = Brain.new(11, 0.5)
	var tap_wrong := 0
	var tap_ok := true
	for i in 100:
		var first: Dictionary = m4.next_action(_m34_obs(i, "tap_tap"))
		var second: Dictionary = m4.next_action(_m34_obs(i, "tap_tap", 0))
		tap_ok = tap_ok and (first["at"] as Vector2).is_equal_approx(Vector2(0.66, 0.76))
		if (second["at"] as Vector2).is_equal_approx(Vector2(0.47, 0.325)):
			tap_wrong += 1
	_check(tap_ok and tap_wrong >= 25 and tap_wrong <= 75, "tap_tap makes its mistakes on the second tap (%d of 100)" % tap_wrong)
	var plain := {"screen": "shop", "busy": false, "attracting": false, "mode": "drag", "held": -1, "prompt": ["item_apple"],
		"sources": [{"slot": 0, "sprite": "item_apple", "at": Vector2(0.5, 0.3)}, {"slot": 1, "sprite": "item_hat", "at": Vector2(0.7, 0.3)}],
		"dest_at": Vector2(0.15, 0.55)}
	var p: Dictionary = Brain.new(1, 0.0).next_action(plain)
	_check(p.get("kind") == "drag" and (p["to"] as Vector2).is_equal_approx(Vector2(0.15, 0.55)), "an observation without match behaves as before")
	var Run = load(BOT_RUN_PATH)
	_check(Run.result_line({"ok": true, "theme": "x", "seed": 1, "mode": "drag", "rounds": 14, "rounds_total": 14, "wrong": 0, "actions": 1, "game_seconds": 1.0, "max_idle": 0.0})
		.contains("rounds=14/14"), "the result line still prints rounds=a/b")


# 21b
func _test_restock_dev_args() -> void:
	print("\n[restock: --plan and --activities]")
	var a: Dictionary = DevArgsCls.parse(PackedStringArray(["--plan=serve:2,restock:4,serve:1"]))
	_check(a.get("plan") == [{"activity": "serve", "turns": 2}, {"activity": "restock", "turns": 4}, {"activity": "serve", "turns": 1}], "--plan: three entries in order (%s)" % str(a.get("plan")))
	var b: Dictionary = DevArgsCls.parse(PackedStringArray(["--plan=serve,restock:0,restock:x,restock:-2,serve:3"]))
	_check(b.get("plan") == [{"activity": "serve", "turns": 3}], "an entry with no number, or a number below 1, is left out (%s)" % str(b.get("plan")))
	_check(DevArgsCls.parse(PackedStringArray(["--activities=restock"])).get("activities") == "restock", "--activities=restock")
	var none: Dictionary = DevArgsCls.parse(PackedStringArray(["--activities="]))
	_check(none.has("activities") and none["activities"] == "", "--activities= with nothing after it means none")
	_check(not DevArgsCls.parse(PackedStringArray(["--bot"])).has("activities") and not DevArgsCls.parse(PackedStringArray(["--bot"])).has("plan"), "neither key without its flag")


# 22
func _test_restock_config() -> void:
	print("\n[restock: the knob]")
	_check(GameConfigCls.new().activities == PackedStringArray(), "activities is [] in code")
	var f = GameConfigCls.new().load_from("res://config.cfg")
	_check(f.activities.size() >= 1 and f.activities[0] == "restock", "config.cfg: a list that begins with restock (%s)" % str(f.activities))
	_check(GameConfigCls.ACTIVITIES == ["restock", "coins", "bagging", "shapes"], "the names the game knows")
	var o = GameConfigCls.new().set_overrides({"activities": "coins, nope,restock,restock"})
	_check(o.activities == PackedStringArray(["coins", "restock"]), "a comma string: unknown names dropped, order kept, none twice (%s)" % str(o.activities))
	_check(GameConfigCls.new().set_overrides({"activities": ["restock", "x"]}).activities == PackedStringArray(["restock"]), "an array")
	_check(f.set_overrides({"activities": ""}).activities.is_empty(), "\"\" means none")
	_check(_plain_shop_config().activities.is_empty(), "_plain_shop_config() pins none")


# 23
func _test_restock_lines_and_pictures() -> void:
	print("\n[restock: lines and pictures]")
	_check(LinesCls.text("activity_restock") == "Let's put these away." and LinesCls.text("done_restock") == "All put away!", "the two lines")
	var csv := FileAccess.get_file_as_string(_csv_path())
	_check(csv.contains('activity_restock,af_bella,1.0,"Let\'s put these away."') and csv.contains('done_restock,af_bella,1.0,"All put away!"'), "their CSV rows, in the helper voice")
	var Art = load("res://scripts/dev/sprite_art.gd")
	var slugs: PackedStringArray = Art.prop_slugs()
	_check(slugs.size() == 13 and slugs[0] == "bin_shelf" and slugs[1] == "crate" and slugs[2] == "card_restock" and slugs[3] == "swatch_red" and slugs[12] == "swatch_white",
		"prop_slugs(): the three props, then ten swatches (%s)" % str(slugs))
	var found := true
	var sizes := true
	for sl in slugs:
		found = found and AssetLibraryCls.sprite_path(sl) != "" and not Art.prop_parts(sl).is_empty()
		if AssetLibraryCls.sprite_path(sl) != "":
			var img: Image = AssetLibraryCls.texture(sl).get_image()
			var want := int(Art.PROP_PX.get(sl, Style.ITEM_PX))
			sizes = sizes and img.get_width() == want and img.get_height() == want and img.get_pixel(0, 0).a < 0.01
	_check(found, "every prop has parts and a picture file")
	_check(sizes and Art.PROP_PX == {"bin_shelf": 512, "crate": 512}, "bin_shelf and crate are 512 px, the others 256, each with a clear corner")
	_check(Art.prop_parts("nope").is_empty(), "no parts for an unknown slug")
	var true_colours := true
	for col in Content.COLORS:
		var got: String = Palette.nearest_name(Art.main_color_of(Art.prop_parts("swatch_" + col)))
		if got != col:
			true_colours = false
			print("    swatch_%s reads as %s" % [col, got])
	_check(true_colours, "every swatch's main colour is its own")
	var assets := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/assets.csv").simplify_path())
	var rows := true
	for sl in slugs:
		rows = rows and assets.contains("\n%s,sprites,\"" % sl)
	_check(rows and assets.contains('swatch_red,sprites,"a round splat of red paint, one object, isolated on a plain flat background"'), "each has its assets.csv row")
	var r: Dictionary = AssetCheckCls.report(Content.from_dir(Content.DIR))
	_check(r["sprites_wanted"] == 146 and r["sprites_found"] == 146, "AssetCheck wants and finds thirteen more sprites: 146 (%d/%d)" % [r["sprites_found"], r["sprites_wanted"]])


# 24
func _test_restock_rules_plain() -> void:
	print("\n[restock: rules stay plain]")
	var clean := true
	for path in ["res://scripts/activity_layout.gd", "res://scripts/activities/bins_activity.gd", "res://scripts/activities/restock_activity.gd", "res://scripts/bins_maker.gd"]:
		var src := FileAccess.get_file_as_string(path)
		clean = clean and src != ""
		for needle in ["extends Node", "Texture", "Sprite", "get_tree"]:
			if src.find(needle) >= 0:
				clean = false
				print("    %s mentions %s" % [path, needle])
	_check(clean, "no extends Node, Texture, Sprite or get_tree in the four rule files")


# The seven fixtures (the spec's table).
func _test_restock_fixtures() -> void:
	print("\n[restock: the fixtures]")
	ViewClockCls.freeze(0.0)
	var start = _add_fixture("restock_kind_start")
	await process_frame
	var act = start.session().current()
	_check(act.id() == "restock" and act.level() == 1 and act.job()["by"] == "kind" and act.turn() == 0 and start.bins().size() == 2
		and start.session().turns_total() == 4 and start.session().theme_id() == "fruit_stand", "restock_kind_start: L1, kind, nothing done")
	_check(start.bins()[_m34_right(start)].look()["glow"] == 1 and start.crate().visible, "restock_kind_start: the right shelf is framed")
	_drop_fixture(start)
	var mid = _add_fixture("restock_kind_mid")
	await process_frame
	_check(mid.session().current().turn() == 2 and mid.bins()[0].held_count() == 1 and mid.bins()[1].held_count() == 1 and mid.shelf_sprite(0).visible,
		"restock_kind_mid: one thing on each shelf, the third out")
	_drop_fixture(mid)
	var col = _add_fixture("restock_color")
	await process_frame
	var cact = col.session().current()
	_check(cact.level() == 2 and cact.job()["by"] == "color" and cact.turn() == 1 and col.session().theme_id() == "toy_shop"
		and col.bins()[0].look()["glow"] == 0 and col.bins()[1].look()["glow"] == 0 and str(col.bins()[0].label_sprites()[0]).begins_with("swatch_"),
		"restock_color: L2, colour, one done, swatch tags, no frame")
	_drop_fixture(col)
	var siz = _add_fixture("restock_size")
	await process_frame
	var sact = siz.session().current()
	_check(sact.job()["by"] == "size" and sact.turn() == 2 and siz.bins()[0].held_count() == 1 and siz.bins()[1].held_count() == 1 and siz.bins()[0].label_sprites().size() == 2,
		"restock_size: L2, size, one thing on each shelf")
	_drop_fixture(siz)
	var three = _add_fixture("restock_three")
	await process_frame
	_check(three.bins().size() == 3 and three.session().current().turn() == 3 and three.session().current().job()["by"] == "kind"
		and three.session().theme_id() == "pet_shop" and three._zones.dests_big_enough(), "restock_three: three shelves, three done")
	_drop_fixture(three)
	var help = _add_fixture("restock_help_3")
	await process_frame
	var hr := _m34_right(help)
	_check(help.session().current().wrong_tries() == 3 and help.bins()[1 - hr].look()["back"] and is_equal_approx(help.bins()[1 - hr].scale.x, 0.85)
		and is_equal_approx(help.bins()[1 - hr].modulate.a, 0.4) and help.bins()[hr].look()["glow"] == 2 and help.shelf_sprite(0).modulate == Color.WHITE,
		"restock_help_3: the other shelf small and pale at once, the right one framed strongly, the thing unchanged")
	_check(help.audio().spoken_log().is_empty() or not help.audio().is_speaking(), "restock_help_3: nothing is left being said")
	_drop_fixture(help)
	var held = _add_fixture("restock_held")
	await process_frame
	var over := -1
	for j in held.bins().size():
		if held.bins()[j].look()["over"]:
			over = j
	_check(held._held_slot == 0 and over == held._zones.dest_at(Vector2(0.5, 0.3)) and over >= 0 and held.shelf_sprite(0).z_index == 10
		and is_equal_approx(held.glow().modulate.a, Style.GLOW_REST) and held.shelf_sprite(0).position.is_equal_approx(Vector2(0.5, 0.3) * held.DESIGN),
		"restock_held: the thing is over a shelf, that shelf a touch larger, the pool of light at rest")
	_drop_fixture(held)
	# The pictures from before this item keep their plan: no visit in the middle.
	var plain = _add_fixture("shop_order")
	await process_frame
	_check(plain.session().turns_total() == 10 and plain._config.activities.is_empty() and plain.bins().is_empty() and not plain.crate().visible,
		"shop_order: still ten serving turns, no places")
	_drop_fixture(plain)
	ViewClockCls.unfreeze()
	await _idle(0.1)
