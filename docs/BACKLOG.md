# Backlog

Roles: `[F]` Design run · `[O]` Build run, needs a spec in `docs/specs/<id>.md` · `[O-free]` Build run, no spec needed · `[BRIAN]` only Brian can do it.
Mark done as `- [x] ID ... (YYYY-MM-DD, commit)`. Work top to bottom inside the earliest open milestone. Rules: `docs/RUN_RULES.md`.

Already built before this backlog (Phases 1-3): input seam, the one-item serving loop, title/shop/closing screens, attract pause, parent exit, asset-swap seam, config knobs, 99 test assertions, CI.

## M0 — Foundations

- [x] M0-1 [F] Write `docs/ARCHITECTURE.md` from the code as it is, then the changes needed for what is coming: content as data, an activity interface, save data, and a view layer that could be 2D or 3D. (2026-12-11, 60de087)
- [x] M0-2 [F] Write `docs/LEARNING.md`: what a 4-5 year old can do, the skills ladder, how difficulty steps up and down, session pacing, and wording rules for spoken lines. (2026-12-11, 60de087)
- [x] M0-3 [O] Customers talk: device text-to-speech fallback inside `audio.gd` when no clip exists for a line; line texts in one table generated from `tools/voice_lines.csv`; rate from `voice_speed`; a different pitch per customer; a log of spoken lines for tests; silent and safe when the device has no voice. Spec: `docs/specs/M0-3.md`. (2026-12-11, f69a468)
- [x] M0-5 [O] Screenshot and fixture harness: `-- --screenshot=PATH --fixture=NAME` renders a named scene state to PNG and quits; works under `xvfb-run`. Spec: `docs/specs/M0-5.md`. (Moved ahead of M0-4 on 2026-12-11: the bubble is visual work and needs fixtures to be checked.) (2026-12-12, 73a9f93)
- [x] M0-10 [O-free] Bug: the start target on the title and the replay target on closing were never visible; the full-screen background was drawn over them, so a child saw only words. Found in the first M0-5 screenshots. (2026-12-12, 2e06421)
- [x] M0-4 [O] Order picture bubble over the customer showing what was asked for; tapping the customer repeats the order (spoken and bubble pulse). Spec: `docs/specs/M0-4.md`. Needs M0-3 and M0-5. (2026-12-13, 2f8fef8)
- [x] M0-8 [O] Bug: title and closing read `InputEvent` directly and `shop.gd` forwards raw events (hard boundary 3). One `InputHub` under `game/input/` owns events and provider flags and outlives scene changes, so a replay, a recording or the bot covers a whole session. Spec: `docs/specs/M0-8.md`. (2026-12-14, c290d69)
- [x] M0-9 [O] Bug: on a 16:10 tablet the stage leaves an empty band at the bottom and touches land up to 10% away from what is drawn (rendered at 1280x800 on 2026-12-11). Center the 16:9 stage, cover the screen with the background, normalize touches to the stage. Spec: `docs/specs/M0-9.md`. Needs M0-5 and M0-8. (2026-12-15, 59b428c)
- [x] M0-6 [O] Bot player: plays a whole session headless through synthetic pointers and prints one result line; `-- --bot`. Spec: `docs/specs/M0-6.md`. Needs M0-4, M0-5 and M0-8. (2026-12-16, dc7affb)
- [x] M0-7 [O-free] Add `docs/RUN_RULES.md`, `CLAUDE.md`, `docs/ARCHITECTURE.md`, `docs/LEARNING.md`, `docs/specs/` and the backlog to the README layout section; README test command points at `tools/run_tests.sh`. (2026-12-16, 68641bf)

## M1 — Art style choice

- [x] M1-1 [F] Art bake-off: build the same scene (counter, shelf of six items, one customer ordering with a bubble) as three fixtures: A cel-shaded 3D with ink outlines, B layered 2D / 2.5D, C flat vector. Add a few frames of motion for each (customer bounce, item pickup). Save to `docs/screenshots/art-bakeoff/`, write `docs/ART_STYLE.md` with honest trade-offs (look, effort per new item, tablet performance, fit with the slug-named PNG pipeline and Brian's ComfyUI art), and send all three to Brian with SendUserFile. (2026-12-12, 2b35187)
- [x] M1-2 [BRIAN] Pick a style (or a mix) and write it in `docs/PLAYTEST_NOTES.md` under "Decisions". The pictures and trade-offs are ready: `docs/ART_STYLE.md`. Until then new content uses simple vector sprites under the existing slugs. (2026-12-16, Brian chose B, layered 2D / 2.5D, with A's motion ideas)
- [x] M1-3 [F] Style guide for B with A's motion ideas (`docs/STYLE_GUIDE.md`: colour, line, light, shadows, proportions, layers, motion, asset sizes, the ComfyUI style words, now in `tools/comfy_batch.py`), the numbers as code (`Style`, `CarryPose`, tested), and specs to apply it: M1-4a, M1-4b, and a "Style" section in M2-4a, M2-4b and M2-5. (2026-12-19, 82175f9)
- [x] M1-4a [O] (M1-4 split on 2026-12-19, first half) Depth and motion in the shop with today's pictures: a soft shadow under every thing and the customer; a carried thing grows, leans into its travel and its shadow drops away; a warm pool of light replaces the green strip. Spec: `docs/specs/M1-4a.md`. Needs nothing more. (2026-12-19, 540ae58)
- [x] M1-4b [O] (second half) Coin and shopkeeper pictures, the bubble's outline and shadow. Spec: `docs/specs/M1-4b.md`. Items, backgrounds, boards, counter and customers are drawn in the chosen style by M2-4a, M2-4b and M2-5. (2026-12-24, badbec6)

## M2 — Content as data, more of everything

- [x] M2-1 [F] Specs for M2-2 to M2-6. (2026-12-13, c656db2)
- [x] M2-2 [O] Items, customers and themes move to data files; `ShopModel` reads them; `tools/assets.csv` and `tools/voice_lines.csv` stay in step. No behavior change; tests prove it. Spec: `docs/specs/M2-2.md`. (2026-12-17, f0fdd13)
- [x] M2-3 [O] Activity interface: a session is a sequence of activities; plain serving becomes the first one. Spec: `docs/specs/M2-3.md`. Needs M2-2, M0-4, M0-6, M0-8. (2026-12-18, 4569af3)
- [x] M2-4a [O] (M2-4 split on 2026-12-13, first half) Theme data for fruit stand, bakery, toy shop and pet shop, 10 items each (41 items in all); a drawn picture for every item, replacing the boxes with the item's name written on them; a different shop each session. Spec: `docs/specs/M2-4a.md`. Needs M2-2, M2-3. (2026-12-20, 9a07f50)
- [x] M2-4b [O] (second half) A start screen a child can use alone: one big picture button per shop, named aloud on touch; each shop's own wall, awning and shelf boards; no captioned placeholder backgrounds. Spec: `docs/specs/M2-4b.md`. Needs M2-4a, M0-8, M0-9. (2026-12-21, cd86a26)
- [x] M2-5 [O] Ten customers with their own look, voice pitch and small reactions. Spec: `docs/specs/M2-5.md`. Needs M2-2, M2-3, M2-4a. (2026-12-22, e8cac0e)
- [x] M2-6 [O] Help inside a turn, per `docs/LEARNING.md` §3: after a quiet spell the customer repeats the order, then the right item wiggles; after wrong tries the hint grows, the other items dim, and on the third only the right one is left. Never a visible timer. Spec: `docs/specs/M2-6.md`. Needs M2-3, M0-4, M0-6. (2026-12-23, c03c47e)
- [x] M2-8 [F] Bug: an exported build drew no pictures and played no sounds. `AssetLibrary` asked whether the PNG or WAV file exists, and a build packs only the imported form, so everything fell back to a placeholder while tests and bot stayed green. Fixed, with `tools/pack_check.sh` (in `tools/run_tests.sh`) as the guard. Found while speccing M5. (2026-12-21, 9356425)
- [x] M2-9 [F] Bug: a tap shorter than one frame was lost (the touch provider kept only its newest sample between two frames), so a quick tap on the start target or in tap-then-tap did nothing. Fixed: presses and lifts are queued. (2026-12-21, c518fa9)
- [x] M2-10 [F] Bug: after a right thing landed with the customer, the shelf bob pulled it straight back up to its shelf row, so for half a second it hung in the air inside the bubble's space. It now stays in the customer's hands until the shelf is refreshed. Found while reading M2-5 against `main`. (2026-12-22, bfc3479)
- [x] M2-11 [F] Bug: the touch that wakes the shop from the attract pause could pick a thing up. Only the first sample of that press was skipped, so a finger still resting on a shelf thing grabbed it (drag) or picked it up on lifting (tap-then-tap). The rest of the press is now skipped until she lifts. Found by the trial build of M2-6. (2026-12-23, bb33547)
- [x] M2-12 [O-free] Bug: from the eighth coin on, the row of coins covered the count on the counter, and the count carried a "¤" sign. The count now sits on a cream plate with a coin picture, and the row of ten ends before it. Asked for by Brian. (2026-12-23, 7b3c714)
- [x] M2-7 [O-free] Checkpoint build for M2: Windows and Linux presets (both with `include_filter="data/*.json,config.cfg"`, `exclude_filter="test/*"`, held by a test), `PACK ok` before exporting, the exported Linux build's `ASSETS` line the same as the project's and a bot session from it; zips, `docs/INSTALL.md` and a README on `playtest-builds` (`m2/`). (2026-12-24, e1572f4; builds 57bba88)

## M3 — Learning

**First tablet play (Brian, 2026-12-25).** The four items below come before the rest of M3, so that his child plays on a real tablet before more is built. They keep their M5 ids; for "earliest open milestone" they count as M3.

- [ ] M5-2a [O] (M5-2 split on 2026-12-21, first half) The game behaves like a tablet app: one renderer everywhere, either landscape way up, Back does nothing, Home silences the voice and sends a carried thing home, the screen may sleep after three quiet minutes, the device voice is looked for again and is always the same offline English one. All testable in the cloud. Spec: `docs/specs/M5-2a.md`. **Brought forward from M5 (Brian, 2026-12-25): build only the part its section 0 lists; the rest is M5-2c.** Needs M0-8.
- [ ] M5-1c [BRIAN] **Wanted now** (brought forward 2026-12-25). Before the first APK (M5-2b): in GitHub, repo `shopkeeper-game` → Settings → Secrets and variables → Actions → New repository secret, name `ANDROID_KEY_PASSWORD`, value a long random password (24+ characters; let a password manager make it, and keep it there). It protects the app's private signing key. If it is ever lost, new builds can no longer update her tablet without wiping her stickers. M5-2b builds and checks without it but publishes no APK until it exists.
- [ ] M5-2b [O] (second half) Android export preset, a small export plugin so the build may see the speech engine, an app icon, and a GitHub Actions workflow that builds an APK signed with the app's private key (Brian's password, M5-1c), checks it asks for no permission, and puts it on `playtest-builds` when asked. If the Gradle build will not go green, or pushing a workflow file is refused, the spec says what to ship instead (the second leaves a `[BRIAN]` item). Spec: `docs/specs/M5-2b.md`. **Brought forward from M5 (Brian, 2026-12-25); read its section "Built early" first.** Needs M5-2a.
- [ ] M3-16 [BRIAN] First tablet play, as soon as M5-2b has published an APK: install it (`docs/INSTALL.md`), let your child play one session, and write or dictate what happened (`docs/PLAYTEST_NOTES.md`, or tell Claude in chat). Later items are re-ordered by what she does, not by guesswork. Runs carry on with M3-3 onward meanwhile; they do not wait. The fuller check on the finished game is still M5-5.

- [x] M3-1a [F] (M3-1 split on 2026-12-14, first half) Specs for the orders and the ladder: M3-2, M3-3, M3-7, M3-8. (2026-12-14, fb07766)
- [x] M3-1b [F] (second half) Specs for the activities and the session: M3-4, M3-5, M3-6, M3-9, on the `Turn` / `"more"` / `skills.json` pieces of `docs/specs/M3-2.md` and the `ACTIVITY_OF` names in `docs/specs/M3-8.md`. Also M3-12, found on the way. (2026-12-15, d0fc1c2)
- [x] M3-15 [F] Bug: the shop closed over the last "Thank you!". The closing screen opened about a second after the last hand-over whatever was being said, and leaving the shop stops speech, so with a real voice the day's last line was cut short (`docs/LEARNING.md` §5 rule 8). The shop now waits until nothing is being said, 3 s at most. Found while reading M3-10 against `main`; cannot be heard in the cloud, so tested with a held line. (2026-12-25, b2acf30)
- [x] M3-14 [O-free] Bug: a test section that hits a script error stops there and the suite still ends `0 failed`, exit 0 (seen 2026-12-24: with `coin_parts()` missing, `_test_m14b` died on its first line and the run read `1044 passed, 0 failed`). Make the runner count a section that did not reach its end as a failure, or fail on any `SCRIPT ERROR` in `tools/run_tests.sh`, without changing any assertion. `tools/run_tests.sh` now keeps every step's output and is red on any `SCRIPT ERROR` or a suite with no summary line. (2026-12-25, cd57379)
- [x] M3-2 [O] Counting orders: "three bananas"; items counted aloud as they are handed over; the bubble shows the count as pictures. Spec: `docs/specs/M3-2.md`. Needs M2-3, M2-4a, M2-5, M2-6, M0-6. (2026-12-25, 2b35189)
- [ ] M3-3 [O] Attribute orders: color, shape, big/small ("the big blue ball"). Spec: `docs/specs/M3-3.md`. Needs M3-2, M2-4a.
- [ ] M3-13 [O-free] Bug: on a plain order the hint still tints the thing itself, so a hinted purple plum looks pink on the shelf while the bubble shows it purple (seen 2026-12-20). After M3-3: use M3-2's halo on plain `find` turns too and leave every sprite's colour alone; change the one assertion that expects the tint (`run_tests.gd`, the `shop_hint_strong` check) and refresh the shop fixtures' baselines, saying so in the run log. The other things under help then turn paler (white with less alpha), not darker, on plain turns too, as M3-3 does for turns that have a `Turn`. Needs M3-2, M3-3.
- [ ] M3-4 [O] Activity: restock by sorting (put each thing on its matching shelf). Also lays the frame the other activities use. Spec: `docs/specs/M3-4.md`. Needs M2-3, M2-4a, M2-5, M2-6, M3-2, M3-3, M0-6.
- [ ] M3-5 [O] Activity: coins in the till (the customer pays 1-5 coins worth 1; count them in). Spec: `docs/specs/M3-5.md`. Needs M3-4, M3-2.
- [ ] M3-6 [O] Activity: bagging (put each thing in the bag that shows its picture, its outline or its kind). Spec: `docs/specs/M3-6.md`. Needs M3-4.
- [ ] M3-12 [O] Activity: the shape box (post each wooden piece through the hole of its shape). Added 2026-12-15 as a gap against design section 3.4, which asks for four activities besides serving; the backlog had three. Spec: `docs/specs/M3-12.md`. Needs M3-4, M3-6, M3-3.
- [ ] M3-7 [O] Two-part requests ("an apple and a pear"). Spec: `docs/specs/M3-7.md`. Needs M3-2, M3-3.
- [ ] M3-8 [O] Gentle adaptive difficulty: steps up after a streak, down after two misses, ceiling set by the grown-up; replaces the fixed `hint_rounds` schedule while keeping the knob as an override. Spec: `docs/specs/M3-8.md`. Needs M3-2, M2-6, M0-6; does not wait for M3-3 to M3-7.
- [ ] M3-9 [O] Session mix: serving and activities interleaved to fit about five minutes; session length knob in minutes; one new activity per session; the plan follows her own pace. Spec: `docs/specs/M3-9.md`. Needs M3-4, M3-8, M0-6; uses whichever of M3-5, M3-6, M3-12 have landed.
- [ ] M3-10 [O] Keepsakes: a sticker for each finished shop day, which she puts on her sticker board herself; the day's coins pour into a jar; the closing screen loses its words and gains two spoken lines. Nothing can be lost. Spec: `docs/specs/M3-10.md`. Needs M3-8, M3-9, M2-4a, M2-4b, M2-6, M0-6.
- [ ] M3-11 [O-free] Checkpoint build for M3.

## M4 — Feel

- [x] M4-1 [F] Specs for M4-2 to M4-5 (M4-2 split in two), and the missing spec for M3-10. Read by a separate agent; sixteen defects fixed. (2026-12-20, d927739)
- [ ] M4-2a [O] (M4-2 split on 2026-12-20, first half) Squash, stretch and a little wind-up: things land softly, customers dip before a hop, coins plop, new things pop in; every pause and tween length gets a name in one file (`Pace`). Spec: `docs/specs/M4-2a.md`. Needs M1-4a, M2-5, M3-4.
- [ ] M4-2b [O] (second half) Opening and closing the shop: the shutter rolls up on "The shop is open!" with the shopkeeper waving, and down after the last customer. Spec: `docs/specs/M4-2b.md`. Needs M4-2a, M2-4b, M2-5, M3-9, M3-10.
- [ ] M4-3 [O] Real sound effects and music, original and made in code (a small synthesiser renders each from a recipe; OGG under the existing slugs), a rising note for each thing counted, music that drops under speech, volume knobs. Sends Brian a listening sheet. Spec: `docs/specs/M4-3.md`. Needs M4-2b, M3-10, M3-4, M3-5, M2-6.
- [ ] M4-4 [O] Grown-up corner: the corner hold opens a small panel instead of quitting: session length, sound, speech rate, difficulty ceiling, drag or tap, reset stickers, reset levels, quit. Choices are saved on the device. Spec: `docs/specs/M4-4.md`. Needs M3-8, M3-9, M3-10, M4-3.
- [ ] M4-5 [O] Speech polish: the thank-you names what she gave, a beat between lines and before a counted total, and a checker that holds every line to its frame. Spec: `docs/specs/M4-5.md`. Needs M3-2, M3-3, M3-5, M3-7, M2-5, M4-2a.
- [ ] M4-6 [O-free] Checkpoint build for M4.

## M5 — Android tablet

- [x] M5-1 [F] Spec the Android target: export preset, renderer, landscape lock, safe areas and system gesture edges, palm and second-finger handling, text-to-speech on Android, no network permission. Four specs (M5-2 split in two), read by a separate agent with the Godot Android sources: four blockers and seventeen more fixed. The renderer is OpenGL ("Compatibility"), not Vulkan "Mobile": see the run log. (2026-12-21, d02b42a)
- [ ] M5-2c [O] What M5-2a left out because the grown-up panel and the stickers did not exist yet: Back closes the panel, coming back with the panel open says nothing, and the matching tests (6 second half, 8 second half, and the panel rows of the table in section 2). Spec: `docs/specs/M5-2a.md` sections 0 and 2. Needs M5-2a, M4-4, M3-10.
- [ ] M5-3 [O] Tablet touch tuning: a resting thumb or palm gives way to her pointing finger without delivering anything, a carried thing survives a blip in contact, every target at least 15 mm on an 8-inch tablet and clear of the edges (checked over every fixture), the stage inside a camera hole or rounded corners. No drag smoothing, on purpose. Spec: `docs/specs/M5-3.md`. Needs M5-2a, M4-4, M3-10, M0-9.
- [ ] M5-4 [O] Performance pass for mid-range Android tablets: everything loaded before the shop opens, budgets on what the cloud can count (`tools/perf.sh`), ten sessions leaving nothing behind, and one line on the grown-up panel that tells Brian the real frame rate. Spec: `docs/specs/M5-4.md`. Needs M5-2a, M4-2a, M4-3, M4-4, M3-9, M0-6.
- [ ] M5-5 [BRIAN] Install the APK on a tablet (`docs/INSTALL.md`, written by M5-2b), play a session with your child, write what happened in `docs/PLAYTEST_NOTES.md`: the tablet's make, size and Android version, the checks in `docs/INSTALL.md`, and the line at the bottom of the grown-up corner.

## M6 — v1.0

- [ ] M6-1 [F] Check every point of section 3 of the design against `main`; open items for any gap.
- [ ] M6-2 [O-free] Final checkpoint build, `docs/INSTALL.md`, README, `docs/DESIGN.md` and `docs/PLAYTEST.md` brought up to date.
- [ ] M6-3 [F] Stop condition in `docs/RUN_RULES.md`.

## After v1.0 (not scheduled)

- Camera / motion play through a pose provider on the input seam, in the style of Nex Playground.
- iPad build.
- Kokoro voice clips and ComfyUI art from Brian's Mac for the new lines and items.
- Public release, so other families can install it (Brian, 2026-12-21; one family per tablet, no per-child profiles): the private signing key is already in place from M5-2b; what is left is a way to get it (GitHub Releases and/or Google Play, which needs a privacy policy and its families rules for young children's apps). The app ID `io.github.bjharbison.shopkeeper` stays.
