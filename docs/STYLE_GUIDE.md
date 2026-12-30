# Style guide: layered 2D with a little life in it

Written by the Design run on 2026-12-19 (backlog M1-3). Brian chose **style B, layered 2D / 2.5D, with A's motion ideas** on 2026-12-16 (`docs/PLAYTEST_NOTES.md`, "Decisions"). This guide turns that choice into numbers so that art drawn by a run, art painted by Brian's ComfyUI and the live scene look like one game.

The reference picture is `docs/screenshots/art-bakeoff/B_layered_2d.png`. When this guide and that picture disagree, the guide wins; when the guide is silent, copy the picture.

The numbers live in `game/scripts/style.gd` (`Style`). Code reads them from there and never repeats them. Change a number in both places or in neither.

## 1. The look in five lines

1. A warm storybook shop built from flat layers: wall, shelf, things, customer, counter. Depth comes from overlap and soft shadows, never from perspective tricks.
2. Chunky rounded shapes with one clear silhouette each. A thing should be nameable from its outline alone.
3. A warm dark-brown outline around every thing. Never black.
4. Soft shading from one light in the upper left, and one small white glint on round things.
5. The background stays calm so the one thing to do stands out. The things on the shelf are the most colourful objects on screen.

## 2. Colour

### The ten learning colours (`Palette`, `docs/specs/M2-4a.md`)

These are the only colours ever named aloud. A thing whose data says `color: "red"` is filled with exactly this red, and a test checks it.

| name | hex | | name | hex |
| --- | --- | --- | --- | --- |
| red | `#E5342F` | | purple | `#8E56C2` |
| blue | `#3885F2` | | pink | `#F58FB0` |
| yellow | `#F7CE3A` | | brown | `#A8703F` |
| green | `#4DAF4A` | | black | `#2A2224` |
| orange | `#F58A1F` | | white | `#F7F3EA` |

### The world (everything that is not a thing to pick up)

| what | colour | note |
| --- | --- | --- |
| outline | `#5C3829` | `Style.OUTLINE` |
| shadow | `#331A1F` at 55% in the middle, fading to nothing | `Style.SHADOW` |
| wall | the shop's theme colour mixed 72% toward white, a shade darker toward the floor | `docs/specs/M2-4b.md` |
| wood, lit / in shade | `#F2C280` / `#A66B3D` | shelf boards, counter top, floor |
| counter front | `#C76642` to `#94452F`, top to bottom | the nearest layer, the darkest large area |
| bubble | `#FFFFFF` at 97%, outline `#5C3829` 6 px | the plainest thing on screen, on purpose |
| pool of light | `#FFF7D9` at 55% in the middle, fading out | behind the customer: "bring it here" |

### Rules

- **Things beat the room.** Shelf things use full-strength colour. Walls, wood and floor are paler or browner than any thing. If a thing is hard to see against the wall, change the wall.
- **No large area of pure black or pure white.** "Black" and "white" things use the palette's soft black and cream.
- **Colour is never the only difference** between two things on one shelf (`docs/LEARNING.md` §2), **except on a colour turn, where the same thing stands in several colours and the colour is what is asked for; even there, red and green are never together** (M3-3).
- **A named colour covers most of the thing.** Leaves, stems, eyes and glints are small.
- At most four hues in one thing, counting its main colour.

## 3. Line

- Outline colour `Style.OUTLINE`. Width: 10 px outside the shape in a 512 px drawing (`Style.OUTLINE_PX_AT_512`), which is 5 px in the saved 256 px sprite and about 3.5 px on screen.
- Every solid part has the outline. Small inner details (eyes, mouth, cheeks, bread scores, seeds, the glint) have none.
- Round joins and round ends. No sharp spikes thinner than the outline; a kite's point or a star's tip is rounded off.
- Furniture (shelf frame, counter top) uses a thinner outline, 4 to 5 px on screen, so it sits behind the things.
- The coin is saved at 96 px, so its outline is drawn 18 px wide at 512 to come out about 3.5 px on screen like its neighbours.

## 4. Light and shading

- One light, upper left. Every filled shape runs from `Style.lit(colour)` at its top left to `Style.shaded(colour)` at its bottom right: 30% toward warm cream, 34% toward plum. Shade is never grey and never black.
- One glint on a thing's biggest round part: a small white tilted oval at 30% across and 24% down, 42% opaque. Flat or matte things (bread crust yes, yarn no, a wooden block no) may go without.
- No painted shadow inside a sprite. Shadows are drawn by the scene (next section), so the same sprite works on a shelf, in a hand and in the bubble.

## 5. Shadows

One soft round blob, stretched flat. All sizes are fractions of the thing's drawn height (`Style.SHADOW_*`).

| | middle of the shadow, from the thing's middle | half-size | strength |
| --- | --- | --- | --- |
| standing on a board | 0.51 below | 0.83 wide, 0.12 tall | 0.9 |
| being carried | 0.68 below and 0.08 to the right | 0.98 wide, 0.20 tall | 0.55 |
| customer, feet on the floor | at the feet, 6 px lower | 0.38 wide, 0.07 tall (of the customer's height) | 0.9 |
| customer, mid-hop | same place | shrinks by the hop height / 160 px | 0.9 |

- The shadow of a thing on the shelf stays still while the thing bobs. That small gap is what makes it look light.
- The bubble floats on one blob: its middle 10 px right and 28 px below the bubble's middle, 60 px wider and 50 px taller than the body on each side, full strength.
- Things in the bubble have no shadow: the bubble is a picture of a thing, not a thing.
- No cast shadows, no real lights. Blobs only (the bake-off tried cast shadows and they smeared).

## 6. Proportions

### Things

- Drawn in a square, filling 86% of it (`Style.ITEM_FILL`), centred, at least 1.5 of the 2 units on the longer side.
- The most familiar view: fruit from the side with its stem, a car from the side, a cookie from the top.
- Fat and friendly: no part thinner than twice the outline except strings and stalks.
- Animals that are things (fish, bird, turtle) have a dot eye and a small smile. Food and toys have no face.

### Customers and the shopkeeper

- 2.4 units tall with the feet on the ground line; the head is about a third of the height. Front view, standing, both feet down.
- Dot eyes, a small curved smile, round cheeks. Mouth closed, or open and round when delighted. Never teeth, claws, frowns or angry brows.
- One strong clothing colour each, so ten customers can be told apart across the room.
- The shopkeeper is a girl in an apron, waving; she appears only on the attract pause.

## 7. Layers

Back to front. Lower rows never draw over higher ones.

| layer | what | drawn by |
| --- | --- | --- |
| 0 | background picture: wall, skirting, floor, awning | `backgrounds/shop_<theme>.png` |
| 1 | pool of light behind the customer | scene |
| 2 | shelf boards, each with a lit top face and a darker front edge | `ShelfBoards` (M2-4b) |
| 2b | an activity's places and the crate: above the shelf boards and the pool of light, below the shadows of shelf things (M3-4) | `BinView`, scene |
| 3 | shadows of shelf things | scene |
| 3b | the hint's halo, on turns that have a `Turn` (counting and later orders): a soft yellow blob behind the right thing, `Style.HINT_HALO`, alpha `HINT_HALO_SOFT` / `HINT_HALO_STRONG`, `HINT_HALO_SIZE` × the thing's height; the thing itself is never tinted there (M3-2) | scene |
| 4 | shelf things | sprites |
| 5 | customer's shadow, then the customer | scene, sprite |
| 6 | till and coins. (The counter itself is drawn by `ShelfBoards` in layer 2, under the shelf things, and a customer stands above it; M4-2b clips the shopkeeper at the counter's back edge for that reason. Noted 2026-12-27; no code changed.) | scene |
| 7 | order bubble | `OrderBubble` |
| 8 | the carried thing's shadow, then the carried thing | scene |
| 9 | confetti; the attract dim and the shopkeeper | scene |

The shelf boards are drawn by the scene, not painted into the background, because the shelf moves when a grown-up changes `items_on_shelf`. A ComfyUI background should therefore show an empty wall where the shelf goes.

## 8. Motion

A's motion ideas, kept gentle. The rule for all of it: **movement answers her, it never competes for her.** Only the thing she is touching, and the customer, move a lot.

| moment | what moves | how | how long |
| --- | --- | --- | --- |
| pick up | the thing | grows to 1.18 (`Style.CARRY_SCALE`); its shadow drops away, spreads and fades | most of it in 0.1 s |
| carry | the thing | leans into its travel, at most 10° (`Style.TILT_MAX_DEG`); upright again when it slows | follows the hand within about 0.12 s |
| let go on nothing, or a wrong thing | the thing | floats home, settles upright, shadow returns | 0.4 s |
| hand over | the thing | shrinks into the customer's hands, shadow fades | 0.35 s |
| asking, or tapped | the customer | squash, hop 24 px, land; the shadow shrinks under the hop | 0.3 s |
| the right thing arrives | the customer | their own happy move: hop, bounce, sway, wiggle, spin or stretch; the shadow stays on the floor | 0.6 s |
| after it | the customer | slides out to the left and fades; the next one slides in | 0.3 s, then 0.35 s |
| a wrong thing | the customer | a small giggle shake, under 3° each way | 0.4 s |
| quiet for `idle_repeat_seconds` | the customer | the asking hop | 0.3 s |
| help: quiet for twice that, or two wrong tries | the right thing | rocks 7° each way, three times a second | until she touches it or the turn ends |
| help: three wrong tries | the other things | shrink to 0.6, fade and rise 30 px; their shadows fade with them | 0.3 s |
| waiting on the shelf | each thing | bobs 6 px, each a little out of step | slow, always |
| one of several arrives | the thing, then its picture in the bubble | shrinks into the customer's hands and is gone; the picture turns full and bounces | 0.35 s, then 0.2 s |
| a pile appears, or a place is filled again | the thing | pops in from 0.6 | 0.18 s |

`CarryPose` (`game/scripts/carry_pose.gd`) owns pick up, carry and release. It is tuned for a four-year-old's hand and tested for it: a trembling finger does not rock the thing, a slow drift does not tilt it, a jump across the stage (tap-tap) cannot swing it past the cap, and it behaves the same at any frame rate.

Limits:

- Nothing flashes or strobes. Nothing moves faster than a hand could.
- Nothing on screen moves for more than half a second unless she caused it, except the shelf bob, the attract wave and the help wiggle on the one right thing.
- Ease in and out. No linear slides, no hard stops.
- A lean tells her "this is moving", never "this is wrong". Wrong answers get the same float home as a miss.

## 9. Asset sizes

| slug | size | background | notes |
| --- | --- | --- | --- |
| `sprites/item_<id>.png` | 256 x 256 | transparent | drawn 180 px tall on the shelf, 210 px in the bubble |
| `sprites/customer_<n>.png`, `sprites/shopkeeper.png` | 300 x 420 | transparent | feet 10 px above the bottom edge, centred; drawn 360 px tall (shopkeeper 520) |
| `sprites/coin.png` | 96 x 96 | transparent | |
| `sprites/till.png`, `sprites/tray.png` | as `docs/specs/M3-5.md` says | transparent | drawn with M3-5 |
| `backgrounds/shop_<theme>.png`, `shop.png`, `shop_sunset.png` | 1920 x 1080 | opaque | no shelf, no counter, no people, no words |

Larger files are fine as long as the shape of the picture is the same: the game scales by height. Keep any one sprite under 300 KB.

## 10. ComfyUI art (Brian's Mac)

The style words below are in `tools/comfy_batch.py` (`STYLE_STEM`, `NEGATIVE`). They are a starting point written without seeing a single render: after the style-anchor pass, freeze whatever stem actually gives this look and write it back here.

**Stem:** children's storybook illustration, soft painterly 2D cartoon, chunky rounded shapes, thick warm dark brown outline, smooth gradient shading lit from the upper left, one small white highlight, bright warm colours, friendly and cute, single subject, centered, plain flat pale background, no ground shadow

**Negative:** photo, realistic, 3d render, black outline, text, letters, logo, watermark, extra limbs, teeth, scary, blurry, drop shadow, cluttered background, multiple objects

Before a painted file replaces a drawn one, check it against the drawn one side by side:

1. Background removed, nothing cut off, the thing fills about 86% of the square.
2. Light from the upper left. Flip the picture if it is lit from the right.
3. Outline brown, not black, and about as heavy as its neighbours' on the shelf.
4. No ground shadow painted in (the game adds its own).
5. If the item has a `color` in `game/data/items.json`, it is plainly that colour. Fruit is never recoloured.
6. No letters, numbers, logos or flags anywhere.
7. Backgrounds: an empty wall where the shelf goes (right two thirds, upper half) and a calm left third where the customer stands.

A thing that comes in colours (`colors` in `items.json`) is ten pictures, `item_<id>.png` and nine `item_<id>_<color>.png`. Paint all ten or none: the same thing, the same pose, only the colour changed, each plainly its palette colour.

Mixing is expected: some things painted, some drawn. Checks 2 to 4 are what keep them looking like one set.

## 11. Checks for every item that changes how something looks

- **Squint test:** at 1280x800, squint. The bubble's picture and the shelf things should be the first things seen; the wall and floor the last.
- **Cover test:** cover everything but one thing and ask "what is it?". The answer is its name.
- **Neighbour test:** look-alikes side by side differ in shape, not just colour, except on a colour turn (the same thing in several colours, never red beside green).
- **Layer test:** nothing in a nearer layer hides a thing she needs (the bubble's picture, any shelf thing, the customer's face).
- **Still test:** leave the screen alone for seven seconds (less than `idle_repeat_seconds`). Only the shelf bob moves. After that the game is helping: the customer asks again at 8 s and the right thing rocks from 16 s.
- Targets are unchanged: looks never move or shrink what she can touch (`docs/specs/M0-9.md`, hard boundary 10).

## 12. Where it lives

| what | where |
| --- | --- |
| the numbers | `game/scripts/style.gd` |
| carry motion | `game/scripts/carry_pose.gd` |
| the learning colours | `game/scripts/palette.gd` (M2-4a) |
| the painter that draws parts in this style | `game/scripts/dev/bakeoff/bakeoff_art.gd`, `Mode.SHADED`; it reads `Style` |
| item, customer and background drawings | `game/scripts/dev/sprite_art.gd`, `tools/gen_sprites.sh` (M2-4a, M2-5, M2-4b) |
| shadows, pool of light, carry motion in the shop | `docs/specs/M1-4a.md` |
| coin, shopkeeper, bubble | `docs/specs/M1-4b.md` |
| shelf boards, counter, backgrounds | `docs/specs/M2-4b.md`, "Style" |
