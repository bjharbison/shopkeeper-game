# Shopkeeper

A touch-based kids' game (built for a 4-year-old), made in **Godot 4 / GDScript**.
A customer walks up, asks for an item; she drags it off the shelf onto the
customer. Correct delivery → cheer, confetti, a coin on the counter, the till
ticks up. Wrong item → the customer giggles and asks again. **No timer, no
penalty, no fail state.** After a fixed number of rounds the shop reaches a warm
"closing time" screen. It ships on an HP Spectre touchscreen laptop first and an
Android app later.

**Status: v1 is code-complete with placeholder art.** Phase 3 (this) added the
packaging and polish around the Phase 2 loop: a title screen with a big start
target, a closing screen with a replay target, a 20-second attract/"come and
play" pause, a hidden parent-exit gesture, landscape (either way up), the full Mac
asset-generation tooling, and an asset-swap seam so real art/voice drop in with
**zero code change**. Item pictures, the shop backgrounds, the ten customers, the coin
and the shopkeeper are drawn in the chosen style; sound is still placeholder; the remaining v1 work — generating the real art and voice on the
Mac, and a play-test on the Spectre — is on Brian's own hardware. See
[`docs/DESIGN.md`](docs/DESIGN.md) for the full v1 design and the asset naming
contract.

## Layout

```
game/                 # the Godot 4 project (open THIS folder in Godot)
  project.godot       # main scene = scenes/boot.tscn; landscape either way up; gl_compatibility renderer; Back never quits; SFX/Voice buses
  config.cfg          # ALL difficulty / layout knobs, no code (see below)
  export_presets.cfg  # Windows Desktop, Linux and Android exports (checkpoint builds; docs/INSTALL.md)
  addons/shopkeeper_android/  # editor-only export plugin: the speech-engine query in the APK manifest (docs/specs/M5-2b.md)
  audio_bus_layout.tres
  input/              # the portable input seam (Phase 1)
    input_provider.gd # InputProvider + Pointer data class
    touch_provider.gd # finger / mouse -> normalized Pointer (first finger wins)
    replay_provider.gd# deterministic playback of a recorded JSONL file
    recorder.gd       # wraps any provider, writes Pointers to user:// as JSONL
    input_hub.gd      # InputHub: the only InputEvent reader; owns the provider for the whole session
  scripts/            # the game
    game_config.gd    # typed reader for config.cfg (one place, no magic numbers)
    zones.gd          # shelf slots / counter / customer zone as 0..1 rects
    select.gd         # drag + tap-tap gesture state machine over Pointer; a tap on the customer = "say it again"
    shop_model.gd     # pure rules: shelf, order, till, rounds (tested headless)
    activity.gd       # Activity: one "carry this to there" activity (sources, places, prompt, place → correct/again)
    activities/       # serve_activity.gd: serving customers, an adapter over ShopModel;
                      # bins_activity.gd: "one thing at a time into the right place"; restock_activity.gd: sorting onto shelves
    activity_layout.gd # ActivityLayout: where an activity's places, crate and thing sit (pure geometry)
    bins_maker.gd     # BinsMaker: builds a restock job (which places, which things) from a level (rules, static)
    bin_view.gd       # BinView: one place on screen, its picture tag and the things put away on it (view)
    session.gd        # Session: a plan of activities; shop.gd drives it (default: serving, one restock visit in the middle, serving)
    prompt.gd         # Prompt: what is asked, as data (the line to speak + its pictures)
    bubble_layout.gd  # BubbleLayout: where 1 to 5 pictures sit in the order bubble (pure)
    order_bubble.gd   # OrderBubble: the speech bubble over the customer that shows the order as a picture
    shop.gd           # the playable shop: view + tweens + confetti + audio + attract + exit
    assets.gd         # AssetLibrary — loads every sprite/voice/SFX BY SLUG (the swap seam)
    attract.gd        # the idle "come and play" pause (pure, tested)
    corner_hold.gd    # the hidden parent-exit gesture (pure, tested)
    audio.gd          # SFX by cue; speech by line slug: clip, else device speech, queued
    lines.gd          # Lines: the words of every spoken line (reads data/lines.json)
    palette.gd        # Palette: the ten learning colours, by the names the game says
    theme_pick.gd     # ThemePick: which shop opens; where the start screen's buttons go (pure)
    shelf_boards.gd   # ShelfBoards: each shop's boards and counter, drawn where the rows are (view)
    content.gd        # Content: items, customers and themes from data/*.json (falls back to built-in tables)
    boot.gd           # the main scene: opens the title, or a dev mode when a dev flag is given
    view_clock.gd     # ViewClock: the one clock looks animate from (frozen for screenshots)
    dev/gen_lines.gd  # dev tool behind tools/gen_lines.sh
    dev/sync_manifests.gd # dev tool behind tools/sync_manifests.sh
    dev/sprite_art.gd # SpriteArt: every item picture as a list of drawn parts
    dev/gen_sprites.gd # dev tool behind tools/gen_sprites.sh
    dev/asset_check.gd # AssetCheck: what the game can find, as one ASSETS line (-- --asset-check)
    dev/dev_args.gd   # DevArgs: the only parser of dev flags (--screenshot, --fixture, --bot ...)
    dev/fixtures.gd   # Fixtures: named game states (title, shop_order, shop_drag, closing ...)
    dev/screenshot.gd # ScreenshotRun: renders one fixture to a PNG and quits
    dev/bot_brain.gd  # BotBrain: picks the bot's next tap or drag from what is on screen (pure)
    dev/bot_run.gd    # BotRun: plays one whole session headless and prints one result line
    dev/bakeoff/      # dev-only: the art-style comparison (three looks of one scene)
    title.gd / closing.gd / session_state.gd
  scenes/
    boot.tscn         # main scene; draws nothing, routes to the title (or a dev mode)
    title.tscn        # start screen: a picture button per shop
    shop.tscn         # the game loop
    closing.tscn      # "closing time" wrap-up + replay target
    main.tscn/.gd     # Phase 1 input-seam demo (kept; no longer the entry point)
    bakeoff.tscn      # dev-only: art-style comparison, not on the game path
  data/
    items.json        # what the shops sell: id, name, plural, article, color, shape, art subject
    customers.json    # who comes in: id, sprite slug, name, device-speech pitch, art subject
    themes.json       # which shop: its items, its customers, its backgrounds
    lines.json        # GENERATED from tools/voice_lines.csv by tools/gen_lines.sh
  assets/
    sprites/ backgrounds/ sfx/ voice/   # PLACEHOLDER art + beeps (see tools/)
  test/               # headless test runner + fixtures
tools/                # Mac-side asset pipeline (NOT run on the console)
  assets.csv          # item/character manifest -> comfy_batch.py
  voice_lines.csv     # voice-line manifest    -> make_voice.py, and -> game/data/lines.json
  gen_lines.sh        # regenerate game/data/lines.json (needs Godot; runs anywhere)
  sync_manifests.sh   # append the rows game/data/*.json needs to assets.csv and voice_lines.csv, then gen_lines
  gen_sprites.sh      # paint the item pictures (--customers: the customers; --backgrounds: the walls; --extras: the coin and the shopkeeper) (needs Godot + xvfb-run)
  bakeoff.sh          # render the three art-style pictures (needs Godot + xvfb-run)
  screenshot.sh       # render a named game state to a PNG (needs Godot + xvfb-run)
  bot.sh              # the bot plays one whole session headless; prints "BOT ok ..." or "BOT fail ..."
  pack_check.sh       # pack the game as an export does and check the pack finds every picture, sound and data file
  run_tests.sh        # the whole suite: unit tests, a bot session in every shop, then the pack check
  comfy_batch.py      # drive local ComfyUI to render sprites/backgrounds
  make_voice.py       # render Kokoro voice lines to OGG
  rembg_all.py        # strip backgrounds + trim the rendered sprites
  make_placeholders.py# regenerate the placeholder art + beeps (Phase 2 stand-in)
  pyproject.toml      # uv; dependencies for tools/ ONLY
CLAUDE.md             # hard boundaries for anyone (or any run) working in this repo
.github/workflows/
  tests.yml           # CI: tools/run_tests.sh on every push to main and every PR
  android.yml         # builds and checks the tablet APK; publishes it to playtest-builds on "[apk]" (docs/specs/M5-2b.md)
docs/
  ARCHITECTURE.md     # how the code fits together today, and the changes v1.0 needs
  LEARNING.md         # what a 4-5 year old can do, the skills ladder, wording rules for spoken lines
  ART_STYLE.md        # the three art styles compared; Brian picked B with A's motion (pictures in screenshots/art-bakeoff/)
  STYLE_GUIDE.md      # the chosen style in numbers: colour, line, light, shadows, motion, asset sizes, ComfyUI words
  DESIGN.md           # what is built today + asset naming contract
  INSTALL.md          # how to run a checkpoint build from the playtest-builds branch, and the tablet APK ("Android tablet")
  PLAYTEST.md         # knob-by-knob tuning guide for the Spectre play-test
  PLAYTEST_NOTES.md   # what happened when a child played; Brian's decisions
  BACKLOG.md          # the work queue to v1.0
  RUN_RULES.md        # how the scheduled Design and Build runs work
  RUNLOG.md           # one entry per scheduled run
  specs/              # one spec per backlog item (<item-id>.md)
  superpowers/specs/  # the approved v1 plan (2026-12-10-v1-design.md)
  screenshots/        # baseline pictures and the art bake-off
```

## Run on the Spectre (quickstart)

1. **Install Godot 4.4** — download the standard editor build (it includes the
   headless mode CI uses) from <https://godotengine.org/download>. No other
   dependencies: the game is pure Godot, nothing to `pip install`.
2. **Open the project.** Launch Godot, in the Project Manager click **Import**,
   pick this repo's **`game/`** folder (the one with `project.godot`), and open
   it. Let it finish importing assets the first time.
3. **Press Play (F5).** The start screen appears with a picture button per
   shop; tap one to open that shop. Drag an item off the shelf onto the customer on the left
   to serve them. Mouse input is emulated as touch, so the exact code path runs
   on the desktop and on the Spectre's touchscreen.
4. **Full-screen for the real thing.** For a play session, run full-screen
   (Project → Project Settings → Display, or press the OS full-screen key). The
   layout is authored 16:9 and always landscape (on a tablet, either way up); on any other shape (4:3 to
   21:9) the 16:9 stage is centered and the background runs to every edge.

**Parent exit:** to quit during play, **press and hold the extreme top-right
corner for about 3 seconds**. It is deliberately invisible (no on-screen
button) so a 4-year-old can't trigger or discover it. Tune the hold time with
`parent_exit_hold_seconds` in `config.cfg`.

**Attract pause:** after ~20 seconds with no touch the game dims and the
shopkeeper waves ("come and play"); the next touch resumes instantly. Tune with
`attract_idle_seconds`.

**On a tablet:** Back does nothing; Home stops the voice and sends a carried thing
home, and coming back the customer asks once more; the screen may sleep after
`screen_awake_seconds` without a touch (see `docs/PLAYTEST.md`, "On a tablet").

> **Play-test note:** the whole build is validated headless (see "Run the tests
> headless"), but the *feel* — drag thresholds, hit-box size, pacing for a
> 4-year-old — can only be judged by pressing Play on the touchscreen. That is
> what `config.cfg` is for; [`docs/PLAYTEST.md`](docs/PLAYTEST.md) is a
> knob-by-knob guide (what you see her do → which value to change).

## Change difficulty (`game/config.cfg`)

Everything the game varies lives in `config.cfg`; **nothing is hard-coded**.
Edit a value, restart the game, done. The knobs:

| Section | Key | Default | What it does |
| --- | --- | --- | --- |
| `[interaction]` | `interaction_mode` | `drag` | `drag` (touch & drag onto the customer) or `tap_tap` (tap item, tap customer) |
| `[interaction]` | `hit_box_size` | `0.22` | item pick target, fraction of screen width — **bigger = easier to grab** |
| `[interaction]` | `drop_zone_size` | `0.33` | customer drop-zone width (left strip), fraction of width |
| `[session]` | `rounds_per_session` | `10` | successful deliveries before closing time |
| `[session]` | `items_on_shelf` | `6` | items on the shelf at once (2..8) — more = harder to find |
| `[session]` | `hint_glow` | `on` | glow the correct item softly from the start of a turn… |
| `[session]` | `hint_rounds` | `3` | …but only for this many opening rounds (help inside a turn grows anyway: soft glow, strong glow and wiggle, then only the right one left) |
| `[session]` | `shuffle_every` | `3` | reshuffle shelf positions every N rounds |
| `[session]` | `theme` | `choose` | which shop opens: `choose` = she picks from a picture button per shop; a shop's id (`fruit_stand`, `bakery`, `toy_shop`, `pet_shop`, `corner_shop`) = only that button; `any` = one start button, a different shop each session |
| `[session]` | `idle_repeat_seconds` | `8` | quiet seconds before the start screen says "Let's open a shop!" again, and before the customer asks again; twice this and the right thing wiggles (3..60) |
| `[session]` | `help_clear_after` | `3` | wrong tries in one turn before the other things step back (2..5) |
| `[session]` | `attract_idle_seconds` | `20` | quiet seconds before the attract pause; never less than 2.5 × `idle_repeat_seconds` |
| `[session]` | `screen_awake_seconds` | `180` | quiet seconds before a tablet may dim and sleep; a touch brings the game back (30..3600; 0 = never) |
| `[session]` | `activities` | `restock` | which activities besides serving may be played, in the order first met. `restock` = half way through the day a delivery crate arrives and she puts each thing on the shelf whose picture tag matches. One visit a session. Empty = customers only |
| `[session]` | `parent_exit_hold_seconds` | `3` | corner-hold seconds to quit (hidden) |
| `[learning]` | `order_skills` | `find,count,color,size,shape` | which kinds of order customers make: `find` (one named thing) is always on; `count` = "Can I have three apples, please?", `color` = "the red balloon", `size` = "the big teddy", `shape` = "a star" (every other customer, never the last, in that order round and round). Missing key = `find` alone |
| `[learning]` | `fixed_level` | `0` | 0 = the game picks the level (level 1 until M3-8); 1..4 = every kind of order at that level, for a grown-up trying things out |
| `[voice]` | `voice_speed` | `0.9` | speaking rate of the device speech (0.5..2.0); recorded clips play at their own speed |
| `[voice]` | `tts` | `on` | device speech says a line when it has no recorded clip |
| `[voice]` | `tts_voice` | `""` | part of a voice name to prefer; empty = first English voice |
| `[voice]` | `tts_volume` | `80` | device speech volume, 0..100 |

**Customers talk without clips.** Each line is spoken by a recorded clip when
`game/assets/voice/<slug>.ogg` exists, and otherwise by the device's built-in
speech, saying the same words. The words live in `tools/voice_lines.csv`; after
editing it run `bash tools/gen_lines.sh` to refresh `game/data/lines.json` (a test
fails if the two differ). On a device with no voice the game is simply silent.

**Add an item.** Add a row to `game/data/items.json` (every key, `""` for an
empty one) and its id to a theme's `items` in `game/data/themes.json`, then run
`bash tools/sync_manifests.sh`. It appends the item's art row to
`tools/assets.csv` and its `order_`/`oops_` lines to `tools/voice_lines.csv`
(never editing an existing row), refreshes `game/data/lines.json`, and prints
`SYNC assets=+1 voice=+2`. A test fails if the data and the manifests disagree.
Every item also needs a picture: add its drawing to
`game/scripts/dev/sprite_art.gd` and run
`bash tools/gen_sprites.sh --only=<id>`, or drop a painted `item_<id>.png` into
`game/assets/sprites/`. The tool never overwrites a file unless told to with
`--force`. Customers are drawn the same way (`customer_parts` in the same file;
`bash tools/gen_sprites.sh --customers --only=<n>`, or drop a painted
`customer_<n>.png`). If a data file is missing or broken the game warns and uses the built-in tables
in `game/scripts/content.gd`.

A gentler first-session starting point and how to walk it back toward the
defaults is in [`docs/PLAYTEST.md`](docs/PLAYTEST.md).

## Record a tuning session and replay it

The input seam records every pointer sample to a JSONL file, so you can capture
a real session on the Spectre and replay it later (deterministically, with no
child in the loop) to tune zone sizes and dwell/drag thresholds.

```sh
# 1. Record. Play a session as normal; the file is written to Godot's user://.
godot --path game -- --record
#    or choose the path:  godot --path game -- --record=user://rose_2026-10-28.jsonl

# 2. Find the file. user:// for this project is:
#    Windows: %APPDATA%\Godot\app_userdata\Shopkeeper\
#    macOS:   ~/Library/Application Support/Godot/app_userdata/Shopkeeper/
#    Linux:   ~/.local/share/godot/app_userdata/Shopkeeper/
#    (default name: tuning_session.jsonl)

# 3. Replay it at real speed into the game (no touchscreen needed).
godot --path game -- --provider=replay --replay=user://rose_2026-10-28.jsonl
```

Recording is **off by default** and only ever writes to local `user://` storage
(a privacy rule from DESIGN) — nothing is captured unless you pass `--record`.
User args come after the `--` separator.

## Regenerate the art and voice (on the Mac)

The committed art/sound under `game/assets/` are **placeholders**. Real assets
are generated on Brian's Mac against the local ComfyUI + Kokoro stack, then
dropped into `game/assets/` under the slug names the game loads — no code
change, because the game resolves every asset by slug through
`scripts/assets.gd` (see [`docs/DESIGN.md`](docs/DESIGN.md) "Asset naming
contract"). These tools **do not run on the console** and are not run in CI.

```sh
cd tools
uv sync                                   # installs the tools' deps (uv)

# 1. Freeze the style. Run the style-anchor pass in ComfyUI first (DESIGN
#    "Asset pipeline"), pick the checkpoint + prompt stem, and paste the stem
#    into STYLE_STEM in comfy_batch.py. Export your workflow as API format to
#    tools/comfy_workflow.api.json.

# 2. Generate sprites + backgrounds from tools/assets.csv into game/assets/.
uv run comfy_batch.py --workflow comfy_workflow.api.json
#    (regenerate one:  uv run comfy_batch.py --workflow ... --only item_apple)

# 3. Cut out backgrounds and trim the sprites (NOT the backgrounds folder).
uv run rembg_all.py ../game/assets/sprites

# 4. Render the voice lines from tools/voice_lines.csv into game/assets/voice/.
uv run make_voice.py

# 5. Open the project in the Godot editor once so it (re)imports the new files,
#    then press Play. The real art/voice replace the placeholders automatically.
```

Real voice/SFX ship as **OGG**; the loader prefers `.ogg` over the placeholder
`.wav` at the same slug, so dropping a real file in simply wins. To rebuild the
placeholders themselves (e.g. after adding an item): `uv run make_placeholders.py`.

## Take a picture of a game state

One command renders a named state (a "fixture") to a PNG and quits. It is how
visual work is checked without a tablet, and it always draws the same picture
for the same name (the view clock is frozen, the shelf comes from a fixed seed).

```sh
export GODOT_BIN=/path/to/godot
bash tools/screenshot.sh --list                     # the fixture names
bash tools/screenshot.sh shop_order                 # -> docs/screenshots/shop_order_1920x1080.png
bash tools/screenshot.sh shop_drag 1280x800 /tmp/s  # a 16:10 tablet, into /tmp/s
bash tools/screenshot.sh --all /tmp/s               # every fixture at 1920x1080, 1280x800, 1024x768
```

Fixtures today: `title`, `shop_order`, `shop_hint_strong`, `shop_drag`,
`shop_mid_session`, `shop_three_items`, `shop_eight_items`, `shop_attract`,
`closing`, `shop_bubble_pulse`, `shop_bubble_narrow`, `shop_bubble_wide`,
`shop_carry_far`, `shop_fruit_stand`, `shop_bakery`, `shop_toy_shop`,
`shop_pet_shop`, `shop_fruit_stand_b`, `title_chosen`, `title_one`,
`title_any`, `customers_all` (all ten customers on one sheet), `shop_customer_6`,
`shop_customer_9`, `shop_move_stretch`, `shop_move_hop`, `shop_help_1` (one
wrong try: soft glow), `shop_help_3` (three: only the right one left),
`shop_quiet_2` (quiet: the right thing wiggles; `shop_hint_strong` is now two
wrong tries), and the counting orders (M3-2): `shop_count_3` (three apples
asked, six on the shelf, a halo behind one), `shop_count_3_got_2`,
`shop_count_5`, `shop_count_others` (four oranges among other fruit) and
`shop_count_8_got_6` (two rows in the bubble), and the colour, size and shape
orders (M3-3): `shop_color_1` (three balloons, the red one asked), `shop_color_2`,
`shop_color_mixed` (two flowers among fruit), `shop_color_all` (all 80 colour
pictures on one sheet), `shop_size_1` (a big and a small teddy), `shop_size_3`,
`shop_shape_1` (circle, square, triangle) and `shop_shape_3` (six pieces), and
the restock (M3-4): `restock_kind_start` (two shelves, fruit and toys, the
right one framed), `restock_kind_mid` (two put away), `restock_color` (by
colour, no frame), `restock_size` (big and small, no frame), `restock_three`
(three shelves), `restock_help_3` (three wrong shelves: the other one steps
back) and `restock_held` (the thing carried up). They are rows in `game/scripts/dev/fixtures.gd`. The script needs
`xvfb-run` on Linux (a real renderer; `--headless` cannot draw). The raw command
it wraps, which also works on a desktop without xvfb:

```sh
godot --path game --resolution 1920x1080 -- --screenshot=/abs/out.png --fixture=shop_order
```

It prints one line, `SCREENSHOT ok <path> <w>x<h> <fixture>` or
`SCREENSHOT fail ...`. `docs/screenshots/baseline/` holds the "before" pictures
of the placeholder look.

## Let the bot play a session

A bot plays one whole session headless, title to closing, through the same
input door a finger uses (`game/input/bot_provider.gd`), and decides only from
what is on screen: the pictures in the order bubble and on the shelf. It makes
a share of kind mistakes so the hint path gets used too.

```sh
export GODOT_BIN=/path/to/godot
bash tools/bot.sh                                    # seed 1, drag
bash tools/bot.sh --bot-seed=2 --mode=tap_tap        # another seed, tap-then-tap
bash tools/bot.sh --theme=bakery                     # that shop (else the first button: the fruit stand)
bash tools/bot.sh --bot-pace=3.5 --bot-mistakes=0.3  # roughly a child's pace
```

It prints one line and exits 0 only when the session finished:

```
BOT ok theme=fruit_stand seed=1 mode=drag rounds=14/14 wrong=3 actions=20 game_seconds=32.9 max_idle=1.7
```

`game_seconds` is game time (the bot runs the clock 8x faster); `max_idle` is
the longest wait after an action before something happened. Other flags:
`--bot-mistakes=0..0.5`, `--bot-speed=1..20`, `--bot-max-seconds=S`, and
`--activities=restock` (or nothing after the `=` for customers only), which
overrides the knob, `--plan=serve:2,restock:4,serve:1`, which plays exactly
those plan entries (activity:turns), and
`--bot-log-speech`, which adds a `SPEECH order_pear,order_pear,thanks,…` line
after the result line: every line the shop was asked to say.
A session that does not end prints `BOT fail reason=stall|timeout|hang ...`.
`tools/run_tests.sh` runs five bot sessions after the unit tests, one per shop.
With the shipped config each day has a restock in the middle, so a full day
reads `rounds=14/14` (ten customers and four things put away).

## Run the tests headless

No GUI needed. From the repo root:

```sh
GODOT_BIN=/path/to/godot bash tools/run_tests.sh
```

It imports the project, runs the headless unit suite
(`game/test/run_tests.gd`), lets the bot play a whole session in every shop
(see above), then runs the pack check (below). Exit code is `0` only when every
assertion passes, every bot line is `BOT ok` and the last line is `PACK ok`
(**1381 assertions** as of 2026-12-26, after M5-2a). Any `SCRIPT ERROR` in any step also
makes it red, as does a suite that never prints its `== N passed, 0 failed ==`
line: Godot carries on after a test section dies of a script error, so without
this a section that stopped early could still end `0 failed` (M3-14).

**The pack check** (`bash tools/pack_check.sh`) is the guard for exported
builds. It packs a copy of the game the way an export does (no export templates
needed), runs that pack with no project folder beside it, and compares the
game's own count of what it can find (`-- --asset-check`, one `ASSETS ...` line)
in the project and in the pack. An exported build holds pictures and sounds only
in their imported form and holds `data/*.json` and `config.cfg` only when the
export preset's include filter names them; either mistake once gave a build that
drew nothing but empty placeholders while every test was green. Every export
preset must carry `include_filter="data/*.json,config.cfg"` (a test checks every
preset in `game/export_presets.cfg`). The suite began with these
(later sections, one per backlog item, follow the same pattern):

- **Phase 1 seam:** deterministic 3-point replay, recorder round-trip, the
  first-finger-wins rule, coordinate clamping to 0..1.
- **Phase 2 loop (driven through `ReplayProvider`):** a full round delivers the
  correct item and ticks the till; a wrong item is not delivered and carries no
  penalty; releasing outside the drop zone returns the item; a ten-round replay
  plays to closing time; `config.cfg` knobs change behavior; the file parses; all
  three scenes build their view without script errors.
- **Phase 3 packaging:** the asset-swap seam (a present slug is used; a missing
  one falls back to a placeholder without crashing; a real `.ogg` is preferred
  over a placeholder `.wav`); the attract pause (trips after the idle timeout,
  resumes on a touch, and trips instantly when a camera reports the room empty);
  and the parent-exit gesture (fires only on a sustained top-right corner hold,
  never on normal mid-screen or shelf play, and resets if the finger leaves the
  corner or lifts).

> The suite uses the repo's own small self-contained runner rather than GUT —
> the Phase 1 choice, kept deliberately: it avoids pinning a GUT/Godot version
> pair before the engine version is fixed on the Spectre, and this cloud build
> environment can't fetch external addons. Each test still maps one-to-one onto a
> GUT test method (`_test_*` == a test, `_check` == an assert), so adopting GUT
> later is a drop-in.

## Swap input providers

One `InputHub` node (`game/input/input_hub.gd`, a child of the tree root) owns
the provider for the whole session: title, shop and closing all read it, so a
replay or a recording runs from the title to closing time. It is the only code
that receives `InputEvent`; a key press does nothing (mouse still works through
touch emulation). The hub reads its provider from the `shopkeeper/input/provider`
project setting (`touch` by default). Override on the command line (after a `--`
separator):

```sh
godot --path game                                             # touch / mouse (default)
godot --path game -- --provider=replay --replay=res://test/fixtures/replay_3pt.jsonl
godot --path game -- --record                                 # record this session
```

A future camera/pose provider plugs into the same seam without touching the game
code — the `Pointer.present` flag already drives the attract pause, so an empty
room pauses the game the same way an idle timeout does.
