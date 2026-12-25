# Run log

Newest entry last. One entry per run: date and role, item, what reached `main` (commit), calls made and why, what failed, bot result line, what is next.

## 2026-12-10 — setup (with Brian, in chat)

- On `main` (Phase 3, 99 assertions green): added `CLAUDE.md`, the v1.0 design, run rules, backlog, playtest notes and `tools/run_tests.sh`.
- Calls Brian approved: customers order by device speech with a picture bubble; iPad waits; camera play is after v1.0; three art styles to compare before choosing (M2).
- Next: Design run starts on M0-1 and M0-2 and specs M0-3 to M0-6. The art bake-off (M1-1) follows.

## 2026-12-11 — Design run

- **Items:** M0-1 (`docs/ARCHITECTURE.md`) and M0-2 (`docs/LEARNING.md`), both on `main` (60de087). Specs written for six Build items: M0-3, M0-4, M0-5, M0-6 and two new bug items, M0-8 and M0-9.
- **Start state:** `main` green (99 assertions), no `run/*` branches, no playtest notes, art style not chosen.
- **Setup note:** the `add_repo` tool was not offered in this session; the repo was already cloned in the working directory with push access, so the run used that clone.
- **Calls made and why:**
  - Did M0-2 in the same run as M0-1: the specs for speech and the bubble need the wording rules, and the Build run needs three specs today.
  - Every activity in v1.0 is the same act, "carry this to there". One gesture machine, one tap-tap mode and one bot strategy then cover serving, sorting, coins and bagging, and the child learns one way to play.
  - Content will be JSON under `game/data/`, not `.tres`, so Brian's Python tools and a text editor can read it. Line texts are generated from `tools/voice_lines.csv` and a test keeps them in step.
  - No autoload for input: an `InputHub` node under the tree root, created on first use, because the test runner is a `--script` SceneTree.
  - Recorded clips will play at natural pitch; `voice_speed` becomes the device speech rate (default 0.9). Today the knob shifts clip pitch.
  - Order lines rewritten to one frame, "Can I have …, please?"; a wrong item is answered by naming it ("Hee hee, that's a teddy!") and asking again. No "no", "wrong" or "try again" anywhere.
  - Backlog order changed: M0-5 (screenshots) now comes before M0-4 (bubble), because the bubble is visual work.
  - Did not start M1-1 (art bake-off). It is the largest design item and deserves a whole run; it is first tomorrow.
- **Found:**
  - M0-8: title and closing handle `InputEvent` themselves (hard boundary 3), so a replay or the bot cannot leave the title.
  - M0-9: at 1280x800 (16:10) the stage leaves a grey band and touch `y` drifts from the picture. Checked by rendering.
  - Fixed now: `tools/voice_lines.csv` and `tools/assets.csv` had unquoted commas in the last column; `csv.DictReader` in `make_voice.py` / `comfy_batch.py` would have failed on the first row. Fields are now quoted (parsed with Python's `csv` module to confirm; the tools themselves were not run).
  - Noted for M2-7 / M5-2: `export_presets.cfg` is git-ignored and JSON data needs an export include filter.
- **Checked in the cloud:** screenshots work with `xvfb-run … --rendering-driver opengl3` (llvmpipe); no speech voices exist (headless has no TTS feature, xvfb has an empty voice list and logs errors if spoken to); a root-level node survives scene changes; `Engine.time_scale` speeds timers headless.
- **Failed:** nothing.
- **Bot:** not built yet (M0-6).
- **Next:** Build run takes M0-3. Tomorrow's Design run takes M1-1, the art bake-off, and sends Brian the three pictures.

## 2026-12-11 — Build run

- **Item:** M0-3, customers talk. On `main` (f69a468, plus a test-only follow-up in the commit that carries this entry). Suite went from 99 to 158 assertions, green.
- **Start state:** `main` green (99), no `run/*` branches. `add_repo` was not offered again; used the clone in the working directory, which has push access.
- **What changed for the child:** every line is spoken. The order is "Can I have an apple, please?"; a wrong item gets a giggle, "Hee hee, that's a teddy!", then the same order again; a right one gets "Thank you!". A recorded clip wins when one exists, otherwise the device's built-in speech says the same words; with no voice the game is silent and safe. Lines wait their turn and are never cut off. Nothing visual changed; the text label still stands in for the picture until M0-4.
- **Calls made and why** (all recorded in `docs/specs/M0-3.md`, "Corrections"):
  - `Lines.reload()` became `Lines.load_table()`: every script resource already has a `reload()`, and the tests, which preload the script, were calling the engine's.
  - One device voice shared for the whole run (a static), so the voice lookup happens once and its callbacks stay valid across scene changes.
  - Added a 10-second safety on a spoken line: if the device never reports the end of a line, the queue moves on. Without it one lost callback would silence the customers for the session. It is not a timer the child can see or lose to.
  - Kept the spec's order of lines after a wrong item (oops, then the order) as plain queueing. With the cap of 3 waiting lines, very fast repeated wrong drops can drop an older "that's a ..." line; the order always survives.
  - Did not start M0-5. It is a large item (new boot scene, fixtures, view clock, 18 renders to look at) and would not have been finished and checked in what was left of this run.
- **Checked:** `tools/gen_lines.sh` twice leaves the tree clean; a headless 3-second run logs no speech errors; `DisplayServer.tts_` appears only in `scripts/audio.gd`. Under xvfb the one-time voice lookup logs a single `Parameter "synth" is null` (no speech service installed here) and then speech is not touched again.
- **Not checked, cannot be in the cloud:** what the device voice actually sounds like. First thing to listen for on Brian's machine: are the customers audible and is 0.9 a good speed. Knobs: `voice_speed`, `tts_voice`, `tts_volume`, `tts`.
- **Noted for M2-7 / M5-2:** `game/data/lines.json` must be in the export include filter, or exported builds will have nothing to say (same as debt D8).
- **Failed:** nothing. One slip: the merge command did not stop on the test result; the suite was re-run on `main` three times afterwards and is green.
- **Bot:** not built yet (M0-6). **Screenshot:** tool not built yet (M0-5).
- **Next:** Design run takes M1-1, the art bake-off. Next Build run takes M0-5, the screenshot harness.

## 2026-12-12 — Design run

- **Item:** M1-1, the art bake-off. On `main` (2b35187). Suite went from 158 to 190 assertions, green.
- **Start state:** `main` green (158), the one `run/*` branch already merged, no playtest notes, no decision from Brian. `add_repo` was not offered again; used the clone in the working directory, which has push access.
- **Specs:** nothing new needed. Five `[O]` items already have specs (M0-5, M0-4, M0-8, M0-9, M0-6).
- **What was made:** the same shop moment (shelf of six, counter and till, customer 1 asking for the apple with the M0-4 bubble) in three styles, each as a still, an 8-frame motion sheet and an animated GIF, in `docs/screenshots/art-bakeoff/`; `docs/ART_STYLE.md` with the trade-offs; `tools/bakeoff.sh` to re-render. The fixtures are dev-only (`game/scripts/dev/bakeoff/`, `game/scenes/bakeoff.tscn`) and nothing in the playable game changed. The pictures were sent to Brian; the choice is his (M1-2).
- **Calls made and why:**
  - One scene description and one set of 2D outlines feed all three styles, and tests check each style draws the six things on the `Zones` slot centres. Brian then compares treatment, not drawing luck.
  - Style A places everything through a small pure camera mapping (`cel_camera.gd`, stage 0..1 to room and back), so 3D keeps the 0..1 touch targets. Horizontal field of view is fixed, so a 16:10 tablet sees more room above and below and never loses the sides.
  - Dropped real cast shadows in A after looking at them: they smeared down the shelf back and onto the wall. Blob shadows instead.
  - Ink outlines in A are a second, slightly larger copy of each solid drawn inside-out. A shader that pushes outlines along normals breaks at the hard edges of boxes and cylinders.
  - Pictures are rendered at twice the size and scaled down, because the cloud renderer has no 2D anti-aliasing. Said so in `docs/ART_STYLE.md` so the smooth edges are not mistaken for a free property of live-drawn shapes.
  - The runner is its own scene started by path, not a `--fixture` of the M0-5 harness, so it does not collide with tonight's Build item. Folding it into `Fixtures` later is optional.
  - Customer drawn as a plain friendly child, the same in all three. Who the ten customers are is M2-5's question, not decided here.
  - `docs/PLAYTEST_NOTES.md` "Decisions" line said backlog M2-2; corrected to M1-2 and pointed at the pictures. No choice was written for Brian.
  - Did not start M2-1 (five specs). The Build run has five specced M0 items queued, so it is not waiting on it, and it deserves a whole run.
- **Found:** the flower drawing was 6% taller than its box; a test caught it and it was shrunk. Nothing for the backlog.
- **Checked:** all 27 frames rendered at 1920x1080 and looked at; stills at 1280x800 show no empty band in any style; two renders of the same still are byte-identical for A and C (useful for M0-5's acceptance check).
- **Not checked, cannot be in the cloud:** frame rate of any style on a tablet. A is the only one where it is a real question (about 130 meshes in this one scene).
- **Failed:** nothing.
- **Bot:** not built yet (M0-6).
- **Waiting on Brian:** M1-2, the style choice. Runs do not wait; M1-3 and M1-4 stay parked until it is written.
- **Next:** Build run takes M0-5, the screenshot harness. Tomorrow's Design run takes M2-1 (specs for content as data, activities, themes, customers, help in a turn), or M1-3 if Brian has chosen.

## 2026-12-12 — Build run

- **Items:** M0-5, the screenshot and fixture harness, on `main` (73a9f93). M0-10, a bug the first pictures showed, on `main` (2e06421). Suite went from 190 to 260 assertions, green.
- **Start state:** `main` green (190), both `run/*` branches already merged, no playtest notes, no style decision from Brian. `add_repo` was not offered again; used the clone in the working directory, which has push access.
- **What was made:** `bash tools/screenshot.sh NAME [WIDTHxHEIGHT] [OUT_DIR]` renders one of nine named states (`title`, `shop_order`, `shop_hint_strong`, `shop_drag`, `shop_mid_session`, `shop_three_items`, `shop_eight_items`, `shop_attract`, `closing`) to a PNG and quits; `--all` renders every one at 1920x1080 and 1280x800 (about 50 seconds); `--list` prints the names. The main scene is now `boot.tscn`, which opens the title unless a dev flag is given. Views animate from `ViewClock`, frozen for pictures. Two baseline pictures of the placeholder look are in `docs/screenshots/baseline/`.
- **What changed for the child:** the title now shows its big green start button and closing its orange replay button. Before, both were painted and then covered by the background, so she saw only words. Any touch still starts the game, as before.
- **Calls made and why** (the M0-5 ones are also in `docs/specs/M0-5.md`, "Corrections"):
  - Fixed the hidden targets in this run as its own item, M0-10 `[O-free]`, instead of leaving it for a spec. It is a bug, the fix is one line per screen with a test that failed first, and it breaks "every instruction is shown as a picture" on the first screen she sees. It is not a change to how the shop looks: the buttons were always meant to be there.
  - `DevArgs.parse` returns only the flags given; `fixture` and `frames` are defaulted only when `--screenshot` is present.
  - Added `--fixtures` so the shell script reads fixture names from the game instead of keeping a second list.
  - `held.slot: -1` means "the item that was asked for", because the order slot comes from the seed.
  - `shop.gd` takes the fixture state before it enters the tree (`set_fixture_state`) and applies it at the end of `_ready`; a fixture that changes the order drops the stale spoken order.
  - The `shop_drag` picture shows the drop zone lit green, because the item is held within reach of it. That is what play shows at that spot.
  - Did not start M0-4 (the bubble): it is a full item and would not have been finished and looked at in what was left.
- **Checked:** all 18 pictures looked at. At 1920x1080 nothing is clipped; six items in `shop_order`; the lifted flower in `shop_drag` is drawn above the shelf; five coins in `shop_mid_session`. At 1280x800 the only difference is the known empty band at the bottom (D10, M0-9). `shop_order` rendered twice is byte-identical. A normal launch under xvfb opens with no script errors and a test proves boot ends on the title; `--provider`, `--replay`, `--record` still run.
- **Seen in the pictures, already covered by later items:** the order text at the top overlaps the placeholder background's caption (the text goes away with M0-4 and the caption with M1-4).
- **Failed:** nothing.
- **Bot:** not built yet (M0-6).
- **Screenshot:** `title` and `shop_order` at 1920x1080, rendered fresh from `main` and sent to Brian.
- **Waiting on Brian:** M1-2, the style choice (`docs/ART_STYLE.md`). Runs do not wait.
- **Progress:** 6 of 46 backlog items done.
- **Next:** Design run takes M2-1 (specs for content as data, activities, themes, customers, help in a turn), or M1-3 if Brian has chosen a style. Next Build run takes M0-4, the order picture bubble.


## 2026-12-13 — Design run

- **Item:** M2-1, specs for content as data, activities, themes, customers and help inside a turn. On `main` (c656db2 and the commit after it). Six specs: `docs/specs/M2-2.md`, `M2-3.md`, `M2-4a.md`, `M2-4b.md`, `M2-5.md`, `M2-6.md`. No game code changed; suite still 260 assertions, green.
- **Start state:** `main` green (260), every `run/*` branch merged, no playtest notes, no style decision from Brian. `add_repo` was not offered again; used the clone in the working directory, which has push access.
- **Specs ready for the Build run:** ten (`M0-4`, `M0-8`, `M0-9`, `M0-6` and the six new ones).
- **Calls made and why:**
  - **M2-4 split in two.** As written it was data for 33 items, 33 drawings, backgrounds and a new start screen in one evening. M2-4a is the data, the items and their pictures; M2-4b is the start screen and each shop's look.
  - **Every item and customer gets a drawn picture now, not at M1-4.** Today's items are coloured boxes with the name written on them and the customers are pegs labelled "customer 1"; a child who cannot read tells them apart by colour only, and the backgrounds carry a caption. The specs have a dev tool draw simple vector pictures under the same slugs (checked today: an off-screen 512 px render saved as a transparent 256 px PNG works under xvfb). This is the "simple vector sprites until Brian picks" the backlog allows, not a style choice; M1-4 redraws them and Brian's files still replace any of them by name.
  - **The 41 items, five themes and ten customers are fixed in the specs,** with article, plural, colour and shape, so the Build run transcribes instead of inventing. Colours use one palette of the ten LEARNING names and a test checks each picture's main colour against its name. Corner shop stays in the data unlisted, as the fallback and what seeded tests use.
  - **Item-to-theme membership lives only in the theme's list,** and `size` is not an item field (a size order shows one thing at two scales). `docs/ARCHITECTURE.md` §2.3 and `docs/LEARNING.md` §2 changed to match.
  - **`ShopModel` is wrapped by `ServeActivity`, not renamed,** and sources and destinations are int slots. Its tests keep proving the serving rules where they are.
  - **The start screen is the title:** four picture buttons, one touch, the shop's name said aloud, no confirm step and no wrong choice. A second screen before play would be one more thing to get through alone.
  - **Help in a turn:** one wrong try gives the soft glow, two the strong glow with the others dimmed, three leaves only the right thing pickable. Today's code jumps to the strong glow after one; LEARNING §3 always said two. Quiet repeats the order at 8 s and wiggles the hint at 16 s; the attract clock is held while a line is spoken so the attract pause stays the last step.
  - **Marked M1-3 and M1-4 BLOCKED** (waiting on M1-2) so the Build run's "never jump to a later milestone" rule does not stall on them.
  - **Had the six specs read by a separate agent that had not seen them written.** It found 15 real defects, all fixed. The three that mattered most: at help strength 3 a blocked neighbour's overlapping hit box would have cut the right item's target to 0.15 of the width; the chooser would have silently broken earlier title tests; and the "no behavior change" test compared the new code with itself.
  - **Added `game/test/fixtures/serve_golden.json`:** shelf and order sequences from today's `main` for 60 seed and shelf-size pairs. M2-2, M2-3 and M2-5 are checked against it. It must never be regenerated.
  - Did not start M3-1 (eight specs for the learning milestone). It needs a whole run and the Build run has ten specs queued.
- **Found:** nothing new for the backlog beyond the split.
- **Failed:** nothing.
- **Bot:** not built yet (M0-6).
- **Waiting on Brian:** M1-2, the style choice (`docs/ART_STYLE.md`, pictures in `docs/screenshots/art-bakeoff/`). Runs do not wait.
- **Progress:** 7 of 47 backlog items done (M2-4 became two).
- **Next:** Build run takes M0-4, the order picture bubble. Tomorrow's Design run takes M3-1 (specs for the learning milestone), or M1-3 if Brian has chosen a style.

## 2026-12-13 — Build run

- **Item:** M0-4, the order picture bubble and tap-to-repeat. On `main` (2f8fef8). Suite went from 260 to 325 assertions, green.
- **Start state:** `main` green (260), every `run/*` branch merged, no playtest notes, no style decision from Brian. `add_repo` was not offered again; used the clone in the working directory, which has push access.
- **What changed for the child:** the written order at the top of the screen is gone. A white speech bubble over the customer shows a picture of the thing they want, so she can play with the sound off and nothing needs reading. If she forgets, she taps the customer (anywhere on the left strip, with nothing in her hand): they say it again, the bubble swells for a moment and they hop. Handing over the wrong thing gets the same kind answer as before, and the bubble swells to send her eye back to the picture.
- **How it is built:** `ShopModel.current_prompt()` returns a `Prompt` (the line slug and its pictures); `shop.gd` gives the same `Prompt` to `audio.gd` and to `OrderBubble`, so what is said and what is shown cannot drift. `BubbleLayout` already places 1 to 5 pictures in dice patterns for M3-2. `Select` has a new `customer_tapped` signal with the same rule in drag and tap-tap modes.
- **Calls made and why** (all in `docs/specs/M0-4.md`, "Corrections"):
  - The bubble does not animate while the view clock is frozen, so a screenshot never catches the pop-in half way.
  - The bubble's origin is the middle of its body, so it swells around its own center instead of sliding.
  - The test for "the next order appears" plays the real delivery and waits for it, instead of calling the landed handler by hand, which would have landed the item twice.
  - Took one item only, as the run is set up to; M0-8 (the input hub) is a refactor across three scenes and should start fresh.
- **Checked:** the four bubble fixtures plus `shop_drag` and `shop_hint_strong` rendered and looked at, 1920x1080 and 1280x800. The bubble sits over the customer with the tail toward the head, stays inside the strip at the top of its pulse, shrinks cleanly on a 0.20 strip and is centered on a 0.45 one; a dragged item is drawn above it. No order text anywhere; the till number is the only text the game itself draws in the shop. `grep _order_label game/scripts/shop.gd` finds nothing. `docs/screenshots/baseline/shop_order_1920x1080.png` refreshed, and a second render from `main` is byte-identical to it.
- **Seen in the pictures:**
  - In the first rounds the wanted item on the shelf carries the yellow hint tint, so it is not quite the same color as its picture in the bubble. Not changed; noted in the spec for M2-6, which reworks the hint.
  - The placeholder item pictures still have their names written on them and the background still carries its caption, in the bubble as on the shelf. Covered by M2-4a and M2-4b.
  - At 1280x800 the grey band at the bottom is still there (M0-9).
- **Not checked, cannot be in the cloud:** how the hop and the swell feel on a real screen, and whether she finds the tap on the customer by herself.
- **Failed:** nothing.
- **Bot:** not built yet (M0-6; it needs M0-8 first).
- **Screenshot:** `shop_order` at 1920x1080, rendered fresh from `main` and sent to Brian.
- **Waiting on Brian:** M1-2, the style choice (`docs/ART_STYLE.md`). Runs do not wait.
- **Progress:** 8 of 47 backlog items done.
- **Next:** Design run takes M3-1 (specs for the learning milestone), or M1-3 if Brian has chosen a style. Next Build run takes M0-8, the input hub.

## 2026-12-14 — Design run

- **Item:** M3-1a, specs for the learning milestone's orders and its ladder: `docs/specs/M3-2.md` (counting), `M3-3.md` (colour, size, shape), `M3-7.md` (two-part requests), `M3-8.md` (adaptive difficulty and the first save data). On `main`. No game code changed; suite still 325 assertions, green.
- **Start state:** `main` green (325), every `run/*` branch merged, no playtest notes, no style decision from Brian. `add_repo` was not offered again; used the clone in the working directory, which has push access.
- **Specs ready for the Build run:** thirteen (`M0-8`, `M0-9`, `M0-6`, `M2-2`, `M2-3`, `M2-4a`, `M2-4b`, `M2-5`, `M2-6` and the four new ones).
- **Calls made and why:**
  - **M3-1 split in two.** Eight specs in one morning would have been thin. Today: the four kinds of order and the ladder, which share one foundation. M3-1b: the three activities (restock, coins, bagging) and the session mix.
  - **One foundation for every richer order, laid by M3-2:** a `Turn` (one customer's request as plain rules: a shelf, one or two "wants", the bubble's pictures), a third answer `"more"` (accepted, keep going) beside `"correct"` and `"again"`, and level recipes as data in `game/data/skills.json`. Plain "one named thing" turns stay on `ShopModel` untouched, so the golden record still proves them.
  - **Every spoken line is a whole sentence with its own slug** ("Can I have three apples, please?" is `order_apple_x3`), not glued from pieces, so a Kokoro clip sounds natural and device speech says the same words. To keep the list sane each shop names what can be counted (4 things), what comes in colours, what is asked for big or small (4) and which pairs go together (5): 698 new rows in all, written by the manifest tool, not by hand.
  - **Colour orders recolour only things that honestly come in colours** (balloon, ball, car, flower, cupcake icing, donut icing, bowl, yarn). A fruit is never recoloured; the fruit stand sells flowers in its colour turns. Never the red and the green version of one thing on the same shelf.
  - **Shape orders use six plain wooden pieces, all one colour.** Only three items have an unarguable shape, in two shops, so "shapes on real things" (LEARNING L3) was dropped.
  - **Size:** the same thing at two or three sizes; the words stay "big" and "small" even with three; the bubble shows every size with the wanted one in full colour. The middle one is never asked for and has no name.
  - **She cannot give too many.** A counting turn ends on the last thing; a two-part turn puts exactly as many copies on the shelf as are asked for; either order is right.
  - **Ladder:** streaks are saved between sessions (a skill met once or twice a session would otherwise never move); no step is decided on the two warm-up turns; the newest skill gets every other non-`find` turn. A model of the rules (not in the repo) gives: counting unlocks after session 2, colour 5, size 8, shape 11, two-part 14 for a child who never errs; a child who always needs help stays at the first level and nothing breaks. If that is too slow in real play, `start_unlocked` and the step knobs are there; a playtest note is what should change the defaults.
  - **`find` L3 lost its "look-alike neighbors"** (it would need a hand-kept table of what looks like what). A two-part order may run to 10 words (the frame already asked for a 9-word sentence). `docs/LEARNING.md` changed to match all of this.
  - **New knobs default to the old behavior in code and to the new in `config.cfg`** (`order_skills`, `adaptive`), so a missing key is the safe, simple game.
  - **Had the four specs read by a separate agent that had not seen them written.** It found six defects that would have sent the Build run wrong, all fixed: the claim "earlier tests pass untouched" was false (the shop and the fixtures load `config.cfg`; they are now pinned to plain serving by name); the wanted thing in a colour or size order would have been drawn pale; the hint glow is a tint and would have turned a blue balloon green (richer turns now glow with a halo behind the picture); a fast child would have had a number dropped from the count by the speech queue; a streak rule left a test impossible; the 8-word test would have failed on two-part lines. Ten smaller ones fixed too.
- **Found:** nothing new for the backlog beyond the split.
- **Failed:** nothing.
- **Bot:** not built yet (M0-6).
- **Waiting on Brian:** M1-2, the style choice (`docs/ART_STYLE.md`, pictures in `docs/screenshots/art-bakeoff/`). Runs do not wait.
- **Progress:** 9 of 48 backlog items done (M3-1 became two).
- **Next:** Build run takes M0-8, the input hub. Tomorrow's Design run takes M3-1b (specs for the activities and the session mix), or M1-3 if Brian has chosen a style.

## 2026-12-14 — Build run

- **Item:** M0-8, one input hub. On `main` (c290d69). Suite went from 325 to 356 assertions, green.
- **Start state:** `main` green (325), every `run/*` branch merged, no playtest notes, no style decision from Brian. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **What changed for the child:** nothing she can see. One thing she can feel: the finger that taps start on the title no longer counts as a grab in the shop until it lifts (before, each screen had its own touch reader, so it was invisible; with one shared reader it would have picked up whatever was under it). A key press no longer starts the game; a tap or a click still does.
- **How it is built:** `game/input/input_hub.gd` (`InputHub`) is now the only code that receives `InputEvent`. It owns the provider and the `--provider` / `--replay` / `--record` flags, sits under the tree root and outlives scene changes. Title, shop and closing call `drain()` once a frame; title and closing start on `pressed_this_frame()`, a fresh up-to-down edge. A recording now runs from the title to closing time (checked live: a replay through `--record` was written in full and flushed on quit). A source test fails if any script outside `game/input/` (except the Phase 1 demo `scenes/main.gd`) mentions `InputEvent`.
- **Calls made and why** (all in `docs/specs/M0-8.md`, "Corrections"):
  - The "drain once on `_ready`" rule applies only on the live path. With a test override the provider is fresh, and draining a whole replay before the first frame would have made the spec's own tests 4 and 6 impossible.
  - The shop ignores a finger carried over from the title until it lifts (see above). Tested.
  - The hub joins the root at the end of the frame: `ensure` is called from a scene's `_ready`, when the root can still be busy adding children and a direct `add_child` fails.
  - Debt D1 in `docs/ARCHITECTURE.md` marked fixed. README and `docs/DESIGN.md` name the hub.
- **Checked:** `title`, `shop_order` and `closing` at 1920x1080 are byte-identical before and after the item. Launch under xvfb with `--provider=replay --replay=res://test/fixtures/replay_3pt.jsonl`: no errors beyond the cloud's missing speech and sound devices.
- **Not checked, cannot be in the cloud:** a real finger on a real tablet across a scene change.
- **Failed:** nothing.
- **Bot:** not built yet (M0-6). Everything it needs (M0-4, M0-5, M0-8) is now on `main`.
- **Screenshot:** `title` at 1920x1080, fresh from `main` (unchanged by this item, as the spec asks).
- **Waiting on Brian:** M1-2, the style choice (`docs/ART_STYLE.md`). Runs do not wait.
- **Progress:** 10 of 48 backlog items done.
- **Next:** Tomorrow's Design run takes M3-1b (specs for the activities and the session mix), or M1-3 if Brian has chosen a style. Next Build run takes M0-9 (screen fit), then M0-6 (the bot).

## 2026-12-15 — Design run

- **Item:** M3-1b, specs for the activities and the session: `docs/specs/M3-4.md` (restock by sorting, and the frame every activity uses), `M3-5.md` (coins in the till), `M3-6.md` (bagging), `M3-9.md` (the session mix), and `M3-12.md` (a fourth activity, the shape box). On `main`. No game code changed; suite still 356 assertions, green.
- **Start state:** `main` green (356), every `run/*` branch merged, no playtest notes, no style decision from Brian. `add_repo` was not offered again; used the clone in the working directory, which has push access.
- **Specs ready for the Build run:** seventeen (`M0-9`, `M0-6`, `M2-2` to `M2-6`, `M3-2`, `M3-3`, `M3-7`, `M3-8` and the five new ones).
- **Calls made and why:**
  - **A fourth activity was missing.** Design §3.4 asks for four mini-activities besides serving and names "matching shapes"; the backlog had three. Added M3-12, the shape box (post each wooden piece through its hole), with its spec. It reuses the restock rules, so it is small.
  - **Activities no longer wait in the unlock chain.** As written, restock would first appear after about eight sessions and bagging after about twenty, so a child's first week would be serving only. Their first levels are all things a four-year-old already does (`docs/LEARNING.md` §1, "Solid at 4"), and a five-minute session needs its change of task from day one. Now: one new activity per session from the first session (restock, coins, bagging, shape box), never in a session that also brings a new kind of order; the kinds of order keep their chain (count after session 2, colour 5, size 8, shape 11, two-part 14, unchanged). `docs/LEARNING.md` §2 and `docs/specs/M3-8.md` (rules 1 and 7, tests 9 and 9b) changed to match.
  - **One thing out at a time.** In restock, bagging and the shape box a single thing is on the counter and two or three places stand across the top, each a whole column wide (three fit at the shipped `hit_box_size`; a wider knob gives two). The alternative, an open box of six things to pick from, puts more on screen than the one decision that matters.
  - **Places carry picture tags and fill up.** Kind: two example things on the tag. Colour: a paint splat. Size: the small and the big one side by side with the meant one in full colour (the grammar of the size bubble). Bagging: the same picture, then its outline as a dark shape, then two examples of a kind. The left-to-right order of the places is random, so position never teaches the rule.
  - **Help moves to the places.** The glow, the wiggle, the dimming and the stepping back are the same ladder as in serving, applied to shelves, bags and holes. After three wrong tries the other places step back and cannot take the thing.
  - **Quieter turns inside an activity.** The invitation is said once; a right placement is a pop and a hop; confetti and "All put away!" come at the end. Every thing put away is still one turn for the difficulty ladder.
  - **Coins have no wrong answer.** Every coin is the same and the till is the only place, so it is counting along with her hands; with a pile on the tray the turn ends on the last coin owed. The till's number now counts coins put in (serving one each, a coins visit one per coin, bagging one at the end, restock and the shape box none), so the number never disagrees with what she did.
  - **The session plan is computed, not a table.** Blocks of at most four customers with an activity between, ending on a plain `find` customer. Defaults: 3 minutes = `4 R 2`, 5 = `4 R 4 C 3`, 8 = `4 R 4 C 4 B 4 S 1`. From her second session the plan uses her measured seconds per turn (a quick child gets more turns and more activities, a slow one fewer). Past 1.5 times the setting she is taken straight to one last customer, with nothing said or shown. A model of the rule was run over every pace from 8 to 30 s a turn: always at least one activity, never a block above four, never more than 1.17 times the setting planned.
  - **`docs/LEARNING.md` §7's length check** now reads "from her second session, with a bot that listens to each line before it acts". The cloud bot has no voice and acts every few seconds, which is not a child's pace; M3-9 adds a timed stand-in for speech so the check means something.
  - **Bot in activities:** it follows what the growing help would show (the right place), with its usual share of mistakes. It proves a session always finishes; whether the tags are clear is judged from the fixtures.
  - **Had the five specs read by a separate agent that had not seen them written.** It re-ran the planner from the text (every table cell agreed) and found eight defects, all fixed: the bot could not have played coins (shelf coin and bubble coin had different scales, which its matching rule rejects); nothing told `Session` to give activities the ladder's level; the save of `activities` and `pace` contradicted its own test; M3-8 did not say how its ladder skills reach a plan split around a visit; the right-hand place overlapped the grown-up corner; the crate sat on the coin row; two files tables were incomplete; a config test would have broken as later items add activities. Smaller ones fixed too: size sorting now uses one thing at two sizes (a lone thing has nothing to be "big" against otherwise); animals are not put in paper bags (bagging by kind is two bags); the paying line is "Here you are!" (right for one coin too); coins past the tenth stack instead of hiding the first.
- **Not done:** M4-1 (specs for the feel milestone) is the next `[F]` item; five specs and their review used this run.
- **Found:** M3-12 (above). Restock puts animals on a shelf when the kinds include `animal` (the pet shop's own stock, and the third shelf elsewhere); left as is, worth a look in the `restock_three` fixture.
- **Failed:** nothing.
- **Bot:** not built yet (M0-6).
- **Waiting on Brian:** M1-2, the style choice (`docs/ART_STYLE.md`, pictures in `docs/screenshots/art-bakeoff/`). Runs do not wait.
- **Progress:** 11 of 49 backlog items done (M3-12 added).
- **Next:** Build run takes M0-9 (screen fit), then M0-6 (the bot). Tomorrow's Design run takes M4-1 (specs for animation, sound, the grown-up corner, speech polish), or M1-3 if Brian has chosen a style.

## 2026-12-15 — Build run

- **Item:** M0-9, the stage fits any screen shape. On `main` (59b428c). Suite went from 356 to 442 assertions, green.
- **Start state:** `main` green (356), every `run/*` branch merged, no playtest notes, no style decision from Brian. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **What changed for the child:** on a 16:10 or 4:3 tablet the shop is centered, the background runs to every edge (no grey band), and a finger lands on exactly what is drawn. Before, touches were off by much more than the spec thought (see below), so on a 16:10 tablet she would often have grabbed nothing.
- **How it is built:** `ScreenFit` (pure) says where the 1920x1080 stage sits; `TouchProvider.set_stage` measures touches across it and clamps to its edges, so the grown-up corner still works from the physical corner; `InputHub` keeps the stage current; title, shop and closing move to the stage position in `fit_to(visible)` on `_ready` and on resize; `StageBackdrop` (view only) draws the fill and background; the attract dim covers the whole screen. `tools/screenshot.sh --all` adds 1024x768.
- **Calls made and why** (in `docs/specs/M0-9.md`, "Corrections"):
  - **Touches arrive in canvas units, not window pixels.** Checked live: under the project's stretch a touch at window (640, 400) on a 1280x800 window reaches the game as (960, 600). The hub therefore hands the provider the stage in canvas units. A live probe at 1280x800 and 1024x768 afterwards: a touch on each of the six drawn slots picked that slot.
  - **The background is not scaled to cover.** I tried that first, and on 4:3 the painted shelf boards ended up above the items. The picture now stays lined up with the stage and its outer row or column is stretched into the extra bands.
- **Checked:** `title`, `shop_order`, `shop_eight_items`, `shop_attract`, `closing` at 1920x1080, 1280x800 and 1024x768, plus `shop_order` at 2400x1080. No band, edges covered, items on their boards, bubble and items inside the stage. 1920x1080 looks the same as before.
- **Seen in the pictures:** on 4:3 the customer strip's tint stops at the stage's bottom edge, and there is a plain counter band below it. It is harmless and stays as it is (re-flowing the layout is out of scope). The placeholder background's caption is still there (M2-4b).
- **Not checked, cannot be in the cloud:** a real finger on a real 16:10 tablet.
- **Failed:** nothing.
- **Bot:** not built yet (M0-6 is next).
- **Screenshot:** `shop_order` at 1280x800, fresh from `main`.
- **Waiting on Brian:** M1-2, the style choice (`docs/ART_STYLE.md`). Runs do not wait.
- **Progress:** 12 of 49 backlog items done.
- **Next:** Tomorrow's Design run takes M4-1 (specs for the feel milestone), or M1-3 if Brian has chosen a style. Next Build run takes M0-6, the bot.

## 2026-12-16 — Build run

- **Items:** M0-6, the bot player, on `main` (dc7affb). Then M0-7, the README layout and test command, on `main` (68641bf). Suite went from 442 to 489 assertions, green, and `tools/run_tests.sh` now ends with two bot sessions. M0 is done.
- **Start state:** `main` green (442), every `run/*` branch merged, no playtest notes, no style decision from Brian. `add_repo` was not offered; used the clone in the working directory, which has push access. **Today's Design run left no trace** (no commit, no branch, no log entry); nothing to finish or fix for it.
- **What the bot does:** `tools/bot.sh` plays title → ten customers → closing through a `BotProvider` in the `InputHub` (the same door a finger uses), deciding only from each scene's `bot_observe()`: the bubble's pictures and the shelf's pictures. 20% kind mistakes by default, never two in a row on one order. One result line; exit 0 only for `BOT ok`.
- **Acceptance:** seeds 1, 2, 3 in `drag` and `tap_tap`: all `BOT ok rounds=10/10`, 2 to 4 s of real time each, `max_idle` at most 3.1. `grep _model` over the bot scripts finds nothing. Stall and timeout paths checked by hand (`--bot-pace=70` → `reason=stall`, `--bot-max-seconds=5` → `reason=timeout`, both exit 1).
- **First length measurement at a child's pace** (`--bot-pace=3.5 --bot-mistakes=0.3`): drag 53.3 game-seconds, tap_tap 102.7 (max_idle 10.6). Serving alone is one to two minutes; LEARNING §4's five minutes needs the activities (M3).
- **Calls made and why** (also in `docs/specs/M0-6.md`, "Notes from the build"): `rounds=` is the till; `max_idle` counts from the end of the first unanswered action; a wrong pick in `tap_tap` is decided at pick-up. Fixed one of my own new tests (it forgot the empty frame slot after a drain). Replaced the old boot test "`--bot` still opens the title until M0-6" with "`--bot` routes to the bot", as the spec intends. The CI workflow change pushed fine.
- **No M0 checkpoint build:** the backlog gives checkpoint items to M2, M3, M4 and M6 only, so I read M0 as having none. The first is M2-7.
- **Bot:** `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.2 max_idle=3.1` (one theme exists).
- **Screenshot:** `shop_order` at 1920x1080 from `main`; unchanged, as expected (no visual change today).
- **Failed:** nothing.
- **Waiting on Brian:** M1-2, the style choice (`docs/ART_STYLE.md`). Runs do not wait.
- **Progress:** 14 of 49 backlog items done.
- **Next:** Build run takes M2-2 (content as data; M1 is blocked on Brian). Tomorrow's Design run takes M4-1 (specs for the feel milestone), or M1-3 if Brian has chosen a style.

## 2026-12-17 — Build run

- **Item:** M2-2, items, customers and themes move to data files. On `main` (f0fdd13). Suite went from 489 to 549 assertions, green.
- **Start state:** `main` green (489), every `run/*` branch merged. Brian chose art style B on 2026-12-16 (M1-2 done, M1-3 unblocked). **Today's Design run left no trace** (no commit, no branch, no log entry), the second day running; M1-3 is still open. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **Why M2-2 and not M1:** M1's open items are M1-3 (`[F]`, the Design run's) and M1-4 (blocked until M1-3), and M1 has no `[O-free]` item. Read as the 2026-12-16 run did: the Build run takes the top unblocked, specced `[O]` item, which is M2-2. It does not touch how anything looks, so it cannot conflict with the style guide M1-3 will write.
- **What changed for the child:** nothing. 60 golden runs (shelf 3/6/8 × seeds 1..20, recorded before any of this) play the same shelves and orders, with and without the data; all 36 screenshots from `tools/screenshot.sh --all` are byte-identical to `main` before the item; the bot's result lines are unchanged.
- **How it is built:** `game/data/items.json`, `customers.json`, `themes.json`, read by `Content` (pure; falls back to `Content.builtin()` with a warning when a file is missing, broken or unsound). `ShopModel` takes its pool from the theme and says who is at the counter (`customer_id()`); `shop.gd` no longer counts customers. `ShopAudio.set_pitches()` takes the voices from the data. `tools/sync_manifests.sh` appends missing rows to `tools/assets.csv` and `tools/voice_lines.csv` and regenerates `lines.json`; today it prints `SYNC assets=+0 voice=+0` and leaves `git status` clean. README has "Add an item".
- **Calls made and why** (in `docs/specs/M2-2.md`, "Notes from the build"): a manifest row counts as present by its slug, so the few existing rows with slightly different wording stay as they are; `problems()` checks the keys of all three tables and reports each fault once; whole JSON numbers become ints so customer ids match. Found on the way: a `--script` run with a new `class_name` hangs until `--import` has run; `sync_manifests.sh` imports first.
- **Bot:** `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.1 max_idle=3.1` (one theme exists).
- **Screenshot:** `shop_order` at 1920x1080 from `main`; unchanged, as the item requires.
- **Failed:** nothing.
- **Waiting on Brian:** nothing. (Worth a look: two Design runs in a row have left no trace.)
- **Progress:** 16 of 49 backlog items done.
- **Next:** Tomorrow's Design run takes M1-3, the style guide for B with A's motion ideas. Next Build run takes M2-3, the activity interface.

## 2026-12-18 — Build run

- **Item:** M2-3, a session is a sequence of activities; serving is the first one. On `main` (4569af3). Suite went from 549 to 613 assertions, green.
- **Start state:** `main` green (549), every `run/*` branch merged. **Today's Design run left no trace** (no commit, no branch, no log entry), the third day running; M1-3 (style guide) is still open. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **Why M2-3:** M1's open items are M1-3 (`[F]`) and M1-4 (blocked on M1-3), with no `[O-free]` item, so as on 2026-12-16 and 12-17 the Build run takes the top unblocked, specced `[O]` item. It changes nothing anyone can see, so it cannot conflict with the coming style guide.
- **What changed for the child:** nothing. All 36 screenshots from `tools/screenshot.sh --all` are byte-identical to `main` before the item; bot seeds 1 to 3 in both modes print the same `wrong=` and `actions=` as before; the 60 golden serving runs replay exactly through a `Session`.
- **How it is built:** `Activity` (base, harmless defaults), `ServeActivity` (adapter over `ShopModel`), `Session` (a plan of activities; activity `i` seeded `seed + i * 7919`; till = turns finished across the plan). `Zones` has destinations by index (default: the customer strip); `Select` emits `item_released(source, dest)`. `shop.gd` drives the session and reads only the current activity; `ShopModel.wrong_total` moved to `Session.wrong_total`.
- **Calls made and why** (in `docs/specs/M2-3.md`, "Notes from the build"): `bot_run.gd` needed no change (it already read the numbers from `bot_observe()`); `shop.gd` got the `_no_scene_change` test hook title and closing already have, so the ten-round scene test can reach closing; two older tests follow the renames (`_present_turn()`, `model()`); the bot's rules test now plays through a `Session`. `docs/ARCHITECTURE.md` §2.4 now matches what was built.
- **Bot:** `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.3 max_idle=3.1` (one theme exists).
- **Screenshot:** `shop_order` at 1920x1080 from `main`; byte-identical to before, as the item requires.
- **Failed:** nothing.
- **Waiting on Brian:** nothing to decide. Worth a look: the Design run has left no trace three days running (12-16, 12-17, 12-18), so M1-3 and new specs are not moving.
- **Progress:** 17 of 49 backlog items done.
- **Next:** Tomorrow's Design run takes M1-3, the style guide for B with A's motion ideas. Next Build run takes M2-4a (four more shops, 41 drawn items).

## 2026-12-19 — Design run

- **Item:** M1-3, the style guide for B (layered 2D / 2.5D) with A's motion ideas, and the specs to apply it. On `main` (82175f9). Suite went from 613 to 654 assertions, green.
- **Start state:** `main` green (613), every `run/*` branch merged, no new playtest notes. Brian's style decision (2026-12-16) was waiting; the Design runs of 12-16, 12-17 and 12-18 left nothing behind, so there was nothing of theirs to finish. `add_repo` was not offered; used the clone in the working directory, which has push access. This run pushed its branch after each step so a cut-off run would still leave its work.
- **What was made:**
  - `docs/STYLE_GUIDE.md`: the look in five lines, the ten learning colours and the world's colours, line, light, shadows, proportions, the layer order, motion rules, asset sizes, the ComfyUI words and a seven-point check for a painted file, and five checks for any item that changes a look (squint, cover, neighbour, layer, still).
  - `game/scripts/style.gd` (`Style`): those numbers as constants. The bake-off painter, which M2-4a's sprite tool reuses, now reads its outline and shading from it, so drawn art cannot drift from the guide.
  - `game/scripts/carry_pose.gd` (`CarryPose`): the carry motion Brian asked for, as plain tested maths. A carried thing grows to 1.18, leans at most 10 degrees into its travel, and its shadow drops, spreads and fades.
  - Specs: `docs/specs/M1-4a.md` (shadows, pool of light and carry motion in the live shop) and `M1-4b.md` (coin, shopkeeper, bubble). "Style" sections added to `M2-4a.md`, `M2-4b.md` and `M2-5.md`.
  - `tools/comfy_batch.py`: `STYLE_STEM` and `NEGATIVE` set to the guide's words (edited, not run).
- **Calls made and why:**
  - **M1-4 split, and most of its redrawing handed to M2.** M2-4a (items), M2-4b (backgrounds, boards, counter) and M2-5 (customers) were specced before Brian chose and already draw every picture with the painter that is style B. Redrawing them again in M1-4 would be the same work twice. So those three now carry a "Style" section and produce the final pictures; M1-4a is what none of them covers and needs no new pictures (depth and motion), and M1-4b is the remainder (coin, shopkeeper, bubble), blocked until the sprite tool exists.
  - **M2-4b's flat recipes for boards, counter and backgrounds are replaced by layered ones** (top faces, blended fronts, soft shadows), with its sizes, slugs and tests unchanged. It also now says to pale a wall that fights its things; the fruit stand's green wall behind green fruit is the likely case.
  - **The motion is tuned for a small hand.** A finger trembling by 4 px does not rock the thing; a slow drift does not tilt it; a tap-tap jump cannot swing it past the cap; the pose is the same at 30 and 120 frames a second. Each is a test.
  - **A lean never marks a wrong answer.** Wrong things float home exactly as a miss does.
  - **No knob for the look.** The numbers are art direction, not difficulty, so they live in `Style`, not `config.cfg`. A "calm motion" switch could come with the grown-up corner (M4-4) if Brian wants one.
  - **The pool of light replaces the green tinted strip** behind the customer (in M1-4a). Same job, "bring it here", without a hard-edged coloured band.
  - **Shadows are drawn by the scene, never painted into a sprite,** so one picture works on the shelf, in the hand and in the bubble, and Brian's painted files need no shadow.
  - **The till stays with M3-5,** which already draws it; M1-4b does not add one.
  - **The ComfyUI words were written without seeing a render.** The guide says so and asks Brian to write back whatever stem he freezes. Changing the stem re-rolls the seeds; no generated art is in the repo yet, so nothing is lost.
  - **Had the M1-4a spec read by a separate agent against `shop.gd`.** Six defects, all fixed in the spec (listed in its "Review" section): among them, a thing re-grabbed quickly would have been dragged home from under her finger, and the tests counted frames where motion runs on real time. One correction of my own: in tap-tap the picked thing follows the finger, it does not stay in its slot.
  - One of my new tests was wrong (it checked the lean's cap before the lean had settled); lengthened the run it measures.
- **Not checked, cannot be in the cloud:** how the lean and the growing feel under a real finger. Nothing a child sees changed today; M1-4a is where it shows.
- **Not done:** M4-1 (specs for the feel milestone), the next `[F]` item.
- **Specs ready for the Build run:** `M1-4a`, then `M2-4a`, `M2-4b`, `M2-5`, `M2-6`, and all of M3.
- **Failed:** nothing.
- **Bot:** `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.6 max_idle=1.1` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.7 max_idle=3.1`.
- **Waiting on Brian:** nothing to decide. When he first runs ComfyUI: freeze the stem and write it into `docs/STYLE_GUIDE.md` §10.
- **Progress:** 18 of 50 backlog items done (M1-4 became M1-4a and M1-4b).
- **Next:** Build run takes M1-4a (depth and motion). Tomorrow's Design run takes M4-1.

## 2026-12-19 — Build run

- **Item:** M1-4a, depth and motion in the shop: soft shadows under every thing and the customer, a carried thing that grows, leans into its travel and lifts its shadow, and a warm pool of light in place of the green strip. On `main` (540ae58). Suite went from 654 to 715 assertions, green (run three times).
- **Start state:** `main` green (654), every `run/*` branch merged; this morning's Design run (M1-3) was on `main`. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **What changed for the child:** things on the shelf stand on soft shadows that stay still while the things bob; picking one up makes it a little bigger, it leans gently the way her finger moves, and its shadow drops away; letting go, it floats home and settles upright. The left strip is now marked by a warm glow behind the customer that brightens when a thing comes near. Rules, targets, sounds and spoken lines are unchanged; `zones.gd` and `select.gd` untouched.
- **How it is built:** new `SoftBlob` (two shared gradient textures, `place()` only sets properties); `shop.gd` builds the layers in the guide's order, steps one `CarryPose` per frame in `_animate_depth`, and hands a sprite back only when the lift is gone and the return tween has finished. The pop tween on grab is gone (the lift is the pop). Glow tweens only when its level changes. Fixtures: `shop_drag` leans 7°, new `shop_carry_far`. Baseline `shop_order` refreshed; every other shop fixture changes only by gaining shadows and the glow.
- **Calls made and why** (in `docs/specs/M1-4a.md`, "Notes from the build"):
  - **Spec test 3 was off by its own arithmetic.** Six slots are 288 px apart and a rest shadow is 299 px wide (the bake-off's 150 px half-width, the look Brian chose), so the rectangles always overlap by 11 px at their invisible rims. Kept `Style` as is; the test now compares the inner 90% of each blob, where it can be seen. Screenshots agree no two shadows touch.
  - The fixture-count test now expects thirteen fixtures (one added).
  - A real grab clears a fixture's frozen pose.
- **Looked at:** `shop_order`, `shop_drag`, `shop_carry_far`, `shop_eight_items`, `shop_three_items`, `shop_attract` at 1920x1080 and 1280x800, against the spec's "look for" column and the guide's squint, layer and still checks: bubble still the clearest thing; carried thing and its shadow in front of the bubble; attract dim covers shadows and glow. With today's placeholder boxes the shelf shadows sit a little below the box; M2-4a's painted items fill more of the sprite and meet them.
- **Not checked, cannot be in the cloud:** how the lean and the growing feel under a real finger.
- **Bot:** `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.3 max_idle=1.0` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.2 max_idle=3.1` (same rounds, wrong and actions as before the item; one theme exists).
- **Screenshot:** `shop_drag` at 1920x1080 from `main`.
- **Failed:** nothing.
- **Waiting on Brian:** nothing to decide. When he first runs ComfyUI: freeze the style stem in `docs/STYLE_GUIDE.md` §10.
- **Progress:** 19 of 50 backlog items done.
- **Next:** Tomorrow's Design run takes M4-1 (specs for the feel milestone). Next Build run takes M2-4a (four more shops, 41 drawn items). M1-4b waits on M2-4a and M2-5.

## 2026-12-20 — Design run

- **Item:** M4-1, specs for the feel milestone, plus the one spec M3 was missing. Six specs, docs only; no game code changed. Suite unchanged at 715 assertions, green.
- **Start state:** `main` green (715), every `run/*` branch merged, no new playtest notes, no new decision from Brian. `add_repo` was not offered; used the clone in the working directory, which has push access. The branch was pushed after each spec.
- **What was written:**
  - `docs/specs/M3-10.md`, keepsakes. The day's coins pour into a jar, a sticker of something from today's shop is held out, and she puts it on her board herself (drag it, tap it, or tap the board; after 16 quiet seconds it goes on by itself). The closing screen loses its three sentences of text and gains two spoken lines.
  - `docs/specs/M4-2a.md`, squash and stretch, and `Pace`, one file that names every pause (debt D7).
  - `docs/specs/M4-2b.md`, the shutter: up on "The shop is open!" with the shopkeeper waving, down after the last customer.
  - `docs/specs/M4-3.md`, sounds and music made in code from recipes written in the spec; a rising note for each thing counted; music that drops under speech.
  - `docs/specs/M4-4.md`, the grown-up corner.
  - `docs/specs/M4-5.md`, the thank-you names what she gave; a beat between lines; a checker that holds every line to its frame.
- **Calls made and why:**
  - **M3-10 specced although the item was M4-1.** It was the only `[O]` item before M4 with no spec, so the Build run would have had to skip it, and M4-4 ("reset stickers") and M4-2b (what happens after the shutter) both build on it.
  - **M4-2 split** into M4-2a (motion in a turn) and M4-2b (opening and closing). They share nothing but `Pace`, and each is a full evening.
  - **Sounds are synthesised, not downloaded.** The run rules allow CC0 packs, but a recipe in the repo needs no licence tracking, gives the same file every time and can be tuned by changing a number. Checked here: Godot writes a WAV from samples headless, the cloud's ffmpeg has libvorbis, Godot loads the OGG and can loop it. A model of the ten recipes gave sane lengths and loudness, and the spec's tests use those numbers. **Nobody has heard them.** The spec has the Build run send Brian one file with every sound in a row.
  - **The music always gives way to speech** (9 dB lower while a line is spoken) and "Voices only" in the panel never mutes the customers: the game needs its speech, and the device's volume keys are there for silence.
  - **A fifth row in the grown-up corner, "Hands" (drag or tap-tap).** The design names four settings. This one is the first thing the playtest guide tells a grown-up to try, and on a tablet there is no other way to change it. Also "Reset levels", which M3-8 promised, and "Defaults", so `config.cfg` can take over again on the laptop.
  - **Quit needs a two-second hold,** like the resets (the reviewer's point: quitting mid-day gives up that day's sticker).
  - **The panel is drawn and hit-tested by hand, with no Godot buttons,** because buttons read input events themselves and hard boundary 3 says only `game/input/` may.
  - **Counted orders keep the plain "Thank you!".** The customer has just said "Three! Three apples!"; naming them a third time is a drill. Every other order gets "Thank you! An apple!".
  - **A recorded "Thank you!" beats a device-spoken named one,** so when Brian has rendered some Kokoro clips and not others, a customer never changes voice mid-turn.
  - **Stickers are saved before the closing screen opens,** and from M3-10 on the save file is used whatever `adaptive` says. Tests and fixtures are pointed away from the real file.
  - **The board shows the newest 60 stickers.** Older ones stay in the save. A book with pages would be a second thing to do on that screen.
  - **The jar's coins are not counted aloud:** a day can earn more than ten, which is past what `docs/LEARNING.md` asks of her.
  - **The opening plays only when the shop is reached from the title,** so every existing scene test and fixture starts as it does today.
- **Review:** a separate agent read all six against the code and the earlier specs: sixteen defects and some nits, all fixed in the specs. Among them: a test that asked for 41 different stickers from 40 things; music that could stay ducked for good after a scene change mid-line; the panel pausing the game but not the shutter; the line checker rejecting per-customer rows; and a backlog that still named one M4-2. `docs/LEARNING.md` §5 rule 5's example now matches the named thanks.
- **Not checked, cannot be in the cloud:** how any sound or the tune sounds; how the squash and the shutter feel.
- **Not done:** M5-1 (the Android spec), the next `[F]` item.
- **Specs ready for the Build run:** `M2-4a` next, then `M2-4b`, `M2-5`, `M2-6`, all of M3 including `M3-10`, and all of M4.
- **Failed:** nothing.
- **Bot:** `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.5 max_idle=1.0` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.2 max_idle=3.1`.
- **Waiting on Brian:** nothing to decide. When he first runs ComfyUI: freeze the style stem in `docs/STYLE_GUIDE.md` §10.
- **Progress:** 20 of 51 backlog items done (M4-2 became M4-2a and M4-2b).
- **Next:** Build run takes M2-4a (four more shops, 41 drawn items). Tomorrow's Design run takes M5-1.

## 2026-12-20 — Build run

- **Item:** M2-4a, four new shops and 41 things, each with a drawn picture. On `main` (9a07f50). Suite went from 715 to 785 assertions, green.
- **Start state:** `main` green (715), every `run/*` branch merged; this morning's Design run (M4-1, six specs) was on `main`. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **What changed for the child:** a different shop opens each time (fruit stand, bakery, toy shop, pet shop), never the same one twice running, with six of its ten things on the shelf. Every thing is a picture she can name; the boxes with a word written on them are gone. Customers ask for all 41 in the same words as before. Rules, targets and session length are unchanged.
- **How it is built:** the tables in `game/data/`; `Palette` (the ten learning colours), `ThemePick` (which shop), knob `theme`, flag `--theme=ID`; `SpriteArt` (drawings as parts) painted by `tools/gen_sprites.sh`, which never overwrites a file without `--force`. The eight old item files were checked first: untouched since the Phase 2 placeholders. `tools/sync_manifests.sh` added 33 art rows and 66 voice rows; a second run adds nothing.
- **Calls made and why** (in `docs/specs/M2-4a.md`, "Notes from the build"): the colour test measures a stroke by what it paints, not by its box (by the box, a watermelon's stripes outweighed the melon); named colours must match the palette exactly; the block, bowl, cake and bun differ from the spec's table after the cover test; a bot run without `--theme` picks its shop from the seed, so it stays repeatable. Older tests changed only where the data grew: counts (8 → 41 items, 17 → 83 lines, 1 → 5 themes, 13 → 18 fixtures), and "the fallback equals the files" is now "equals its part of the files", as the spec asks.
- **Looked at:** the contact sheet of all 41, and the five new fixtures plus `shop_order` at 1920x1080 and 1280x800. First pass redrawn: banana, pear, strawberry, cupcake, bun, kite, block, carrot, bell. Look-alikes (orange/peach/plum/apple, cookie/cracker/bun, ball/balloon, lemon/banana) differ in outline. Judged by the run's own eye, not by a child.
- **Seen, already planned:** the hint glow tints the thing itself, so a hinted purple plum looks pink on the shelf. M3-2's halo replaces the tint before any order names a colour.
- **Still placeholder:** the customers and the wall, both with captions on them (M2-5, M2-4b).
- **Bot:** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=fruit_stand seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.3 max_idle=3.1` · `BOT ok theme=bakery seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=bakery seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.3 max_idle=3.1` · `BOT ok theme=toy_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=toy_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.4 max_idle=3.1` · `BOT ok theme=pet_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=pet_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.3 max_idle=3.1` · `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.5 max_idle=1.0` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.3 max_idle=3.1`
- **Screenshot:** `shop_fruit_stand` at 1920x1080 from `main`.
- **Failed:** nothing.
- **Waiting on Brian:** nothing to decide. When he first runs ComfyUI: freeze the style stem in `docs/STYLE_GUIDE.md` §10.
- **Progress:** 21 of 51 backlog items done.
- **Next:** Tomorrow's Design run takes M5-1 (the Android spec). Next Build run takes M2-4b (the start screen with a picture button per shop, and each shop's own walls).

## 2026-12-21 — Design run

- **Item:** M5-1, the Android spec: four specs (`M5-2a`, `M5-2b`, `M5-3`, `M5-4`). On the way, two bugs in `main` found and fixed, tests first. On `main`. Suite went from 785 to 810 assertions, green, plus a new last line, `PACK ok`.
- **Start state:** `main` green (785), every `run/*` branch merged, no new playtest notes, no new decision from Brian. `add_repo` was not offered; used the clone in the working directory, which has push access. The branch was pushed after each step.
- **Bug 1 (M2-8), the one that mattered: an exported build drew no pictures and played no sounds.** `AssetLibrary` asked whether the PNG or WAV file exists. A build packs only what Godot made of those files, so in any exported build (Windows, Linux or Android) the answer was "no" for all 48 sprites, both backgrounds and all six sounds, and the game showed empty placeholders in silence. Tests and the bot stayed green because neither looks at a picture. Proved by packing the game and running the pack: `sprites=0/48 backgrounds=0/2 sfx=0/6`. The M2 checkpoint, the first build meant for Brian's child, was four Build runs away and would have shipped like that. Fixed (`AssetLibrary.is_there` also asks the resource loader). **The guard:** `tools/pack_check.sh` packs the game as an export does (no export templates needed, so the cloud can do it), runs the pack alone, and wants the game's own `ASSETS` line (`-- --asset-check`) to be the same as in the project, the data files to be in the pack, and the bot to finish a session from it. It runs at the end of `tools/run_tests.sh`. It also fails when a preset forgets `data/*.json` and `config.cfg`; M2-7's backlog line now says what its presets must carry.
- **Bug 2 (M2-9): a tap shorter than one frame was lost.** The touch provider kept only its newest sample between two frames, so press-and-lift inside one frame reached the game as a lone lift: the start target did not start, tap-then-tap picked nothing up. Rare at 60 frames a second, common on a slow tablet or a long frame. Presses and lifts are now queued; moves between two frames still fold into the newest.
- **The specs, and the calls in them:**
  - **OpenGL ("Compatibility") renderer, not the Vulkan "Mobile" one the backlog line named.** The game is 2D; OpenGL runs on older and cheaper tablets, and it is the renderer every screenshot in this repo has been taken with, so what the runs look at is what the tablet draws. Set for desktop too.
  - **M5-2 split.** M5-2a is everything about behaving like a tablet app that the cloud can test (Back does nothing, Home silences the device voice, which is a separate Android service and would talk on over the home screen; the screen may sleep after three quiet minutes; either landscape way up). M5-2b is the APK.
  - **The APK is a Gradle build with a three-file export plugin.** Android 11 and later hide the speech engine from an app whose manifest does not ask to see one, and Godot 4.4.1 does not write that line (read in its sources). Only a Gradle build lets a plugin add it. Speech is how the game talks to a child who cannot read, and a mute first install would cost Brian a round trip. If the Gradle build will not go green in three tries the spec says to ship the plain template build **with the device voice off on Android**, because asking a hidden engine for voices can close the app.
  - **The voice is never asked for in the first four seconds on a tablet.** Godot's Android code does not check that the engine has answered (read in its sources); a look too early can close the app. Not checkable from here; it is the first thing on Brian's install list.
  - **Package name `io.github.bjharbison.shopkeeper`,** which Brian owns through GitHub. It can never change without emptying her stickers. If he wants another name, the time to say so is before M5-2b.
  - **One debug signing key, made by the workflow and kept on `playtest-builds`,** so each build installs over the last and her stickers survive. A debug key (the same alias and password every Android developer has) is not a secret; I read "never commit secrets" as not covering it, and say so here because the repo is public.
  - **The APK is published only when asked** (`[apk]` in a commit message, or Brian pressing the button), three times by runs before v1.0, because each copy adds about 55 MB to the repo's history. Every build is kept for 14 days as a workflow artifact.
  - **The workflow fails the build if the APK asks for any permission,** which makes design §3.9 a machine's job.
  - **Touch (M5-3):** a resting finger (a thumb on the edge, the heel of a hand) gives way to a new one; a finger that has travelled never does, so a palm cannot take a thing out of her hand. A lift waits 0.09 s, so a blip in contact does not drop what she carries. No smoothing: a carried thing stays exactly under her finger. Every target at least 15 mm on an 8-inch tablet, checked over every fixture. All of it lives under the input seam; `Pointer` does not change.
  - **A one-mode "drag or tap, whichever she does" was left out of M5-3** though it may be the kindest way to play on a tablet: it changes how the game is played, which a playtest note should ask for.
  - **Performance (M5-4) is held by counting, not timing.** Measured today: the shop draws in 20 draw calls. The cloud cannot time a tablet, so the spec loads everything before the shop opens, puts budgets on nodes, canvas items, tweens and texture memory, checks that ten sessions leave nothing behind, and puts the real frame rate on the grown-up panel for Brian to read.
  - **No emulator test in the workflow.** It cannot hear speech or feel touch, which are the things in doubt. Brian's tablet (M5-5) is the test.
- **Review:** a separate agent read the four specs against the code, the earlier specs and Godot's Android sources, with probes. Four blockers and seventeen more, all fixed in the specs. The blockers: the Android export refuses to start, with an empty error, unless one texture setting is on; an early look for voices can close the app; my Home handling would have swallowed her first touch after coming back; and my hand-off rule would have let a resting thumb in the customer strip deliver a thing she had only picked up (a hand-off now cancels the gesture instead of ending it). Also: the minimum Android version silently becomes 7 in a Gradle build unless set; the icon's geometry failed its own test; Godot's process-time monitor is a once-a-second maximum, not a frame time.
- **Checked here:** the preset loads in the 4.4.1 editor and complains only of the missing SDK; the export plugin loads headless; every option, flag and variable name against the sources; the project settings and notification names with the binary.
- **Not checked, cannot be in the cloud:** that the APK builds (GitHub Actions will say), that the customers speak on Brian's tablet, how the touch rules feel under a small hand, the real frame rate.
- **Worth a look (Brian):** by v1.0 the checkpoint zips and three APKs will bring the repo close to the 300 MB rule. A GitHub release would hold builds outside the history; the run rules name the `playtest-builds` branch, so I left it.
- **Specs ready for the Build run:** `M2-4b` next, then `M2-5`, `M2-6`, all of M3, all of M4, and now all of M5.
- **Failed:** nothing.
- **Bot:** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=bakery seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=toy_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.4 max_idle=1.0` · `BOT ok theme=pet_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.3 max_idle=1.0` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.3 max_idle=3.1` · `PACK ok data=files themes=5 sprites=48/48 backgrounds=2/2 sfx=6/6 voice=0/83 config=yes`
- **Waiting on Brian:** nothing to decide. Say so before M5-2b if the package name should be something else. When he first runs ComfyUI: freeze the style stem in `docs/STYLE_GUIDE.md` §10.
- **Progress:** 24 of 54 backlog items done (M5-2 became M5-2a and M5-2b; two bugs added and fixed).
- **Next:** Build run takes M2-4b (the start screen with a picture button per shop). Tomorrow's Design run takes M6-1 only when M5 is built; until then there is no open `[F]` item, so it reads the playtest notes, re-reads the oldest unbuilt specs against `main` as it now is (M2-5, M2-6 and M3-2 were written before M2-4a landed), and fixes what has drifted.

## 2026-12-21 — Build run

- **Item:** M2-4b, a start screen she can use alone, and each shop looks like itself. On `main` (cd86a26). Suite went from 810 to 868 assertions, green.
- **Start state:** `main` green (810), every `run/*` branch merged; this morning's Design run (M5-1, two bug fixes) was on `main`. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **What changed for the child:** the start screen shows four big cards, one per shop, each with three of its things on it in the shop's colour. "Let's open a shop!" and the cards hop one after another; again after 8 quiet seconds. She touches one: "The bakery!", the card pops, the others fade, and that shop opens about a second later. A touch between the cards makes them all hop and chooses nothing; there is no wrong shop. In the shop: each has its own wall, striped awning and wooden boards under the rows, a counter with a top you could put things on, and no "PLACEHOLDER BACKGROUND" caption anywhere (the closing screen too).
- **How it is built:** `ThemePick.button_rects/button_at/shown_themes` (pure, tested), `ShelfBoards` (drawn where `Zones.row_ys()` puts the rows, so boards follow the knobs), six backgrounds painted in code by `tools/gen_sprites.sh --backgrounds --force` (the two captioned placeholders replaced, checked first: unchanged since Phase 2). Knob `theme` now defaults to `choose`; new knob `idle_repeat_seconds` (8). Six new lines (`title_pick`, `theme_<id>`) through `audio.gd`, voice `af_bella` in the manifest; `tools/sync_manifests.sh` added 4 background rows and 5 voice rows.
- **Calls made and why** (in `docs/specs/M2-4b.md`, "Notes from the build"): the title reads where a press *landed* (the first press among the frame's samples), not where the finger is now, because the input hub can hand over a press, a lift and a second press in one frame; the fruit stand's wall is lifted toward white (it swallowed the pear); the `any` screen also says its invitation; title fixtures are held still.
- **Older tests changed, proving the same things through the new screen:** M0-8's title tests and the recording check now tap the first shop button and wait for its name and 0.6 s; M2-4a's title test waits the same way; `theme` defaults to `choose`; 83 → 89 lines; 18 → 21 fixtures.
- **Child fit:** one thing to do; no reading (the word "Shopkeeper" is decoration); cards are 0.36 of the width (`hit_box_size` 0.22), clear of the edges and the grown-up corner; invited again after 8 s; touch to first customer about 1 s plus the shop's name.
- **Looked at:** all four title fixtures and the four shops, `shop_three_items`, `shop_eight_items`, the bubble widths and `closing`, at 1920x1080, 1280x800 and 1024x768. Every thing's shadow lands on its board. On 4:3 the awning stretches up into the top band (the backdrop's edge rule); reads as a taller awning. Baselines refreshed.
- **Bot:** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=18.0 max_idle=1.4` · `BOT ok theme=fruit_stand seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=25.0 max_idle=3.1` · `BOT ok theme=bakery seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=18.0 max_idle=1.3` · `BOT ok theme=bakery seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.9 max_idle=3.1` · `BOT ok theme=toy_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=18.1 max_idle=1.5` · `BOT ok theme=toy_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.6 max_idle=3.1` · `BOT ok theme=pet_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.7 max_idle=1.2` · `BOT ok theme=pet_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.7 max_idle=3.1` · `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=17.9 max_idle=1.2` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=24.8 max_idle=3.1` · `PACK ok data=files themes=5 sprites=48/48 backgrounds=6/6 sfx=6/6 voice=0/89 config=yes`
- **Screenshot:** `title` (the new start screen) at 1920x1080 from `main`.
- **Still placeholder:** the customers ("customer 1" written on them, M2-5) and the closing screen's words (M3-10).
- **Failed:** nothing.
- **Waiting on Brian:** nothing to decide. Before M5-2b if the Android package name should change; when he first runs ComfyUI, freeze the style stem (`docs/STYLE_GUIDE.md` §10).
- **Progress:** 25 of 54 backlog items done.
- **Next:** Tomorrow's Design run has no open `[F]` item: it re-reads the oldest unbuilt specs (M2-5, M2-6, M3-2) against `main` and fixes drift. Next Build run takes M2-5 (ten customers with their own look, voice and reactions).
- **Later the same evening, with Brian:** he plans to let other families install the game after v1.0 (one family per tablet). At his request the Android build will use a private signing key instead of the public debug key: `docs/specs/M5-2b.md` changed (key made once by the workflow, protected by a password only he holds, kept encrypted on `playtest-builds`; nothing is published without it), and `M5-1c [BRIAN]` added: create the repository secret `ANDROID_KEY_PASSWORD` before the first APK. Public release itself noted under "After v1.0". Progress: 25 of 55.

## 2026-12-22 — Design run

- **Item:** no `[F]` item is open until M5 is built, so, as yesterday's entry planned: the three oldest unbuilt specs (`M2-5`, `M2-6`, `M3-2`) read against `main` as it is now and corrected in place. One bug in `main` found and fixed on the way, test first. On `main`. Suite went from 868 to 869 assertions, green.
- **Start state:** `main` green (868), every `run/*` branch merged, no new playtest notes, no new decision from Brian. `add_repo` was not offered; used the clone in the working directory, which has push access. The branch was pushed after each spec.
- **Why this was worth a run:** the three specs were written between 13 and 14 December, before the activity interface, the shadows and carry pose, the five shops and the new start screen landed. Tonight's Build run builds `M2-5` word for word with nobody to ask.
- **`M2-5` (ten customers; built tonight):**
  - **The drawing scale was wrong, found with a probe render.** At the spec's 250 px per unit the child filled 323 of the file's 420 px and would have stood small with a wide gap under the bubble. Now 320 px per unit with every part inside x ±0.88; at that scale the bake-off child's raised hand and the soles of its shoes were cut by the file's edge, so customer 1 gets both arms down and shoes a step higher. Tests now check that nothing touches the file's edges.
  - The exact shadow, feet-pivot and hop lines for `shop.gd` as M1-4a left it; `_show_customer()`, so the next customer already wears their own face while sliding in (today the picture is set only when the order is presented); one tween for all customer motion; the slide fades, so nothing stands in the side band on a wide screen.
  - **The thing she gave now leaves with the customer.** Without that it would have hung at the counter for 1.25 s while one customer left and the next arrived.
  - `customers_all` (the picture of all ten for Brian) could not be a fixture as written, because fixtures are scenes; a fixture row may now name a script. Its sizing is redone for this project's canvas stretch.
  - Earlier tests the new rule touches, by name and line, so the Build run does not have to find them: the 1,2,3,4,5 order, the wait after a delivery, "unknown customer 9" (who now exists).
  - `docs/specs/M1-4b.md` (the shopkeeper) follows the new drawing numbers.
- **`M2-6` (help inside a turn):** the "others step back" look as first written would have been overwritten every frame by the bob, the carry pose and the float home, and the wrong thing she had just offered would have stayed full size. It is now one number read by the code that already places shelf things. **The attract pause can no longer come before the wiggle:** a grown-up who raised `idle_repeat_seconds` to 12 (the playtest guide suggests raising it) would have lost the wiggle to the pause at 20 s, and a child who only watches could not have finished a turn; the pause now waits at least 2.5 times the repeat. Also: one rule for what resets the quiet clock; `tools/bot.sh` passes the `SPEECH` line on (the acceptance check needed it); what the bot can and cannot prove; the style guide's motion limit and still test, which the wiggle would otherwise break. `M4-2b`'s clock test adjusted to the new floor.
- **`M3-2` (counting):** its refill test said the opposite of its refill rule (the rule stands). The shop as built could not show an empty place (it reads the shelf by position and never clears a picture, so a handed-over apple would have reappeared). **A counted number can no longer be dropped from the speech queue**: the queue keeps three waiting lines, and the last hand-over plus the next order could push "two..." out; count lines are now marked to be kept. Eleven earlier shop tests, not two, need pinning to plain orders, and four earlier assertions change because the lines and the bubble layout do; all listed by line. `_pop`, which the spec used, was removed in M1-4a; `_pop_in` is defined. Small matching fixes in `M2-4a`, `M3-3`, `M3-4`.
- **Bug fixed (M2-10):** after a right thing landed with the customer, the shelf bob pulled it straight back up to its shelf row, so for half a second it hung in the air inside the bubble's space (on `main` since M1-4a). Found by the second reader of `M2-5`. One line in `_animate_idle`, one new assertion.
- **Calls made and why:**
  - **The halo stays for counting, colour, shape and size turns only in `M3-2`;** plain orders keep the tint there, so every earlier picture stays byte-identical through M3-2 and M3-3. The pink plum on plain orders becomes its own small item after them, **M3-13**.
  - **`hint_glow` and `hint_rounds` rule plain orders only,** as `M3-8` already says. A counting turn at L1 glows whatever they are set to. I first wrote the opposite and took it back: three later specs build on `base_hint = (level == 1)`.
  - **Corrections are written into the spec text,** with a short "Checked against main" list at the end of each, so the Build run reads one true text.
- **Review:** `M2-6` and `M3-2` were read by separate agents with the code open (17 and 16 points, checked and taken in; I verified the main claims against the code myself). `M2-5` I read myself, then a second agent read the corrected text with probes of its own: 17 more points, among them the cut shoes and a queue test that a correct queue would have failed. All taken in.
- **Not checked, cannot be in the cloud:** how the ten customers look to a child (the Build run draws them and sends Brian `customers_all`); how the moves and the slide feel.
- **Specs ready for the Build run:** `M2-5` next, then `M2-6`, all of M3 including `M3-10`, all of M4, all of M5. Read against today's `main`: `M2-5`, `M2-6`, `M3-2`. Not yet re-read: `M3-3`, `M3-7`, `M3-8` (14 December) and the activity specs of 15 December.
- **Failed:** nothing.
- **Bot:** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=18.1 max_idle=1.4` · `BOT ok theme=bakery seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=18.5 max_idle=1.6` · `BOT ok theme=toy_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=18.4 max_idle=1.6` · `BOT ok theme=pet_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=18.3 max_idle=1.6` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=25.1 max_idle=3.1` · `PACK ok data=files themes=5 sprites=48/48 backgrounds=6/6 sfx=6/6 voice=0/89 config=yes`
- **Waiting on Brian:** nothing to decide. Still open from before: the repository secret `ANDROID_KEY_PASSWORD` before the first APK (M5-1c); say so before M5-2b if the Android package name should change; when he first runs ComfyUI, freeze the style stem (`docs/STYLE_GUIDE.md` §10).
- **Progress:** 26 of 57 backlog items done (two added today: M2-10, fixed, and M3-13).
- **Next:** Build run takes M2-5 (ten customers). Tomorrow's Design run reads the playtest notes, then re-reads `M3-3`, `M3-8` and `M3-7` against `main` the same way.


## 2026-12-22 — Build run

- **Item:** M2-5, ten customers, each with a drawing, a voice pitch and a happy move. On `main` (e8cac0e). Suite went from 869 to 938 assertions, green.
- **Start state:** `main` green (869), every `run/*` branch merged; this morning's Design run (M2-5, M2-6, M3-2 re-read against `main`; M2-10 fixed) was on `main`. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **What changed for the child:** ten different visitors (child, grandma, dog, robot, rabbit, grandpa, cat, penguin, astronaut, farmer) come in a shuffled order, never the same one twice running; the last words drawn on a character ("customer 1") are gone. When she hands over the right thing the customer does their own little move (hop, bounce, sway, wiggle, spin or stretch), then slides off to the left with it and fades while the next one slides in already wearing their own face. A wrong thing gets a small giggle shake. The last customer of the day does the move and stays.
- **How it is built:** `CustomerQueue` (a shuffled bag with its own RNG, so seeded shelves and orders are untouched: the golden file passes as it was), `CustomerMoves` (pure curves), `move` in `customers.json` and `Content`; in `shop.gd` the customer turns about her feet (`_stand_pos()`), one tween for all her motion, and the hand-over is one tween chain (no timer). Drawings in `SpriteArt.customer_parts`, painted by `tools/gen_sprites.sh --customers --force` (the five old files were the lettered pegs, as the spec checked). `tools/sync_manifests.sh` added 5 art rows. Fixture rows may name a script (`customers_all`).
- **Earlier tests changed, as the spec listed:** the 1,2,3,4,5 order became "ten different in the first ten, no repeats in a row" (the rule changed on purpose); the bubble test waits until the hand-over ends and checks the new customer by id; the unknown-customer problem uses 99; two fixture checks read the id from the model; the shadow test reads `_stand_pos()`; counts 5 → 10 customers, 21 → 26 fixtures. One more, not in the spec's list: the problems-table row "customer id below 1" gained a `move`, so it still fails for its id.
- **Calls made and why** (in the spec, "Notes from the build"): one list of moves (`Content.MOVES` is `CustomerMoves.KINDS`); the penguin gets a hand-placed glint because the painter's shine landed on its face; grandpa's flat cap redrawn after its first outline failed to triangulate.
- **Looked at:** `customers_all` and the four new shop fixtures plus `shop_order`, at 1920x1080 and 1280x800. Ten clearly different, friendly figures; nothing cut off; head about 35 px under the bubble's tail; the stretch and the hop stay under the bubble. Brian's drop-in checked in a scratch copy (child's picture over `customer_7.png` showed in the cat's place). `docs/screenshots/baseline/shop_order` refreshed (another customer now opens the seeded shop).
- **Child fit:** one thing to do; no reading (no words on any character now); targets unchanged; a wrong thing is still a giggle and the kind line; nothing scary; a ten-turn session grew by about 7.5 s of game time.
- **Bot:** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.3 max_idle=1.5` · `BOT ok theme=fruit_stand seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.4 max_idle=3.1` · `BOT ok theme=bakery seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.2 max_idle=1.3` · `BOT ok theme=bakery seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.4 max_idle=3.1` · `BOT ok theme=toy_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.5 max_idle=1.7` · `BOT ok theme=toy_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.6 max_idle=3.1` · `BOT ok theme=pet_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.7 max_idle=1.7` · `BOT ok theme=pet_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.0 max_idle=3.1` · `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.1 max_idle=1.4` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=30.8 max_idle=3.1` · `PACK ok data=files themes=5 sprites=53/53 backgrounds=6/6 sfx=6/6 voice=0/89 config=yes`. `max_idle` grew by at most 0.3.
- **Screenshot:** `customers_all` at 1920x1080 from `main`, sent to Brian.
- **Failed:** nothing.
- **Waiting on Brian:** nothing to decide. Still open: the repository secret `ANDROID_KEY_PASSWORD` before the first APK (M5-1c); say so before M5-2b if the Android package name should change; when he first runs ComfyUI, freeze the style stem (`docs/STYLE_GUIDE.md` §10).
- **Progress:** 27 of 57 backlog items done.
- **Next:** Tomorrow's Design run reads the playtest notes, then re-reads `M3-3`, `M3-8` and `M3-7` against `main`. Next Build run takes M2-6 (help inside a turn).


## 2026-12-23 — Design run

- **Item:** no `[F]` item is open until M5 is built, so, as yesterday's entries planned: the next five unbuilt specs read against `main` and corrected in place (`M2-6`, `M3-2`, `M3-3`, `M3-7`, `M3-8`), and one bug in `main` found and fixed on the way, test first (M2-11). On `main`. Suite went from 938 to 946 assertions, green.
- **Start state:** `main` green (938), every `run/*` branch merged, no new playtest notes, no new decision from Brian. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **Why `M2-6` and `M3-2` again:** both were read on the morning of 22 December, and M2-5 (the hand-over as one tween chain, the thing she gave leaving with the customer) landed that evening. `M2-6` is built tonight.
- **`M2-6` (help inside a turn; built tonight).** The reader built the item once outside the repo, as the spec reads, and ran the suite, the bot lines and the four pictures against it: 937 of 941 pass and the four failures are exactly the earlier checks the spec lists. Found on the way: the thing she gave would have come back to full strength at the counter (the per-frame colour did not skip it); the third wrong thing would have floated to its old place and jumped 30 px; a touch did not end a quiet wiggle; the quiet repeat would have played the tap's `pop`; clock tests in steps of 0.1 are one step late (0.25 now); the quiet clock ticks after the attract clock or the pause drifts a frame per repeat; fixture key order; one more earlier test that changes (the wake-up touch now says the order again). The bot's numbers before the item are written into the acceptance check.
- **Bug fixed (M2-11):** the touch that wakes the shop from the attract pause could pick a thing up: only the first sample of the press was skipped, so a finger resting on a shelf thing grabbed it in drag mode, or picked it up on lifting in tap-then-tap. The rest of that press is now skipped until she lifts (`_ignore_until_up`, the flag fixtures already use). Reported by the `M2-6` reader from the code; I wrote the test, saw it fail in both modes, then fixed it. `M2-6`'s line numbers follow.
- **`M3-2` (counting), after M2-5:** the counted hand-over is now written against the real chain, by function. Each thing but the last is gone on landing and the bubble's picture stands for it; only the last leaves with the customer. **The customer would have left under her own count** ("Three! Three apples!" said by someone already gone, the last picture never seen full): the bubble now fills at landing and she leaves when no line is waiting. `_pop_in` no longer tweens `scale` (M2-6 writes it every frame); help is not reset by each hand-over; one `_show_turn()` so a forced turn and a fixture draw the right shelf; eleven shop test sites and five earlier assertions by name.
- **`M3-3` (colour, shape, size):** measured the drawings. The donut's dough outweighs its icing, so every coloured donut would have failed the spec's own "the named colour is the biggest part" test; the cupcake's paper cup is light blue, so every cupcake on a colour shelf would have shown blue. Both fixed on the variants only. Small things would have hung 36 px above the shelf board. Under help the other things turn paler, not darker, on colour turns (dark grey would recolour them). `colors` as a list would have arrived as text. "Earlier tests pass untouched" was false: five named. The style guide's "colour is never the only difference on one shelf" contradicts a colour shelf; the spec tells the Build run to reword it to `docs/LEARNING.md`'s rule.
- **`M3-7` (two-part orders):** what happens to the first thing was not written (M3-2's `"more"` path; only the last takes M2-5's chain). Five earlier assertions break, none were listed (the order-line frame, the eight-word limit: every two-part line is nine words). Two pictures would have touched in a narrow bubble. The bot acceptance proved nothing: with the shipped list a first session has no two-part order; it now runs `--skills=find,two_part`. One clip per whole line, never joined from two.
- **`M3-8` (adaptive difficulty):** **a streak that reached three during the warm-up could never step up** (the rule said "three in a row" and a literal `== 3` is passed at four); now "three or more", looked at after the warm-up, down before up, and a small model of the rules gives the same unlock days as before. A shop that cannot make a skill would have stalled the unlock chain for good. The save: the folder must be made, JSON numbers come back as floats, a broken file must not print an engine error (all tried in Godot), and **the test suite would have read and written the real save**; it gets its own path. The golden file does not change; every bot line from the shipped config does, and the spec says so.
- **Between specs, done by me after the five readings:** `M3-7` no longer builds what `M3-2` now builds (the last picture filling, help kept across a hand-over) and uses `M3-3`'s one rule for a narrow bubble; `M3-2` leaves the carry branch on M2-6's `_rest_scale`; `M3-3` and `M3-7` say what to add if `M3-8` lands first; `M3-4` hooks into `_show_turn()` and its fixture sets `adaptive` only once the knob exists; `M4-5` counts the customer who waits for her count; `M3-9` knows `--start-unlocked`; `M3-8` tells the Build run to add `--start-unlocked` to the bot check in `docs/RUN_RULES.md` when it lands (without it every bot run would be a new child's first day).
- **Calls made and why:**
  - **Counted things vanish as they land; only the last leaves with the customer.** A pile in the customer's hands would be a new look and new pictures; the bubble filling up already shows what was given. Written under "Out of scope" in `M3-2`.
  - **The wake-up touch does nothing but wake** (and, after M2-6, say the order again). A child might like the thing to lift at once, but both the code's comment and M2-6's tests say the touch is swallowed, and a surprise grab on a paused screen is the less kind reading.
  - **Warm-up length (2) and the last-four window stay named constants** in `skill_ladder.gd`, not knobs: they are the shape of the rule, and `docs/LEARNING.md` §6 lists the knobs a grown-up tunes.
  - **Lowering then raising the difficulty ceiling loses the higher level;** she climbs back one step a session. Kept as first written: simple, and it errs on the easy side.
- **Review:** each spec was read by a separate agent with the code open; `M2-6` by building it. I checked the claims I leaned on against the code (the wake bug by a failing test; the order-line frame and word limit; items as text; the style guide line), read `M2-6` in full, and reconciled the five texts with each other.
- **Not checked, cannot be in the cloud:** nothing of `M3-2`, `M3-3`, `M3-7`, `M3-8` exists yet, so their corrections rest on reading, arithmetic and small probes, not on a running game. How long the customer's wait for her count feels with the tablet's real voice. Whether a wooden shape piece stands out against the shelf boards (the spec has a fallback).
- **Specs ready for the Build run:** `M2-6` next, then the M2 checkpoint (`M2-7`, no spec needed), all of M3, M4, M5. Read against today's `main`: `M2-6`, `M3-2`, `M3-3`, `M3-7`, `M3-8`. Not yet re-read: `M3-4`, `M3-5`, `M3-6`, `M3-9`, `M3-12` (15 December) and `M3-10`.
- **Failed:** nothing.
- **Bot:** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.6 max_idle=1.6` · `BOT ok theme=bakery seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.6 max_idle=1.7` · `BOT ok theme=toy_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.7 max_idle=1.6` · `BOT ok theme=pet_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=26.0 max_idle=1.7` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.9 max_idle=3.1` · `PACK ok data=files themes=5 sprites=53/53 backgrounds=6/6 sfx=6/6 voice=0/89 config=yes`
- **Waiting on Brian:** nothing to decide. Still open from before: the repository secret `ANDROID_KEY_PASSWORD` before the first APK (M5-1c); say so before M5-2b if the Android package name should change; when he first runs ComfyUI, freeze the style stem (`docs/STYLE_GUIDE.md` §10).
- **Progress:** 28 of 58 backlog items done (one added today: M2-11, fixed).
- **Next:** Build run takes M2-6 (help inside a turn), then the M2 checkpoint build. Tomorrow's Design run reads the playtest notes, then re-reads `M3-4` (the frame the other activities use) and `M3-5`, `M3-6`, `M3-12` against `main`.



## 2026-12-23 — Build run

- **Item:** M2-6, help inside a turn (`docs/specs/M2-6.md`). **On `main`** at `c03c47e`. Suite 946 → 1033 assertions, green.
- **Start state:** `main` green (946), every `run/*` branch merged, the newest (`run/20261223-design-drift2`) 13 hours old and merged. `add_repo` was not offered; used the clone in the working directory, which has push access. Godot 4.4.1 from the GitHub release.
- **What she gets:** quiet for 8 s and the customer asks again (hop, bubble pulse); quiet for 16 s and the right thing rocks; one wrong try gives the soft glow, two the strong glow and the wiggle with the others dimmed, three and the others shrink, fade and cannot be picked up. Any touch sets the quiet clock back. The attract pause counts only quiet seconds and never comes before the wiggle; waking from it says the order once more. New knob `help_clear_after` (3, 2..5). Bot: `--bot-log-speech`, and it never picks a blocked thing.
- **Calls made and why:**
  - **M2-6 before M1-4b.** M1-4b's needs were all met once M2-5 landed, so by the run rules it is the earliest open `[O]` item. But the backlog still marked it BLOCKED, this morning's Design run planned M2-6 for tonight and had trial-built it against today's `main`, and M1-4b's spec has not been read against M2-5's code. Took M2-6; removed the stale BLOCKED wording, so the next Build run takes M1-4b.
  - **A press during the hand-over** resets the quiet clock but does not recompute the look (the spec said both "call `_update_hints()` on every press edge" and "not during the hand-over"; the second wins). Noted in the spec.
  - **Test 12 hands over with a real drag**, not a direct `_on_item_released` call: called directly, nothing woke the attract clock, and the second turn ran into the attract pause. Noted in the spec.
- **Earlier tests changed, as the spec listed (and no others):** `shop_hint_strong` is two wrong tries (and checks that another thing is dimmed); one wrong try in `_test_serve_activity` gives strength 1, not 2; the fixture list is 29; the wake-up touch now says the order once more, still grabs nothing.
- **Tests first:** the section was written before it was run; I then ran it against `main`'s `shop.gd`, `select.gd` and `serve_activity.gd`: 10 failures and five script errors, all in the new section and the four changed checks. With the new code all pass.
- **Acceptance:** `--bot-mistakes=0.5` seeds 1/2/3: `wrong=4 actions=15`, `wrong=4 actions=15`, `wrong=5 actions=16`, the same as before the item. `--bot-pace=14 --bot-mistakes=0 --bot-log-speech`: `BOT ok … game_seconds=154.8`, `SPEECH order_pear,order_pear,thanks,order_peach,order_peach,thanks,…` (each order twice, then thanks, ten times).
- **Pictures:** `shop_help_1`, `shop_hint_strong`, `shop_help_3`, `shop_quiet_2` at 1920x1080 and 1280x800, looked at. Each shows what its row says; in `shop_help_3` the others are small, faded and raised and nothing reaches the bubble. The strong glow still turns the pink flower orange on the shelf: that is M3-13, already in the backlog.
- **Child fit:** one thing to do; no reading; the right thing keeps its full hit box at every strength; nothing waits more than 8 s without a prompt while she can act; a wrong try is still a giggle and kind words; nothing counts down where she can see it.
- **Failed:** nothing.
- **Bot:** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.3 max_idle=1.5` · `BOT ok theme=fruit_stand seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.4 max_idle=3.1` · `BOT ok theme=bakery seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.7 max_idle=1.7` · `BOT ok theme=bakery seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.1 max_idle=3.1` · `BOT ok theme=toy_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.4 max_idle=1.7` · `BOT ok theme=toy_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.2 max_idle=3.1` · `BOT ok theme=pet_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.1 max_idle=1.6` · `BOT ok theme=pet_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.7 max_idle=3.1` · `BOT ok theme=corner_shop seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.5 max_idle=1.7` · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.3 max_idle=3.1` (on `main` after the merge; ten of ten finished).
- **Waiting on Brian:** nothing new. Still open: the repository secret `ANDROID_KEY_PASSWORD` before the first APK (M5-1c); say so before M5-2b if the Android package name should change; freeze the ComfyUI style stem when he first runs it.
- **Progress:** 29 of 58 backlog items done.
- **Next:** Tomorrow's Design run reads the playtest notes, re-reads `M1-4b` against `main` (written before M2-5's code landed), then `M3-4`, `M3-5`, `M3-6`, `M3-12` as planned. Next Build run takes M1-4b, then the M2 checkpoint build (M2-7).


## 2026-12-23 — with Brian, in chat

- **Item:** M2-12, two till fixes Brian asked for after watching a recording of the bot. On `main` (7b3c714). Suite 1033 → 1044 assertions, green.
- **What changed:** the coin count sits on a cream plate at the right end of the counter with a small coin picture instead of "¤"; the row of ten coins ends before the plate (`_till_rect`, `_coin_pos` in `shop.gd`), whatever `drop_zone_size` is. The plate uses `AssetLibrary.texture("coin")`, so the new coin of M1-4b shows there too. New fixture `shop_full_till` (nine coins); the fixture list is 30.
- **Not changed:** past ten coins the row still starts again on top of itself, as before (`rounds_per_session` ships as 10).
- **Looked at:** `shop_full_till` at 1920x1080 and 1280x800, `shop_bubble_wide` at 1280x800.
- **Bot:** all five `run_tests.sh` sessions `BOT ok`, `PACK ok`.
- **Failed:** nothing.
- **Progress:** 30 of 59 backlog items done.
- **Next:** unchanged: M1-4b, then the M2 checkpoint build (M2-7).


## 2026-12-24 — Design run

- **Item:** no `[F]` item is open until M5 is built, so, as yesterday's entries planned: `M1-4b` (built tonight) checked by a trial build, and `M3-4`, `M3-5`, `M3-6`, `M3-12` read against `main` and corrected in place; then the five reconciled with each other and with `M3-2`, `M3-3`. On `main`. Suite 1044, green (only a test's message changed).
- **Start state:** `main` green (1044), every `run/*` branch merged, no new playtest notes, no new decision from Brian. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **`M1-4b` (coin, shopkeeper, the bubble's outline and shadow; built tonight).** The reader built it as written in a copy outside the repo: 1066 pass, none of the earlier 1044 changes, `PACK ok` 53/53, the bot's rounds, wrong tries and actions the same. From the pictures: the bubble's shadow could not be seen as specified (now larger and stronger, ending above every face); the coin's ring and star vanished at 96 px and on M2-12's small plate picture (thicker outline, darker ring, the star as fill plus stroke); the shopkeeper's hair bunches hid her waving hand and the apron hid her legs (bunches on top, hand drawn last, apron to the hem). A test bound contradicted the drawing rule (±1.1 against a file cut at ±0.9375). The sprite tool always saved at 256 px: the size is now an argument. `shop_full_till` joins the fixtures to look at. I looked at `shop_full_till` and `shop_attract` from the trial at 1280x800.
- **`M3-4` (restock; the frame for the other activities).** A session, fixture or test that starts on a restock got no places (`_ready` never calls `_show_turn()`). Every thing put away would have run M2-5's whole customer chain: the shopkeeper sliding out and back each time. The invitation would have been said in the last customer's pitch. M2-6's per-frame code would have tinted and wiggled the thing, not the place. Things and colours cycled together (all cupcakes one colour). A shelf board would have been drawn across the counter. The sprite tool had no way to paint the props (`--props`).
- **`M3-5` (coins in the till).** **The bot could not finish it:** it always carries to the customer, and there is none. After M2-12 "till", "count plate" and "coin row" are three different things and the spec now says which each time; stacked coins would have covered the plate from the 21st. The tray picture was square and could hold under three coins (now 1024x432). A fixture's coins never reached the plate.
- **`M3-6` (bagging) and `M3-12` (shape box).** As outlines the watermelon, pie and croissant are blobs: swapped for strawberry, donut and cake, and the likeness test now keeps each shape's proportions. Outlines are made when drawn from the picture's own transparency, so a painted file needs no code change (its background must be removed). The shape box's lid was the same pale wood as the pieces, and its hole overlapped the row of posted pieces: the lid is blue and the hole moved.
- **Every bot acceptance line in the four specs ran one seed, not three** (`--bot-seed=1..3` is read as 1). Each now names three runs and says what a bot line proves: that a visit ends, not that a tag can be read.
- **"Earlier tests pass untouched" was false in all four;** each now names the assertions that change (line counts, fixture names, the wanted sprites).
- **Between specs, done by me:** `M3-4` names the function `M3-6` calls for its kinds (`_kind_job`); `M3-5`, `M3-6`, `M3-12` use `M3-4`'s names as corrected (the `"activity"` key inside `"state"`, `--props` and `SpriteArt.PROPS`, held things as `{ sprite, scale }`, the speaker rule); `M3-5`'s till and tray join the pack check like the other activity pictures; fixture counts in `M3-2` and `M3-3` follow today's 30.
- **Calls made and why:**
  - **`M1-4b` gains one line of `shop.gd`:** a coin on the counter is drawn 96 px high whatever its file's size. Without it a larger painted coin from Brian's ComfyUI would overflow the row, against the style guide's own promise. Tested in the trial.
  - **The hint on a shelf or bag is a yellow frame, not a halo** (`M3-4`): by arithmetic a halo behind a filled box shows at under 0.13 alpha, so the first-level hint would be invisible.
  - **A coin let go away from the till makes the till hop** (`M3-5`): each touch resets the quiet clock, so a child offering coins to the customer would otherwise never be helped.
  - **The shape box's lid is blue** (`M3-12`), so pale wooden pieces stand out on it.
- **Bug fixed in `main`:** the fixture test's message said "twenty-nine" for a list of thirty. Cosmetic. **Known, left to its item:** the eleventh coin lands on the first (`shop.gd`, only when `rounds_per_session` is above 10); `M3-5` changes that code and fixes it.
- **Review:** each spec was read by a separate agent with the code open, `M1-4b` by building it. I checked the trial's log and two of its pictures, the claims I reconciled on (the asset list, the fixture count, the names in `M3-4`), and ran the suite after my edits.
- **Not checked, cannot be in the cloud:** nothing of M3 exists yet, so those four rest on reading, arithmetic and small probes. Whether outlines can be told apart on a tag at tablet size, and whether the yellow frame reads as "here", need the fixtures once built. In the `M1-4b` trial the tool's customer refactor and its unknown-name failure path were not built as written.
- **Specs ready for the Build run:** every open `[O]` item has one. Read against today's `main`: `M1-4b`, `M3-2`, `M3-3`, `M3-4`, `M3-5`, `M3-6`, `M3-7`, `M3-8`, `M3-12`. Not yet re-read: `M3-9`, `M3-10`, all of M4 and M5.
- **Failed:** nothing.
- **Bot:** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14` · bakery, toy_shop, pet_shop the same · `BOT ok theme=corner_shop seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23` · `PACK ok data=files themes=5 sprites=53/53 backgrounds=6/6 sfx=6/6 voice=0/89 config=yes`
- **Waiting on Brian:** nothing to decide. Still open: the repository secret `ANDROID_KEY_PASSWORD` before the first APK (M5-1c); freeze the ComfyUI style stem when he first runs it.
- **Progress:** 30 of 59 backlog items done.
- **Next:** Build run takes M1-4b, then the M2 checkpoint build (M2-7). Tomorrow's Design run reads the playtest notes, then re-reads `M3-9` and `M3-10` against `main`.


## 2026-12-24 — Build run

- **Items:** M1-4b (coin, shopkeeper, the bubble's outline and shadow), then M2-7 (the M2 checkpoint build). Both on `main`: badbec6, e1572f4. Builds on `playtest-builds` (57bba88). Suite 1044 → 1068 assertions, green.
- **Start state:** `main` green (1044), every `run/*` branch merged. `add_repo` was not offered; used the clone in the working directory, which has push access.
- **M1-4b, as the spec says:** `SpriteArt.coin_parts()`, `shopkeeper_parts()`, `main_color_of()`; `gen_sprites.sh --extras` (`_paint` takes size, fill and outline; `_paint_customer` shared with the customers); `coin.png` and `shopkeeper.png` redrawn with `--force` (both still had only the Phase 2 commit, so no painted art was overwritten); the bubble uses `Style.OUTLINE` and floats on one `SoftBlob` shadow (child 0); `_spawn_coin` fits a coin to `Style.COIN_PX`; `coin` row in `tools/assets.csv`; LICENSES, STYLE_GUIDE §3 and §5, DESIGN, README updated. Tests written first and seen red.
- **Calls:** 21 new assertions, not 22 (some of the spec's checks share one line; one extra, `main_color_of([])`). No earlier assertion edited.
- **Looked at:** `shop_mid_session`, `shop_full_till`, `shop_order`, `shop_attract`, `shop_bubble_pulse`, `shop_bubble_narrow`, `shop_bubble_wide` at 1920x1080 and 1280x800. Coins read as gold coins with a star, unlike the cookie or orange; the plate's small coin is the same coin; the shopkeeper waves with her hand clear of her hair and looks like no customer; the bubble's shadow is soft and below-right, clear of faces and shelf things. It is subtle on the pale wall but visible.
- **Placeholders:** no `game/assets/sprites/*.png` or `backgrounds/*.png` is a lettered placeholder any more. `sfx/*.wav` are still beeps.
- **M2-7:** `game/export_presets.cfg` (now tracked; dropped from `game/.gitignore`) has `Windows Desktop` and `Linux`, both with the data include filter and `test/*` excluded, and a new test holds every preset to that (M5-2b will add `Android` as the next preset). `PACK ok` first; exported with the 4.4.1 release templates; the exported Linux build run headless with no project gave the same `ASSETS` line as the project and `BOT ok theme=toy_shop seed=2 mode=tap_tap rounds=10/10`. The Windows build could not be started in the cloud. `docs/INSTALL.md` written (Windows, Linux; Android left to M5-2b).
- **Call:** `playtest-builds` did not exist; made it as an orphan branch holding only `m2/` (two zips, 62 MB, plus a README) and `docs/INSTALL.md`, so it carries no copy of the source. At about 62 MB per desktop checkpoint, the 300 MB repo limit allows roughly three more checkpoints plus the APKs M5-2b plans: Brian may want GitHub Releases instead (his call, as M5-2b says).
- **Found:** a test section that hits a script error stops there and the suite still says `0 failed` (seen when `_test_m14b` was red). Added as M3-14 `[O-free]` at the top of M3.
- **Bot (on `main`):** `BOT ok theme=fruit_stand seed=1 mode=drag rounds=10/10 wrong=3 actions=14 game_seconds=25.2 max_idle=1.6` · `BOT ok theme=fruit_stand seed=2 mode=tap_tap rounds=10/10 wrong=1 actions=23 game_seconds=31.3 max_idle=3.1` · bakery, toy_shop, pet_shop, corner_shop the same rounds, wrong tries and actions in both modes. Ten of ten finished. `PACK ok data=files themes=5 sprites=53/53 backgrounds=6/6 sfx=6/6 voice=0/89 config=yes`.
- **Failed:** nothing.
- **Waiting on Brian:** the M2 checkpoint is ready to try (`playtest-builds`, `m2/README.md` says what to watch). Still open: `ANDROID_KEY_PASSWORD` (M5-1c); freeze the ComfyUI style stem when he first runs it.
- **Progress:** 32 of 60 backlog items done.
- **Next:** Tomorrow's Design run reads the playtest notes, then re-reads `M3-9` and `M3-10` against `main`. Next Build run takes M3-2 (counting orders).
