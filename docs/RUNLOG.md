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
