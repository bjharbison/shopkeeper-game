class_name Activity
extends RefCounted

## One activity in a session (docs/specs/M2-3.md, docs/ARCHITECTURE.md §2.4).
## Every activity is the same act, "carry this to there": it lists the things she
## can pick up (sources), the places they can go (destinations), what is being
## asked (a Prompt), and answers each placement with "correct" or "again". Never
## a penalty. Plain rules: no nodes, no pictures, only slugs.
##
## This base answers harmlessly; subclasses override.


func id() -> String:
	return ""


## ctx = { "content": Content, "config": GameConfig, "seed": int (0 = random),
##         "theme_id": String, "turns": int, "level": int (1 until M3-8) }
func start(_ctx: Dictionary) -> void:
	pass


## [{ "slot": int, "sprite": String, "item": String }], slot = a Zones slot.
func sources() -> Array:
	return []


## [{ "slot": int, "sprite": String }] plus an optional "rect": Rect2 (0..1),
## "label": Array (picture entries, the Prompt grammar) and "holds": Array of
## { "sprite": String, "scale": float }, the things put there, oldest first.
## When every entry has a rect the controller calls zones.set_dests(rects);
## otherwise the layout's default destinations stand.
func dests() -> Array:
	return []


func prompt() -> Prompt:
	return Prompt.new()


## "correct" | "more" (accepted, keep going: docs/specs/M3-2.md) | "again".
func place(_source: int, _dest: int) -> String:
	return "again"


## The line for the latest place() that said "more" or "correct" ("count_2"); "" for none.
func step_line() -> String:
	return ""


## Shelf places this turn uses; 0 = the layout's own (config.items_on_shelf).
func slot_count() -> int:
	return 0


## Line slugs said after an "again", before the prompt is repeated.
func again_lines(_source: int) -> PackedStringArray:
	return PackedStringArray()


## Said after a "correct".
func thanks_line() -> String:
	return ""


## strength: 0 none · 1 soft glow · 2 strong glow · 3 only the right thing is left.
## May also carry "also": PackedInt32Array, other sources that are just as right,
## and "on": "source" (default) | "dest": the side the glow, the wiggle, the
## dimming and the stepping back apply to (docs/specs/M3-4.md).
func hint() -> Dictionary:
	return {"source": -1, "dest": -1, "strength": 0}


## Goes up by one each time a turn is finished.
func turn() -> int:
	return 0


func is_done() -> bool:
	return true


## (turns finished, turns planned); never shown as a score.
func progress() -> Vector2i:
	return Vector2i.ZERO


## The picture standing in the left strip; "" = dests()[0].sprite (serving).
func host() -> String:
	return ""


## One per slot, 0..1 stage units; [] = the shelf grid.
func slot_centers() -> PackedVector2Array:
	return PackedVector2Array()


## How the controller runs this activity's turns (docs/specs/M3-4.md).
## say_each_turn: the prompt's line is said on every turn (false: only on turn 0)
## say_after_again: the prompt's line is said again after the again_lines
## celebrate: "full" = cheer and confetti on every "correct" · "light" = only on
##   the "correct" that ends the activity
## source_is_coin: the thing she carries is itself the coin that lands in the till (M3-5)
func manners() -> Dictionary:
	return {"say_each_turn": true, "say_after_again": true, "celebrate": "full", "source_is_coin": false}


## Coins this activity has put in the till.
func coins() -> int:
	return turn()


## Whether this theme and config can play it at all; an entry that cannot is
## dropped from the plan.
func playable(_content: Content, _theme_id: String, _config: GameConfig = null) -> bool:
	return true
