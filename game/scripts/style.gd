class_name Style
extends RefCounted

## The look, in numbers: style B (layered 2D / 2.5D) with A's motion ideas,
## chosen by Brian on 2026-12-16. docs/STYLE_GUIDE.md explains each number and
## is the place to argue with one; this file is where code reads them.
##
## Plain constants and colour maths only. No nodes, no pictures: the sprite
## tool, the views and the tests all read the same values, so run-made art and
## the live scene cannot drift apart.

# ---------------------------------------------------------------- line ------
## Every outline: a warm dark brown, never black.
const OUTLINE := Color(0.36, 0.22, 0.16)          # #5C3829
## Outline width outside the shape, in pixels of the 512 px drawing box
## (5 px in the saved 256 px sprite, about 3.5 px on screen at 180 px).
const OUTLINE_PX_AT_512 := 10.0

# ---------------------------------------------------------------- light -----
## Light comes from the upper left. A filled shape runs from lit() at its top
## left to shaded() at its bottom right; shadows fall down and a little right.
const LIGHT_TINT := Color(1.0, 0.97, 0.86)        # warm cream
const LIGHT_AMOUNT := 0.30
const SHADE_TINT := Color(0.30, 0.16, 0.30)       # plum, never grey or black
const SHADE_AMOUNT := 0.34
## The white glint on a round thing (apple, balloon, a customer's tummy).
const SHINE_ALPHA := 0.42

# ---------------------------------------------------------------- sprites ---
const ITEM_PX := 256              ## saved item sprite, square, transparent
const ITEM_FILL := 0.86           ## the drawing's -1..1 box covers this much of the sprite
const ITEM_DISPLAY_PX := 180.0    ## drawn height on the shelf, in stage pixels (1920 wide)
const CUSTOMER_PX := Vector2i(300, 420)   ## saved customer and shopkeeper sprite
const CUSTOMER_DISPLAY_PX := 360.0
const COIN_PX := 96
const BACKGROUND_PX := Vector2i(1920, 1080)

# ---------------------------------------------------------------- shadows ---
## One soft round blob, this colour at the middle fading to nothing at the rim.
const SHADOW := Color(0.20, 0.10, 0.12)
const SHADOW_CORE_ALPHA := 0.55
## Under a thing standing on a board. Offsets and half-sizes are fractions of
## the thing's drawn height; strength multiplies the blob's alpha.
const SHADOW_REST_OFFSET := Vector2(0.0, 0.51)
const SHADOW_REST_HALF := Vector2(0.83, 0.12)
const SHADOW_REST_STRENGTH := 0.9
## Under a thing being carried: further down, a little right, larger, fainter.
const SHADOW_LIFT_OFFSET := Vector2(0.08, 0.68)
const SHADOW_LIFT_HALF := Vector2(0.98, 0.20)
const SHADOW_LIFT_STRENGTH := 0.55

## Under a customer: half-size as a fraction of her drawn height. A hop this
## many stage pixels high would shrink her shadow to nothing.
const CUSTOMER_SHADOW_HALF := Vector2(0.38, 0.07)
const HOP_SHADOW_PX := 160.0

# ---------------------------------------------------------------- glow ------
## The warm pool of light behind the customer (docs/specs/M1-4a.md). It says
## "bring it here" and brightens as a carried thing comes near.
const GLOW := Color(1.0, 0.97, 0.85)
const GLOW_CORE_ALPHA := 0.55
const GLOW_PX := 1040.0           ## its width and height, stage pixels
const GLOW_REST := 0.60           ## strength with nothing near
const GLOW_NEAR := 0.85           ## a carried thing within 0.12 of the strip
const GLOW_OVER := 1.00           ## a carried thing over the strip

# ---------------------------------------------------------------- hint halo -
## On a turn that has a Turn (counting and later orders) the hint never tints the
## thing, so the shelf shows exactly what the bubble shows: a soft yellow halo
## behind it instead (docs/specs/M3-2.md). Alpha at glow 1 and 2; width and
## height as a share of the thing's drawn height.
const HINT_HALO := Color(1.0, 0.86, 0.25)
const HINT_HALO_SOFT := 0.6
const HINT_HALO_STRONG := 1.0
const HINT_HALO_SIZE := 1.7

# ---------------------------------------------------------------- motion ----
## A's motion ideas, kept gentle. See CarryPose for how they move.
const CARRY_SCALE := 1.18         ## a carried thing is this much bigger
const TILT_MAX_DEG := 10.0        ## and leans at most this far into its travel


## The colour of a shape where the light hits it.
static func lit(col: Color) -> Color:
	return col.lerp(Color(LIGHT_TINT.r, LIGHT_TINT.g, LIGHT_TINT.b, col.a), LIGHT_AMOUNT)


## The colour of a shape on its far side.
static func shaded(col: Color) -> Color:
	return col.lerp(Color(SHADE_TINT.r, SHADE_TINT.g, SHADE_TINT.b, col.a), SHADE_AMOUNT)
