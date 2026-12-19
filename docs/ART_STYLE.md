# Art style: three options to choose from

**Decided 2026-12-16: B, layered 2D / 2.5D, with A's motion ideas.** The style guide is `docs/STYLE_GUIDE.md`. The rest of this page is the comparison as Brian saw it.

Written by the Design run on 2026-12-12 (backlog M1-1). **The choice is Brian's** (M1-2). Write it in `docs/PLAYTEST_NOTES.md` under "Decisions": one letter is enough, and a mix is fine ("B, but with C's bubble"). Until then nothing in the playable game changes and new content keeps using simple sprites under the existing slugs.

## The pictures

All in `docs/screenshots/art-bakeoff/`. Start with `all_three.png`.

| Style | Still | Motion (8 frames) | Motion (animated) |
| --- | --- | --- | --- |
| **A** cel-shaded 3D, ink outlines | `A_cel_shaded_3d.png` | `A_cel_shaded_3d_motion.png` | `A_cel_shaded_3d_motion.gif` |
| **B** layered 2D / 2.5D | `B_layered_2d.png` | `B_layered_2d_motion.png` | `B_layered_2d_motion.gif` |
| **C** flat vector | `C_flat_vector.png` | `C_flat_vector_motion.png` | `C_flat_vector_motion.gif` |

Each shows the same moment: the shelf with six things (apple, bread, teddy, balloon, flower, fish), the counter and till, and customer 1 asking for the apple with the picture bubble from `docs/specs/M0-4.md`. The motion frames are the customer's hop while asking (squash, stretch, land) and the apple being picked up, carried and handed over.

## How to read them fairly

- **Same scene, same shapes.** One description (`bakeoff_data.gd`) feeds all three, and B and C are painted from the very same outlines (`bakeoff_art.gd`). Tests check that every style puts the six things exactly where the game's touch targets are. What differs is the treatment only.
- **Everything is drawn by code, by a run, in one morning.** No painted art, no modelled meshes. This matters differently per style: C is close to what it would finally look like; B is a stand-in for painted sprites and would look richer with your ComfyUI art; A is built from balls, capsules and boxes and would need real models to look finished.
- **The renderer is the cloud's software one.** Composition, readability and target sizes can be judged. Final lighting and frame rate cannot. Nothing here was run on a tablet.
- These fixtures are dev-only (`game/scripts/dev/bakeoff/`, `game/scenes/bakeoff.tscn`). Re-render with `bash tools/bakeoff.sh OUT_DIR [1920x1080|1280x800]`. On your own machine `godot --path game res://scenes/bakeoff.tscn -- --style=a` (or `b`, `c`) opens one in a window.

## The options

### A. Cel-shaded 3D

The shop is a real small room seen by a fixed camera. A two-tone toon shader and a black ink hull around every solid give the hand-drawn look.

- **Look.** The most toy-like and the most alive in motion: things turn, the counter has a real top, a carried apple really comes toward her. It also has the hardest edges and the most black on screen. Simple solids read as "plastic toys"; anything more (a real teddy, ten different customers) needs modelling.
- **Effort per new thing.** Highest. Every item and customer is a 3D model, not a picture. In the bake-off each took 3 to 13 hand-placed solids and came out cruder than the 2D drawing of the same thing. v1.0 needs about 40 items and 10 customers. Runs cannot reach a modelling tool; they can only compose solids in code or use CC0 packs (Kenney, KayKit), whose look would then set the style.
- **Tablet.** The heaviest of the three: every solid is drawn twice (colour and ink hull), about 130 small meshes in this one scene, plus lights. It should be fine on a mid-range tablet with the Mobile renderer, but it is the only option where that is a real question, and it was not measured.
- **Fit with the slug pipeline and ComfyUI.** Poor. `item_<id>.png` stops being the thing on the shelf. It would need a second contract, `models/item_<id>.glb`, with the PNG kept only as the bubble picture and as a fallback. ComfyUI paintings could not become shelf items; they could still be bubble pictures and backgrounds. "Drop a file in and it appears" would hold for voice, and only half hold for art.
- **Touch targets.** Unchanged. The camera maths places each thing on its 0..1 slot, and a test proves it.
- **Risk.** Highest. Biggest change to the code (the view becomes 3D), biggest content cost, and the look depends on models nobody has made yet.

### B. Layered 2D / 2.5D

Flat sprites arranged in depth: wall, shelf cabinet, boards with a visible top, counter in front, each with soft shadows. Things have painted shading, a warm outline and a highlight; a lifted item throws its shadow further away.

- **Look.** The warmest and most storybook of the three, and the one with the most depth without being 3D. It is also the busiest: more gradients and shadows on screen. The background has to stay calm so the one thing to do stands out (the bake-off uses a pool of light behind the customer for that).
- **Effort per new thing.** Medium. One PNG per item and per customer, same as today. Code-drawn sprites take a little longer than flat ones because shading has to look right; ComfyUI sprites cost you a prompt each and a background removal, which your tools already do.
- **Tablet.** Light. Textured quads and a few soft-shadow textures.
- **Fit with the slug pipeline and ComfyUI.** Best. This is the style the pipeline was built for: painted `item_<id>.png`, `customer_<n>.png`, `shop.png` drop in by name and the look gets better, not different. The one thing to manage is consistency between run-made sprites and ComfyUI ones; the style guide (M1-3) would fix the outline colour, light direction and palette, and give the ComfyUI style words.
- **Touch targets.** Unchanged.
- **Risk.** Low to medium. The risk is mismatch: half the items painted by ComfyUI and half drawn by code can look like two games unless the guide is followed.

### C. Flat vector

Solid colour shapes, no outlines, no shading. Drawn in code or as SVG, then baked to the same PNG slugs.

- **Look.** The cleanest and calmest, and the easiest for a young child to read at a glance: each thing is one or two strong colours on a quiet background. It is also the plainest. Less charm in a still picture; it relies on animation and sound for delight.
- **Effort per new thing.** Lowest. A new item is a handful of shapes, and runs can make all 40 items and 10 customers themselves at even quality. Colours stay unarguable, which the color and sorting activities need (`docs/LEARNING.md`).
- **Tablet.** Lightest.
- **Fit with the slug pipeline and ComfyUI.** Fits the contract exactly (PNG by slug), but painted ComfyUI art dropped next to flat shapes would clash. Choosing C means either the runs draw everything, or ComfyUI is prompted for a flat sticker look.
- **Touch targets.** Unchanged.
- **Risk.** Lowest.

## Side by side

| | A cel 3D | B layered 2D | C flat vector |
| --- | --- | --- | --- |
| Charm in a still | high, if modelled well | high | medium |
| Clear to a 4-5 year old | good; ink lines add noise | good; needs a calm background | best |
| Feels alive in motion | best | good | good |
| Work per new item | a 3D model | one painted PNG | one simple PNG |
| Runs can make all v1.0 content alone | doubtful | yes, at stand-in quality | yes |
| ComfyUI art drops in by file name | bubbles and backgrounds only | yes, and it is the point | only if prompted flat |
| Kokoro voice drops in by file name | yes | yes | yes |
| Asset contract | new `.glb` contract beside the PNGs | unchanged | unchanged |
| Code change to apply it | large (3D view) | small | smallest |
| Tablet cost | highest, unmeasured | low | lowest |

## Mixes that would work

- **B's world with C's bubble.** Painted shop and items, but the order bubble stays a flat, plain picture so the request is as clear as possible.
- **C now, B later.** Ship v1.0 flat (runs make everything), with B's layout of layers already in place, so your ComfyUI sprites and backgrounds can replace them file by file after v1.0.
- **B with A's motion ideas.** Stay 2D, but borrow what made A feel alive: a carried item grows a little and its shadow drops away, things tilt as they move.

A mix of A with B or C for shelf items is not sensible: 3D solids next to flat pictures look like a mistake.

## What happens after the choice

M1-3 (Design run) writes the style guide for the chosen option: palette, outline, proportions, animation rules, asset sizes, the ComfyUI style words for `tools/comfy_batch.py`, and, only if A is chosen, the `.glb` contract. M1-4 (Build run) then redraws the shop, the customers and the eight current items. Runs do not wait: M0 and M2 work carries on with the current sprites in the meantime.

## What the bake-off proved about the code

- A view can be swapped without touching rules: the three fixtures share data and poses, and differ only in a draw script (`docs/ARCHITECTURE.md` §2.5).
- A 3D view can honour 0..1 touch targets: `cel_camera.gd` maps stage positions into the room and back, and on a 16:10 tablet it shows more room above and below instead of cropping the sides.
- The 2D fixtures centre the 16:9 stage and let the background run past it, which is the M0-9 plan; rendered at 1280x800 with no empty band.
- Cast shadows were tried in A and dropped: on a shelf they smear down the back panel onto the wall. Flat blob shadows read better.
- Smooth edges in the pictures come from rendering at twice the size and scaling down. In the game, PNG sprites are already smooth; shapes drawn live would need the same care.
