# Shopkeeper — v1 Design Spec

This is the self-contained spec later phases build against. Phase 1 (this repo)
ships the scaffold and the input seam only; the game loop is Phase 2.

## What it is

Shopkeeper is a touch game for a 4-year-old. She runs a little shop: a customer
walks up, asks for something, she drags the item off the shelf and hands it over.
That is the whole loop, repeated with different customers and items for about a
five-minute session. v1 is built and played on a touchscreen laptop; an Android
tablet build (a debug APK signed with the app's own key, asking for no
permission) is made and checked by GitHub Actions on every change to `main`
(`docs/INSTALL.md`, "Android tablet").

There are four shops (fruit stand, bakery, toy shop, pet shop) with ten things
each (`game/data/themes.json`). The start screen shows one big picture button
per shop, three of its things on a card in its colour; she touches one, a voice
names it ("The bakery!") and that shop opens. There is no wrong choice. Each
shop has its own wall, striped awning and shelf boards. Knob `theme`: `choose`
(the buttons), one shop's id (only its button), or `any` (one start button and a
different shop each session). The first corner shop is kept, unlisted, as the
fallback.

Half way through the shop day a delivery crate arrives (the restock, M3-4;
knob `activities`). The shopkeeper says "Let's put these away." Two open
shelves stand across the top, each with a picture tag of what belongs there
(at level 1, things of one kind, say fruit, and things of another). One thing
at a time pops out of the crate; she carries it to its shelf, where it stays.
A wrong shelf gets the giggle and the thing's name, the right shelf's frame
comes on, and after three wrong tries the other shelf steps back. After four
things: confetti and "All put away!", then customers come again. Nothing is
counted against her and no coins change hands. Later levels (once M3-8 steps
levels) sort by colour, by big and small, and onto three shelves.

## Rules for a 4-year-old

Drag-and-drop, large hit boxes, voice prompts instead of on-screen text (she
can't read). Every order is spoken and shown: a speech bubble over the customer
holds a picture of what was asked for, so the game works with the sound off.
Tapping the customer (anywhere on the left strip, with empty hands) repeats the
order: she says it again, the bubble pulses, she hops. A wrong item also pulses
the bubble, to send the eye back to the picture. The strip has no coloured band:
a warm pool of light behind the customer says "bring it here" and brightens as a
carried thing comes near. Things stand on soft shadows; a picked-up thing grows a
little, leans into its travel and its shadow drops away (style B with A's motion,
`docs/STYLE_GUIDE.md`). No fail state: a wrong item just makes the customer giggle and ask
again, and the help grows one step each time: the right item glows softly, then
strongly with a wiggle while the others dim, and on the third try the others
step back so only the right one is left. If she is quiet, the customer asks
again after `idle_repeat_seconds` and the right item wiggles after twice that
(`docs/specs/M2-6.md`). No timer, no score that goes down. Every
difficulty knob — hit-box size, round count, items on shelf, voice speed — lives
in `config.cfg`, never in code.

On a tablet, Back does nothing (it never quits and never makes a sound), and Home
stops the voice and sends a carried thing back to its shelf, never delivering
it; coming back, the shop is where she left it and the customer asks once more.
Nothing moves while the game is away. The screen may sleep after three quiet
minutes (`screen_awake_seconds`); a touch brings the game back
(`docs/specs/M5-2a.md`).

## Architecture: one seam

The only code that knows about hardware is the input layer. Everything above the
`InputProvider` interface is plain game logic that runs identically on the
laptop, a tablet, or a TV.

A provider emits a stream of `Pointer` samples: `t` (seconds), `x`/`y`
(normalized 0..1, never pixels), `down` (pressed), `present` (anyone there, for a
future attract loop). Three providers, swapped by a project setting or a
`--provider` CLI arg:

- `TouchProvider` — finger/mouse now. Every press and lift reaches the game,
  even a tap shorter than one frame. First finger wins: once a finger is down it
  owns the pointer; a second touch is ignored until it lifts.
- `ReplayProvider` — plays a recorded JSONL file deterministically, for tests and
  tuning without a child in the loop.
- A future UDP pose provider — a separate Python process sends normalized body
  keypoints for a v3 camera console. The seam already allows it; it is not built.

`Recorder` wraps any provider and writes each `Pointer` as one JSONL line to
local `user://` storage.

`InputHub` (`game/input/input_hub.gd`) is the one node that receives
`InputEvent` and holds the active provider. It is a child of the tree root, so
it outlives scene changes: title, shop and closing each call `drain()` once a
frame and read `last()` and `pressed_this_frame()`. A replay, a recording or the
bot therefore covers a whole session. Title and closing act only on a fresh
press; a finger still down from the previous screen does nothing until it lifts.

## Technology

Engine is Godot 4 with GDScript for the game, drawn everywhere (desktop, tablet,
cloud screenshots) by the OpenGL "Compatibility" renderer (`gl_compatibility`).
Landscape, either way up. Python is reserved for the asset
pipeline and the future pose tracker. Art is pre-rendered PNGs (placeholder
shapes until Brian's Mac ComfyUI pipeline replaces them wholesale). Voice lines
are pre-rendered audio, one voice per character.

## Privacy

No network permission, no accounts, no analytics, no recording unless explicitly
asked. On a future camera console, frames are processed in RAM and discarded.

## Asset naming contract

Every sprite, background, voice line and SFX is loaded **by slug** through
`scripts/assets.gd` (`AssetLibrary`). Nothing in the view code hard-codes a path.
This is the asset-swap seam: the Phase 2 placeholders and the Phase 3 real art
share the same slug names, so Brian's Mac pipeline (see "Asset pipeline") drops
real files in under these names and the game uses them with **zero code change**.
The tool manifests (`tools/assets.csv`, `tools/voice_lines.csv`) generate exactly
these names.

| Folder (`game/assets/…`) | Slug / filename | What it is |
| --- | --- | --- |
| `sprites/` | `item_<id>.png` | a shop item; `<id>` is an id in `game/data/items.json` (41 today; drawn by `tools/gen_sprites.sh`, and a painted file of the same name replaces a drawing) |
| `sprites/` | `item_<id>_<color>.png` | a thing that comes in colours (`colors` in `items.json`), in a colour other than its own; drawn by `tools/gen_sprites.sh --variants` (M3-3) |
| `sprites/` | `shape_<shape>.png` | a flat wooden shape piece, one of `circle square triangle star heart rectangle`; drawn by `tools/gen_sprites.sh --shapes` (M3-3) |
| `sprites/` | `customer_<n>.png` | a customer, `<n>` = an id in `game/data/customers.json` (1..10; drawn by `tools/gen_sprites.sh --customers`); the file is the customer's `slug` |
| `sprites/` | `shopkeeper.png` | her avatar (used for the attract-mode wave); drawn by `tools/gen_sprites.sh --extras`; a painted file of the same name replaces a drawing |
| `sprites/` | `coin.png` | the coin on the counter and on the till plate; drawn by `tools/gen_sprites.sh --extras`; a painted file of the same name replaces a drawing |
| `backgrounds/` | `shop.png` | shop interior (title, and the corner shop) |
| `backgrounds/` | `shop_<theme id>.png` | that shop's interior; missing → `shop.png` → flat fill. Wall, awning and floor only: the shelf boards and counter are drawn by the game, because they move with the knobs |
| `backgrounds/` | `shop_sunset.png` | sunset interior (closing screen) |
| `sprites/` | `theme_<theme id>.png` | optional picture for that shop's button on the start screen; missing → three of its things drawn on a card |
| `voice/` | `theme_<theme id>.ogg` | the shop's name, said when she touches its button ("The bakery!") |
| `voice/` | `title_pick.ogg` | the start screen's invitation ("Let's open a shop!") |
| `voice/` | `order_<id>.ogg` | the customer asking for `item_<id>` |
| `voice/` | `oops_<id>.ogg` | the customer naming `item_<id>` when it was handed over by mistake ("Hee hee, that's a teddy!") |
| `voice/` | `thanks.ogg` | the thank-you after a correct delivery |
| `voice/` | `order_<id>_x<n>.ogg` | a counting order, n = 1..10, for each thing in a shop's `count_items` ("Can I have three apples, please?"; M3-2) |
| `voice/` | `count_<k>.ogg` | the customer counting a thing handed over, k = 1..10 ("One...", "Two...") |
| `voice/` | `counted_<id>_x<n>.ogg` | the last one of a counting order ("Three! Three apples!") |
| `voice/` | `order_<id>_<color>.ogg` / `oops_<id>_<color>.ogg` | a colour order and its naming line, every colour of a thing that comes in colours ("Can I have the red balloon, please?", "Hee hee, that's the blue balloon!"; M3-3) |
| `voice/` | `order_<id>_big` / `_small`, `oops_<id>_big` / `_small` | a size order for each thing in a shop's `size_items` ("Can I have the big teddy, please?") |
| `voice/` | `order_shape_<shape>.ogg` / `oops_shape_<shape>.ogg` | a shape order ("Can I have a star, please?") and its naming line ("Hee hee, that's a square!") |
| `sprites/` | `bin_shelf.png` / `crate.png` | an activity's open shelf box and the delivery crate (512 px; `tools/gen_sprites.sh --props`; M3-4) |
| `sprites/` | `card_<activity>.png` | the picture in the bubble when that activity begins (`card_restock`: a crate with an arrow up to a shelf) |
| `sprites/` | `swatch_<color>.png` | a paint splat of one of the ten learning colours, the tag of a colour shelf |
| `voice/` | `activity_restock.ogg` / `done_restock.ogg` | the shopkeeper starting and ending the restock ("Let's put these away.", "All put away!") |
| `sfx/` | `pop` / `boing` / `cheer` / `giggle` / `coin` / `till` | event sounds |

Resolution rules (`AssetLibrary`):

- **Format priority.** Audio tries `.ogg` first, then `.wav`. Real assets ship as
  OGG (Kokoro voice, CC0 SFX); the Phase 2 placeholders are WAV. So a real
  `pop.ogg` dropped next to `pop.wav` wins automatically. Sprites/backgrounds are
  `.png`.
- **Found by file or by import.** A slug counts as present when its file is on
  disk or when Godot knows it in imported form. An exported build has only the
  second, so both are asked (`AssetLibrary.is_there`; `tools/pack_check.sh`
  proves a packed build finds everything the project finds).
- **Fallback, never a crash.** A missing sprite slug yields an empty
  `PlaceholderTexture2D` (the view still lays out); a missing background yields a
  flat fill; a missing SFX slug is simply silent. Present files are always
  used in preference.
- **A missing voice clip is spoken by the device.** Every voice slug has its
  words in `game/data/lines.json` (generated from `tools/voice_lines.csv` by
  `tools/gen_lines.sh`). When no clip exists, `ShopAudio` has the device's
  built-in speech say those words (rate `voice_speed`, one pitch per customer);
  with no voice on the device, or `tts="off"`, the line is silent. Clips play
  at their natural speed and pitch. Lines queue: one at a time, never cut off.
- **Per-customer voice (optional).** `order_<id>_c<n>.ogg` / `thanks_c<n>.ogg`
  (and `oops_<id>_c<n>.ogg`; customer `n` = 1..10) are preferred over the shared line when present — this is
  how "one voice per character" and name-baked lines ("thanks, Rose!") ship with
  no code change.

After dropping new files into `game/assets/`, open the project in the Godot
editor once so it (re)imports them; the next launch picks them up.
