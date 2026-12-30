class_name Fixtures
extends RefCounted

## Named game states for looking at (docs/specs/M0-5.md). Each one is a scene
## plus a seed, config overrides and a little state, so `--fixture=NAME` always
## builds the same moment. Dev-only: play never reads this file.
##
## To add one: add a row to TABLE. Shop state keys are documented on
## shop.gd apply_fixture().

const SHOP := "res://scenes/shop.tscn"
const TITLE := "res://scenes/title.tscn"
const CLOSING := "res://scenes/closing.tscn"
const SEED := 20261025

## In "held", slot -1 means "the item the customer asked for".
const TABLE := {
	"title": {"scene": TITLE, "state": {"still": true}},
	"title_chosen": {"scene": TITLE, "state": {"chosen": 2}},
	"title_one": {"scene": TITLE, "config": {"theme": "bakery"}, "state": {"still": true}},
	"title_any": {"scene": TITLE, "config": {"theme": "any"}, "state": {"still": true}},
	"shop_order": {"scene": SHOP, "seed": SEED},
	"shop_hint_strong": {"scene": SHOP, "seed": SEED, "state": {"wrong_attempts": 2}},
	"shop_help_1": {"scene": SHOP, "seed": SEED, "state": {"wrong_attempts": 1}},
	"shop_help_3": {"scene": SHOP, "seed": SEED, "state": {"wrong_attempts": 3}},
	"shop_quiet_2": {"scene": SHOP, "seed": SEED, "state": {"quiet_step": 2}},
	"shop_drag": {"scene": SHOP, "seed": SEED, "state": {"held": {"slot": -1, "at": [0.45, 0.5], "tilt_deg": 7}}},
	"shop_mid_session": {"scene": SHOP, "seed": SEED, "state": {"rounds_done": 5}},
	"shop_full_till": {"scene": SHOP, "seed": SEED, "state": {"rounds_done": 9}},
	"shop_three_items": {"scene": SHOP, "seed": SEED, "config": {"items_on_shelf": 3, "hit_box_size": 0.30}},
	"shop_eight_items": {"scene": SHOP, "seed": SEED, "config": {"items_on_shelf": 8}},
	"shop_attract": {"scene": SHOP, "seed": SEED, "state": {"attract": true}},
	"closing": {"scene": CLOSING, "till": 10},
	"shop_bubble_pulse": {"scene": SHOP, "seed": SEED, "state": {"bubble_pulse": true}},
	"shop_bubble_narrow": {"scene": SHOP, "seed": SEED, "config": {"drop_zone_size": 0.20}},
	"shop_bubble_wide": {"scene": SHOP, "seed": SEED, "config": {"drop_zone_size": 0.45}},
	"shop_carry_far": {"scene": SHOP, "seed": SEED, "state": {"held": {"slot": -1, "at": [0.2, 0.3], "tilt_deg": -8}}},
	"shop_fruit_stand": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "config": {"items_on_shelf": 8}},
	"shop_bakery": {"scene": SHOP, "seed": SEED, "theme": "bakery", "config": {"items_on_shelf": 8}},
	"shop_toy_shop": {"scene": SHOP, "seed": SEED, "theme": "toy_shop", "config": {"items_on_shelf": 8}},
	"shop_pet_shop": {"scene": SHOP, "seed": SEED, "theme": "pet_shop", "config": {"items_on_shelf": 8}},
	"shop_fruit_stand_b": {"scene": SHOP, "seed": SEED + 1, "theme": "fruit_stand", "config": {"items_on_shelf": 8}},
	"customers_all": {"node": "res://scripts/dev/customers_sheet.gd"},
	"shop_customer_6": {"scene": SHOP, "seed": SEED, "state": {"customer": 6}},
	"shop_customer_9": {"scene": SHOP, "seed": SEED, "state": {"customer": 9}},
	"shop_move_stretch": {"scene": SHOP, "seed": SEED, "state": {"customer": 7, "move_t": 0.5}},
	"shop_move_hop": {"scene": SHOP, "seed": SEED, "state": {"customer": 1, "move_t": 0.5}},
	# Counting orders (docs/specs/M3-2.md).
	"shop_count_3": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"turn": {"skill": "count", "level": 1, "item": "apple", "n": 3, "got": 0}}},
	"shop_count_3_got_2": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"turn": {"skill": "count", "level": 1, "item": "apple", "n": 3, "got": 2}}},
	"shop_count_5": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"turn": {"skill": "count", "level": 2, "item": "banana", "n": 5}}},
	"shop_count_others": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"turn": {"skill": "count", "level": 3, "item": "orange", "n": 4}}},
	"shop_count_8_got_6": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"turn": {"skill": "count", "level": 4, "item": "strawberry", "n": 8, "got": 6}}},
	# Colour, size and shape orders (docs/specs/M3-3.md).
	"shop_color_1": {"scene": SHOP, "seed": SEED, "theme": "toy_shop", "state": {"turn": {"skill": "color", "level": 1, "item": "balloon", "color": "red"}}},
	"shop_color_2": {"scene": SHOP, "seed": SEED, "theme": "pet_shop", "state": {"turn": {"skill": "color", "level": 2, "item": "bowl"}}},
	"shop_color_mixed": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"turn": {"skill": "color", "level": 3, "item": "flower"}}},
	"shop_color_all": {"node": "res://scripts/dev/variants_sheet.gd"},
	"shop_size_1": {"scene": SHOP, "seed": SEED, "theme": "toy_shop", "state": {"turn": {"skill": "size", "level": 1, "item": "teddy", "size": "big"}}},
	"shop_size_3": {"scene": SHOP, "seed": SEED, "theme": "pet_shop", "state": {"turn": {"skill": "size", "level": 3, "item": "turtle", "size": "small"}}},
	"shop_shape_1": {"scene": SHOP, "seed": SEED, "theme": "bakery", "state": {"turn": {"skill": "shape", "level": 1, "shape": "triangle"}}},
	"shop_shape_3": {"scene": SHOP, "seed": SEED, "theme": "toy_shop", "state": {"turn": {"skill": "shape", "level": 3}}},
	# The restock activity (docs/specs/M3-4.md).
	"restock_kind_start": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"activity": {"id": "restock", "level": 1, "by": "kind"}}},
	"restock_kind_mid": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"activity": {"id": "restock", "level": 1, "by": "kind", "done": 2}}},
	"restock_color": {"scene": SHOP, "seed": SEED, "theme": "toy_shop", "state": {"activity": {"id": "restock", "level": 2, "by": "color", "done": 1}}},
	"restock_size": {"scene": SHOP, "seed": SEED, "theme": "toy_shop", "state": {"activity": {"id": "restock", "level": 2, "by": "size", "done": 2}}},
	"restock_three": {"scene": SHOP, "seed": SEED, "theme": "pet_shop", "state": {"activity": {"id": "restock", "level": 3, "by": "kind", "done": 3}}},
	"restock_help_3": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"activity": {"id": "restock", "level": 1, "by": "kind", "wrong": 3}}},
	"restock_held": {"scene": SHOP, "seed": SEED, "theme": "fruit_stand", "state": {"activity": {"id": "restock", "level": 1, "by": "kind"}, "held": {"slot": 0, "at": [0.5, 0.3]}}},
}


static func names() -> PackedStringArray:
	return PackedStringArray(TABLE.keys())


## {} when unknown. Shape: { "scene": path (or "node": a script path, built with
## new() and given nothing else, for a dev picture that is not a play state), "seed": int, "config": Dictionary of
## GameConfig overrides, "theme": theme id (default corner_shop), "state": Dictionary for the scene's apply_fixture,
## "till": int (closing only); a state with "activity": { "id", "level", ... } plays that activity alone at that level, "skills": "find,count" (the order kinds; without it a
## shop plays plain orders unless its state forces a "turn") }. Every key but "scene" is optional.
static func get_fixture(name: String) -> Dictionary:
	if not TABLE.has(name):
		return {}
	return (TABLE[name] as Dictionary).duplicate(true)


## The scene, built with its overrides and an input provider that never says
## anything. Not yet in the tree; the state is applied when it becomes ready.
## null when the name is unknown.
static func instantiate(name: String) -> Node:
	var f := get_fixture(name)
	if f.is_empty():
		return null
	if f.has("node"):
		var script: Script = load(f["node"])
		return script.new() if script != null else null
	var packed: PackedScene = load(f["scene"])
	if packed == null:
		return null
	var node := packed.instantiate()
	if f.has("till"):
		SessionState.last_till = int(f["till"])
	if node.has_method("set_provider_override"):
		node.call("set_provider_override", InputProvider.new())
	if node.has_method("set_config_override"):
		var cfg := GameConfig.new().load_from("res://config.cfg")
		# The pictures from before counting are of the plain serving loop (M3-2).
		var state: Dictionary = f.get("state", {})
		if f.has("skills"):
			cfg.set_overrides({"order_skills": f["skills"]})
		elif not state.has("turn"):
			cfg.set_overrides({"order_skills": "find"})
		# The pictures from before the activities have no visit in the middle (M3-4);
		# a fixture of an activity gives its own plan below.
		cfg.set_overrides({"activities": ""})
		if state.has("activity"):
			cfg.set_overrides({"fixed_level": int((state["activity"] as Dictionary).get("level", 1))})
		cfg.set_overrides(f.get("config", {}))
		node.call("set_config_override", cfg)
	if node.has_method("set_model_seed"):
		node.call("set_model_seed", int(f.get("seed", 0)))
	if node.has_method("set_theme_override"):
		node.call("set_theme_override", str(f.get("theme", ThemePick.FALLBACK)))
	if node.has_method("set_fixture_state"):
		node.call("set_fixture_state", f.get("state", {}))
	var st: Dictionary = f.get("state", {})
	if st.has("activity") and node.has_method("set_plan_override"):
		var ad: Dictionary = st["activity"]
		var id := str(ad.get("id", ""))
		node.call("set_plan_override", [{"activity": id, "turns": Session.turns_for(id, Content.shared(), int(ad.get("level", 1))), "forced": ad.duplicate(true)}])
	return node
