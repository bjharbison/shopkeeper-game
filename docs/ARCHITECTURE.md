# Shopkeeper — architecture

Written by the Design run on 2026-12-11 from the code on `main` (68dfd7a). Part 1 is the game as it is. Part 2 is where it has to go for v1.0 and in what order. Where part 2 and the code disagree, part 2 is the plan and the code is what is true today. `CLAUDE.md` holds the hard boundaries; this document shows how the code keeps them.

## Part 1 — as built

### Layers

```
hardware ─► game/input/        the only code that sees InputEvent or pixels
              │  Pointer {t, x, y, down, present}, x/y normalized 0..1
              ▼
            rules (plain RefCounted, no nodes, no textures, no SceneTree)
              GameConfig  Zones  Select  ShopModel  Attract  CornerHold
              │  signals and return values
              ▼
            services
              AssetLibrary (static, by slug)   ShopAudio (Node, by cue / line slug)
              ▼
            views (Node2D scripts, one per scene)
              title.gd   shop.gd   closing.gd
```

| File | Kind | Owns | Does not know |
| --- | --- | --- | --- |
| `input/input_provider.gd` | seam | the `Pointer` sample and the `start/poll/stop` contract | the game |
| `input/touch_provider.gd` | seam | finger/mouse to `Pointer`; first finger wins; every press and lift is queued (moves between two frames fold into the newest); clamps to 0..1 | the SceneTree (events are pushed in with `feed_event`) |
| `input/replay_provider.gd` | seam | JSONL playback, deterministic or clocked | — |
| `input/recorder.gd` | seam | wraps a provider, writes JSONL to `user://` | — |
| `scripts/game_config.gd` | rules | every knob, typed, clamped, defaulted; `set_overrides` for tests | the screen |
| `scripts/zones.gd` | rules | geometry in 0..1: shelf slots, hit boxes, customer strip, counter | sprites, items |
| `scripts/select.gd` | rules | gesture state machine (drag, tap-tap) over `Pointer` | which item is right |
| `scripts/shop_model.gd` | rules | shelf, order, till, rounds, hint schedule, seeded RNG | how anything looks or sounds |
| `scripts/attract.gd` | rules | idle clock and the `present=false` pause | — |
| `scripts/corner_hold.gd` | rules | the hidden grown-up hold | — |
| `scripts/assets.gd` | service | slug to file, format priority, fallbacks, cache | what a slug means |
| `scripts/audio.gd` | service | SFX cues and voice lines by slug, two buses | when to play |
| `scripts/style.gd`, `carry_pose.gd` | look (plain) | the look's numbers; a carried thing's lift, lean and shadow as maths | nodes, textures |
| `scripts/soft_blob.gd` | view helper | the shared soft shadow and glow textures, `place()` by centre, half-size, strength | rules |
| `scripts/shop.gd` | view + wiring | builds nodes in code, tweens, confetti, calls audio, pumps the provider | — |
| `scripts/title.gd`, `closing.gd` | view | start / replay target, labels | — |
| `scripts/session_state.gd` | static | `last_till` carried from shop to closing | — |

The three `.tscn` files are one root node with a script each. Every view is built in code in `_ready`, so there are no node paths to break.

### Scene flow

`boot.tscn` (the main scene; no dev flags) → `title.tscn` (any touch) → `shop.tscn` (`rounds_per_session` correct deliveries) → `closing.tscn` (any touch) → `title.tscn`. `scenes/main.tscn` is the Phase 1 seam demo and is not on the path.

### One round, end to end

1. `shop.gd._present_turn` sets the help's quiet clock back (`TurnHelp`, M2-6), asks the current activity for its prompt (the customer and the order; the theme's customers in turn since M2-2), shows that customer's sprite slug from `data/customers.json`, says the order line, and works out the help's look (`_update_hints`).
2. Each frame `_pump_provider` drains `provider.poll()`. Samples go to `Attract` and, unless the celebration is running or the game is attracting, to `Select.feed`.
3. `Select` emits `item_grabbed(slot)`, `item_moved(pos)`, `item_released(slot, delivered)`. `delivered` only means "let go over the customer strip".
4. On a delivered release `shop.gd` asks the session to place it: `"correct"` → till +1, next round, maybe a reshuffle; `"wrong"` → nothing changes except `wrong_attempts`, which raises `TurnHelp.strength` one step (soft glow, strong glow and wiggle, then the others blocked in `Select`).
5. The view plays it: cheer, thanks, confetti, coin, the customer's happy move, then M2-5's hand-over chain slides the next customer in; or giggle and the item floats home. Meanwhile `_update_help` ticks the quiet clock while she could act: the order again at `idle_repeat_seconds`, the wiggle at twice that.
6. When `ShopModel.is_closing()` the view stores `SessionState.last_till` and changes scene.

### Seams that must stay

- **Input.** Game code reads `Pointer` only. Providers are chosen by `--provider=` / `--replay=` / `--record[=]` after `--`, or the `shopkeeper/input/provider` project setting.
- **Assets.** `AssetLibrary.texture/background/voice/sfx(slug)`. A missing sprite is an empty placeholder, a missing background is a flat fill, missing audio is silence. `.ogg` beats `.wav`. The contract table is in `docs/DESIGN.md`.
- **Speech.** `ShopAudio.play_order(item_id, customer_no)` and `play_thanks(customer_no)`; a per-customer clip `<slug>_c<n>` beats the shared one. Today a line with no clip is silent.
- **Config.** `GameConfig.load_from("res://config.cfg")`; unknown or missing keys keep defaults.
- **Tests.** `game/test/run_tests.gd` is a `SceneTree` script with `_check(cond, msg)`. Scenes take `set_provider_override`, `set_config_override`, `set_model_seed` before entering the tree.

### Where today's code breaks its own rules

These are the debts the next items pay. None is visible to a child yet.

| # | What | Rule | Paid by |
| --- | --- | --- | --- |
| D1 | `title.gd` and `closing.gd` read `InputEvent` directly; `shop.gd._input` forwards raw events and parses the provider CLI args | boundary 3 | fixed 2026-12-14, M0-8 (`InputHub`) |
| D2 | The order is a text label (`"fish" please!`); customers speak since M0-3 | boundary 2 | M0-4 |
| D3 | `ITEM_POOL` is a constant in `shop_model.gd`; `CUSTOMER_COUNT` and the choice of customer live in the view | boundary 6, design §3.4 | fixed 2026-12-17, M2-2 (`Content` reads `data/items.json`, `customers.json`, `themes.json`; the model picks the customer) |
| D4 | The closing screen is three sentences of text with no spoken line or picture | boundary 2 | M2-4 / M3-10 (closing gets a spoken line and stickers) |
| D5 | `ShopAudio` applied `voice_speed` as `pitch_scale`, so slower also meant lower | — | fixed 2026-12-11 (M0-3: clips play at pitch 1.0) |
| D6 | Idle bob and pulses read the wall clock (`Time.get_ticks_msec`), so two screenshots of one state differ | run rules, visual work | fixed 2026-12-12, M0-5 (`ViewClock`) |
| D7 | Pacing lives in the view as tween lengths (the bare `0.5 s` timer went with M2-5) | boundary 7 | M4-2 (animation pass moves them to named constants in one place) |
| D8 | `export_presets.cfg` is in `game/.gitignore`, and plain data files are not exported unless a preset's include filter names them | design §3.8 | fixed: M2-7 committed the Windows and Linux presets with `include_filter="data/*.json,config.cfg"`; M5-2b (2026-12-27) added the Android preset; every preset excludes `test/*,addons/*`, and `tools/pack_check.sh` and the tests hold them to it |
| D10 | Views draw a fixed 1920x1080 stage at the top-left while touches are normalized against the whole window. On a 16:10 tablet (checked at 1280x800) the bottom tenth of the screen is an empty grey band and touch `y` drifts up to 10% from what is drawn | boundary 10, design §3.8 | fixed 2026-12-15 (M0-9) |
| D11 | `TouchProvider` kept only its newest sample between two polls, so a press and lift inside one frame reached the game as a lone lift: a quick tap did nothing | boundary 10 (a target that ignores a touch is not a big target) | fixed 2026-12-21 (queue; found while speccing M5) |
| D12 | `AssetLibrary.resolve` asked whether the source file exists. An exported build packs only the imported form, so every picture and sound was "missing" there and the game drew empty placeholders, with tests and bot green | boundary 5, design §3.8 | fixed 2026-12-21 (`is_there` also asks `ResourceLoader`; `tools/pack_check.sh` in `tools/run_tests.sh`) |
| D9 | `tools/voice_lines.csv` and `tools/assets.csv` had unquoted commas in their last column, which Python's `csv.DictReader` splits into extra fields; the Mac tools would have stopped on the first row | — | fixed 2026-12-11 (fields quoted) |

## Part 2 — what v1.0 needs

Five changes. Each lands with one backlog item so `main` stays playable between them.

### 2.1 One input hub (M0-8)

`game/input/input_hub.gd`, `class_name InputHub extends Node`. It is the only place that receives `InputEvent`, the only place that parses provider CLI args, and it outlives scene changes because it is a child of the tree root, not of the scene.

```gdscript
static func ensure(tree: SceneTree) -> InputHub          # create on first use, reuse after
static func install(tree: SceneTree, provider: InputProvider) -> InputHub   # tests and the bot
func drain() -> Array                                    # Array[InputProvider.Pointer] since last call
func last() -> InputProvider.Pointer                     # latest known sample (never null after start)
func pressed_this_frame() -> bool                        # an up→down edge arrived in the last drain
```

Scenes call `InputHub.ensure(get_tree())` in `_ready` and read it in `_process`. Title and closing start on `pressed_this_frame()` instead of `_unhandled_input`. A recording, a replay or the bot therefore covers the whole session, title to closing. An autoload was rejected: the test runner is a `--script` SceneTree and should not depend on project autoload settings.

### 2.1b One stage that fits any screen (M0-9)

`scripts/screen_fit.gd` (`ScreenFit`, pure): given the visible size it returns the 16:9 stage rectangle centered inside it. Views draw inside the stage, backgrounds scale to cover the whole screen, and the `InputHub` tells the touch provider the stage rectangle so `Pointer` 0..1 means "across the stage" on every device. Rules and tests do not change: they already think in 0..1.

### 2.2 Speech with a fallback (M0-3) and a picture for every line (M0-4)

- `game/data/lines.json` is generated from `tools/voice_lines.csv` (the source). `scripts/lines.gd` (`Lines`, static) answers `text(slug)`. A test fails when the JSON and the CSV differ.
- `ShopAudio` gains one public entry, `say(slug, customer_no)`, used by `play_order` and `play_thanks`. Order of preference: clip `<slug>_c<n>` → clip `<slug>` → device speech of `Lines.text(slug)` → silence. Every request is appended to a spoken log whichever backend answered, so tests assert on words without a voice.
- `voice_speed` is the device speech rate. Recorded clips play at their natural speed and pitch (Brian bakes speed into each clip with the CSV `speed` column), which ends debt D5. Per-customer pitch applies to device speech only.
- Every line that tells the child something has a **picture twin**: a `Prompt` (below) that the view draws. Nothing is ever said that is not also shown.

### 2.3 Content as data (M2-2)

Plain JSON under `game/data/`, read once by `scripts/content.gd` (`Content`, RefCounted, no nodes). JSON rather than `.tres` because Brian's Python tools and a text editor must read it too.

```
data/items.json      [{ "id": "apple", "name": "apple", "plural": "apples", "article": "an",
                        "color": "red", "shape": "", "subject": "a single shiny red apple" }]
data/customers.json  [{ "id": 1, "slug": "customer_1", "name": "child", "tts_pitch": 1.25, "subject": "..." }]
data/themes.json     [{ "id": "corner_shop", "name": "corner shop", "listed": false, "color": "#C98B4A",
                        "background": "shop", "closing_background": "shop_sunset",
                        "items": ["apple", "bread", "teddy", "balloon", "flower", "fish", "cake", "hat"],
                        "customers": [1, 2, 3, 4, 5] }]
data/lines.json      { "order_apple": "Can I have an apple, please?", ... }   (generated)
```

- Ids are the slugs: item `apple` is sprite `item_apple` and line `order_apple`. The contract in `docs/DESIGN.md` does not change; it gets more rows.
- `color` and `shape` are filled only where they are unambiguous in the picture (see `docs/LEARNING.md`); an item without them is never used in an attribute order. Size is not an item field: a size order shows one thing at two scales.
- Which shop an item belongs to is written once, in the theme's `items` list (its order feeds the seeded shuffle). `subject` is the ComfyUI subject; `tools/sync_manifests.sh` writes the manifest rows from it.
- The exact fields, validation and fallback are in `docs/specs/M2-2.md`; the full item, theme and customer tables are in `docs/specs/M2-4a.md`, `M2-4b.md` and `M2-5.md`.
- The theme `corner_shop` holds exactly today's eight items, so M2-2 changes no behavior and the existing seeded tests still pass.
- `ShopModel.new(config, seed, content, theme_id)`; `content == null` falls back to the built-in eight so old tests keep running.
- Which customer comes next moves from the view into the model (`ShopModel.customer_id()`).
- A test walks every data file: every item has a sprite row in `tools/assets.csv` and an order line in `tools/voice_lines.csv`; every theme item exists; no duplicate ids.
- Export: data files must be named in each preset's `include_filter` (`data/*.json`). The checkpoint build smoke test loads `Content` from the exported build to catch a missing filter.

### 2.4 Activities: everything is "carry this to there" (M2-3)

Built in M2-3 (2026-12-18); `docs/specs/M2-3.md` has every signature. The 2026-12-11 sketch differed in three ways, now settled as built: sources and destinations are int slots (`Select` and `Zones` already speak slots), `place` answers `"correct"` or `"again"` with the kind words coming from `again_lines` and the thank-you from `thanks_line` (the controller never builds a line slug), and `ShopModel` is wrapped by `ServeActivity`, not renamed.

Serving, restocking by sorting, coins in the till and bagging are the same physical act: pick one thing up and put it somewhere. v1.0 keeps that single verb. One gesture machine, one tap-tap mode, one bot strategy, and later one pose-provider mapping cover every activity; the child never has to learn a second way to play.

Rules side (all plain RefCounted):

```gdscript
class_name Prompt            # what is being asked, as data. The view draws it, audio speaks it.
var line_slug: String        # "order_apple"; "" when nothing is spoken
var pictures: Array          # [{ "sprite": "item_apple", "count": 1 }]
var speaker: int             # customer id, or 0 for nobody

class_name Activity          # game/scripts/activity.gd; the base answers harmlessly
func id() -> String                                  # "serve", later "restock", "coins", "bagging", "shapes"
func start(ctx: Dictionary) -> void                  # { content, config, seed, theme_id, turns, level }
func sources() -> Array                              # [{ "slot": int, "sprite": String, "item": String }]
func dests() -> Array                                # [{ "slot": int, "sprite": String }] (+ "rect": Rect2 for its own places)
func prompt() -> Prompt
func place(source: int, dest: int) -> String         # "correct" | "more" (taken, keep going; M3-2) | "again"  (never "wrong", never a penalty)
func step_line() -> String                           # the line for the latest "more"/"correct" ("count_2"); M3-2
func slot_count() -> int                             # shelf places this turn uses; 0 = the layout's own; M3-2
func again_lines(source: int) -> PackedStringArray   # said after an "again", before the prompt again
func thanks_line() -> String                         # said after a "correct"
func hint() -> Dictionary                            # { "source": int, "dest": int, "strength": 0..3 }
func turn() -> int                                   # turns finished
func is_done() -> bool
func progress() -> Vector2i                          # (done, total), never shown as a score

class_name Session           # game/scripts/session.gd
static func default_plan(config) -> Array            # [{ "activity": "serve", "turns": rounds_per_session }]
func _init(plan: Array, content, config, seed, theme_id)   # activity i gets seed + i * 7919
func start() / current() / activity_index() / place(source, dest) / is_closing() / till() / turns_total() / theme_id()
var wrong_total: int                                 # every "again"; nothing in play reads it
```

- `ServeActivity` (`game/scripts/activities/serve_activity.gd`) wraps `ShopModel`, whose tests stay where they are and keep proving the serving rules.
- Since M3-2 (`docs/specs/M3-2.md`) a serving turn may be more than one named thing. The plan entry carries `"skills"` (one per turn, from `SkillMix` and `[learning] order_skills`); a `"find"` turn is `ShopModel` as before, any other is a `Turn` (`game/scripts/turn.gd`: shelf, wants, pictures, `place()` → `"more"` / `"correct"` / `"again"`, `step_line()`), built by `TurnMaker` from the level recipes in `game/data/skills.json`. The customer is always the model's queue. `Session.steps()` counts every `"more"` and `"correct"`; a `"more"` changes neither the till nor `wrong_total`.
- `Zones` has destinations by index: `set_dests(rects)`, `dest_count()`, `dest_rect(i)`, `dest_at(pos)`, `dests_big_enough()`; the default is the customer strip alone. `Select` emits `item_released(source: int, dest: int)` with `dest == -1` for "nowhere". `shop.gd` drives the `Session` and reads only the current activity; when the session moves to another plan entry it re-lays sources and destinations the way `_ready` does.
- Destinations obey `hit_box_size` and edge margins exactly like sources.
- The session plan is a list of entries (a constant list in M2-3). M3-9 computes it from the minutes setting and her measured pace (`SessionPlanner`, `docs/specs/M3-9.md`); there is no `data/sessions.json`.
- **Built in M3-4 (2026-12-29): the restock and the frame the other activities share.** `Activity` gained `host()` (who stands by the counter: the shopkeeper for a restock), `slot_centers()` (an activity's own places for its things; `Zones.set_slot_centers`, and `row_ys()` is empty while they are set, so no shelf board is drawn under the crate), `manners()` (a thing put away with more to come gets no cheer and no host move: `shop.gd`'s `_on_put_away`), `coins()` (0 for a restock; `Session.till()` adds them up) and `playable(config)` (an activity that cannot be laid out at the current `hit_box_size` is dropped from the plan). `BinsActivity` holds the rules for "one thing at a time into the right place"; `RestockActivity` extends it; `BinsMaker` (static) builds the job from the `sort` level in `skills.json`, the theme's `sort_kinds` and each item's `kind`; `ActivityLayout` is the pure geometry; `BinView` draws one place, its picture tag and what it holds. `Session.default_plan` takes one visit from `[session] activities` half way through the day; `Session.turns_done()` / `turns_for()` count what the bot reports as rounds; `shop.gd`'s `set_plan_override` lets a test, a fixture or `--plan=` give the plan. The hint can sit on a place (`_look_dest`): the right place gets M3-2's yellow frame and the others turn paler; the thing itself keeps its plain look and can always be picked up.
- The other activities (specs of 2026-12-15): `docs/specs/M3-4.md` lays their frame on this interface: `ActivityLayout` (where an activity's things and places are), `slot_centers()`, `host()`, `manners()` (quieter turns), `coins()`, a hint that can sit on a place (`"on": "dest"`), and `BinsActivity`, one set of rules for "one thing at a time into the right place" that restock (M3-4), bagging (M3-6) and the shape box (M3-12) share. Coins in the till (M3-5) is a counting `Turn` with the till as its one place.
- A turn never ends on a timer. Idle help (M2-6, built) is a rule object like `Attract`, `TurnHelp` (`game/scripts/turn_help.gd`): quiet → repeat the prompt → wiggle the hint, and wrong tries → strength → `TurnHelp.shown()`, the look. Every activity's `hint()` feeds the same `shown()`.

### 2.5 A view that can be swapped (M1-1 proves it, M1-4 applies it)

Brian chose style B (layered 2D) on 2026-12-16. The look's numbers are in `scripts/style.gd` (`Style`) and the carry motion in `scripts/carry_pose.gd` (`CarryPose`); both are plain scripts with no nodes, read by the views and by the sprite tool. `docs/STYLE_GUIDE.md` explains them; `docs/specs/M1-4a.md` and `M1-4b.md` apply them. Since M1-4a (2026-12-19) `shop.gd` steps one `CarryPose` per frame for the carried thing and copies it onto the sprite and its shadow; shadows and the pool of light are `SoftBlob` sprites on two shared textures, laid out in the order of `docs/STYLE_GUIDE.md` §7 (backdrop, glow, shelf shadows, shelf things, customer shadow, customer, coins, bubble).

The controller must not care whether the shop is flat vector, layered 2D or cel-shaded 3D. The split:

```
scripts/shop.gd            controller: owns hub, session, select, attract, audio; no drawing
scripts/views/shop_view.gd interface (Node):
    func build(layout: Zones, theme: Dictionary) -> void
    func show_sources(sources: Array) -> void
    func show_customer(customer: Dictionary) -> void
    func show_prompt(prompt: Prompt) -> void
    func pulse_prompt() -> void
    func set_hint(hint: Dictionary) -> void
    func hold(source: int, at: Vector2) -> void          # 0..1 screen space
    func play(event: String, args: Dictionary) -> Signal # "grab", "return", "deliver", "giggle", "coin", "close"; emits when finished
    func set_attract(on: bool) -> void
    func set_time(seconds: float) -> void                # view clock; fixtures freeze it
scripts/views/flat/...     today's look, extracted
scripts/views/<style>/...  whatever Brian picks
```

- Rules, the bot and the tests keep speaking normalized screen coordinates. A 3D view places its fixed camera so shelf slots project onto the `Zones` rects, and a test checks that projection against `Zones` within a tolerance. The hit boxes stay in screen space, so target-size guarantees do not depend on the style.
- Styles B and C keep the PNG slug contract as is. Style A needs a parallel contract (`models/item_<id>.glb`, with the PNG as the bubble icon and the fallback); `docs/ART_STYLE.md` will spell it out so Brian sees the cost before he chooses.
- Until M1-4 the bake-off fixtures are separate scenes that take the same data. Nothing in the playable game moves before Brian decides.

### 2.6 Save data and settings (M3-10, M4-4)

`scripts/save_data.gd` (`SaveData`, RefCounted): one JSON file `user://save.json` with a `version`, written to a temp name and renamed. A missing, unreadable or newer-version file yields defaults and is never an error a child sees. It holds stickers earned, the difficulty level per skill, and the grown-up settings.

Specced on 2026-12-20: stickers in `docs/specs/M3-10.md` (from then on the save file is used whatever `adaptive` says), the panel and `Settings.effective` in `docs/specs/M4-4.md`.

Knob layering, lowest to highest: defaults in `GameConfig` → `res://config.cfg` (shipped) → grown-up settings in the save file (session length, sound, speech rate, difficulty ceiling). On Android nobody can edit `config.cfg`, so anything a parent should change must be in that third layer. Nothing is ever taken away by a save: stickers only accumulate, and "reset stickers" exists only in the grown-up corner.

### 2.7 Test tooling (M0-5, M0-6)

- **Screenshots.** `xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT_BIN" --path game --rendering-driver opengl3 --resolution 1920x1080 -- --screenshot=PATH --fixture=NAME`. Checked on 2026-12-11: the cloud renders through llvmpipe and saves a correct 1920x1080 PNG. Fixtures are named states built from seeds, with the view clock frozen.
- **Bot.** `--bot` installs a `BotProvider` in the `InputHub` and plays title → session → closing by reading what a child would have to perceive (the prompt and the layout), with `Engine.time_scale` raised. It prints one line. Checked: a root-level node survives `change_scene_to_file`, and timers honor `time_scale` headless.
- **Speech.** The cloud has no voices: headless reports no TTS feature; under xvfb the voice list is empty. `ShopAudio` must check for voices once and never call the device when there are none.

### 2.9 Android tablet (M5; specced 2026-12-21)

Four specs: `docs/specs/M5-2a.md` (how the game behaves as a tablet app), `M5-2b.md` (the APK and its workflow), `M5-3.md` (touch), `M5-4.md` (performance). What they add to the picture above:

- **One renderer everywhere:** `gl_compatibility`, the one the cloud screenshots have always used. Sensor landscape. Back does nothing; `quit_on_go_back` is off.
- **`InputHub` also hears the window.** It turns Android's pause, focus and Back notifications into three signals (`went_away`, `came_back`, `back_pressed`); scenes hear them from the hub only. On `went_away` speech stops (the device voice is a separate Android service and would talk on over the home screen) and a carried thing goes home. The hub also lets the screen sleep after three quiet minutes (`AwakeClock`).
- **`DeviceSpeech` looks for a voice again** if the engine was not ready (Android starts it in the background), never in the process's first four seconds on a tablet, and picks an offline English voice, the same one every launch. The title holds its first invitation until the voice may be asked for (`ShopAudio.speech_warming()`).
- **Built (M5-2a, 2026-12-26):** the three hub signals, `AwakeClock` (`game/input/awake_clock.gd`, knob `screen_awake_seconds`), `TouchProvider.release_all()`, `Select.cancel()` (silent, returns the slot), the shop standing still while away (`PROCESS_MODE_DISABLED`) and a zero-length first frame back, `_welcome_back()`, `ShopAudio.cue_log()`. The panel branches wait for M4-4 (backlog M5-2c).
- **The APK is a Gradle build** so that a small export plugin (`game/addons/shopkeeper_android/`) can add the one manifest line Android 11+ needs before an app may see the speech engine. It asks for no permission; the workflow fails the build if the APK declares any. The app's private signing key, made once by the workflow and kept on `playtest-builds` only encrypted with Brian's secret `ANDROID_KEY_PASSWORD`, signs every build, so each build updates the last and her stickers survive an update. The package name `io.github.bjharbison.shopkeeper` never changes.
- **Touch rules live under the seam** (`TouchProvider`): a resting finger gives way to a new one, a travelling finger does not; a lift waits 0.09 s so a blip in contact does not drop what she carries; a hold zone keeps the grown-up corner a grown-up's. `Pointer` does not change. `TouchAudit` holds every target to 15 mm on an 8-inch tablet and clear of the edges, over every fixture. `ScreenFit.stage_in_safe` shrinks the stage only when a camera hole or rounded corner would cover it.
- **Performance is held by counting,** because the cloud cannot time a tablet: budgets on nodes, canvas items, tweens and texture memory over every fixture and a bot session (`tools/perf.sh`), everything loaded before the shop opens (`Warmup`), ten sessions leaving nothing behind, and one line on the grown-up panel (`PerfMeter`) that tells Brian the real frame rate.
- **Exported builds are checked without export templates** by `tools/pack_check.sh` (since 2026-12-21, debt D12).

### 2.8 Order of work

| Step | Item | Touches |
| --- | --- | --- |
| 1 | M0-3 speech fallback | `audio.gd`, `lines.gd`, `data/lines.json`, `project.godot` |
| 2 | M0-5 screenshots and fixtures | `scripts/dev/`, `boot.gd`, view clock |
| 3 | M0-4 picture bubble, tap to repeat | `prompt.gd`, `order_bubble.gd`, `select.gd`, `shop.gd` |
| 4 | M0-8 input hub | `input/input_hub.gd`, the three scene scripts |
| 4b | M0-9 screen fit | `screen_fit.gd`, `touch_provider.gd`, the three scene scripts |
| 5 | M0-6 bot | `input/bot_provider.gd`, `scripts/dev/` |
| 6 | M1-1 bake-off | separate fixture scenes only |
| 7 | M2-2 content data, M2-3 activities | `content.gd`, `ShopModel` → `ServeActivity`, `Select`, `Zones` |
| 8 | M1-4 view split in the chosen style | `scripts/views/` |
| 9 | M3-10 / M4-4 save data and settings | `save_data.gd`, `GameConfig` layering |

### Things that must not change

- `Pointer` stays `{t, x, y, down, present}` and normalized; `present=false` still pauses. That is the door for the camera provider after v1.0.
- Slugs in `docs/DESIGN.md` stay valid forever. New content adds rows; it never renames.
- No class under "rules" may extend `Node` or touch a texture.
- The game requests no Android permission. Device speech and local saves need none. (The `<queries>` line of M5-2b is a visibility declaration, not a permission.)
