class_name GameConfig
extends RefCounted

## Typed, defaulted reader for config.cfg (see that file for what each knob does).
##
## Everything the game varies by difficulty lives in config.cfg, never in code.
## This class is the one place that turns that file into typed values, so no
## other script touches raw ConfigFile keys or carries a magic number. It is a
## plain RefCounted: load it, read the fields. Tests build one with set_overrides()
## instead of a file, which is how "config knobs actually change behavior" is
## checked headless.

# --- [interaction] ---
var interaction_mode: String = "drag"   ## "drag" | "tap_tap"
var hit_box_size: float = 0.22           ## item pick target, fraction of width
var drop_zone_size: float = 0.33         ## customer drop zone, fraction of width

# --- [session] ---
var rounds_per_session: int = 10
var items_on_shelf: int = 6
var hint_glow: bool = true
var hint_rounds: int = 3
var shuffle_every: int = 3
var theme: String = "choose"            ## "choose" = she picks a shop; a theme id = that shop; "any" = a different one each time
var idle_repeat_seconds: float = 8.0     ## quiet seconds before an invitation or an order is said again (twice that: the right thing wiggles)
var help_clear_after: int = 3            ## wrong tries in one turn before the other things step back (2..5)

# --- [learning] (docs/specs/M3-2.md) ---
var order_skills: PackedStringArray = PackedStringArray(["find"])  ## kinds of order customers may make; find always
var fixed_level: int = 0                 ## 0 = the game picks; 1..4 = every skill at that level

# --- [session] activities (docs/specs/M3-4.md) ---
var activities: PackedStringArray = PackedStringArray()   ## which activities may be played, in the order they are first met; none = serving only
# --- [voice] ---
var voice_speed: float = 0.9   ## device speech rate (clips play at natural speed)
var tts: bool = true            ## device speech when a line has no recorded clip
var tts_voice: String = ""      ## part of a voice name to prefer; "" = first English voice
var tts_volume: int = 80        ## device speech volume, 0..100

# --- [session] (attract / exit) ---
var attract_idle_seconds: float = 20.0      ## idle seconds before the attract pause
var parent_exit_hold_seconds: float = 3.0   ## top-right-corner hold to quit (hidden)
var screen_awake_seconds: float = 180.0     ## quiet seconds before the tablet may sleep; 0 = never (docs/specs/M5-2a.md)

const _VALID_MODES := ["drag", "tap_tap"]
## Every kind of order the game knows (M3-3 and M3-7 build the rest).
const ORDER_SKILLS := ["find", "count", "color", "size", "shape", "two_part"]
## Every activity besides serving (M3-5, M3-6 and M3-12 build the rest).
const ACTIVITIES := ["restock", "coins", "bagging", "shapes"]


## Load from a ConfigFile path (res:// or user://). Unknown/missing keys keep the
## defaults above, so a partial or absent file still yields a playable config.
## Returns self for chaining.
func load_from(path: String = "res://config.cfg") -> GameConfig:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		push_warning("GameConfig: could not load %s; using defaults." % path)
		return self

	interaction_mode = _as_mode(cfg.get_value("interaction", "interaction_mode", interaction_mode))
	hit_box_size = clampf(float(cfg.get_value("interaction", "hit_box_size", hit_box_size)), 0.02, 1.0)
	drop_zone_size = clampf(float(cfg.get_value("interaction", "drop_zone_size", drop_zone_size)), 0.05, 1.0)

	rounds_per_session = maxi(1, int(cfg.get_value("session", "rounds_per_session", rounds_per_session)))
	items_on_shelf = clampi(int(cfg.get_value("session", "items_on_shelf", items_on_shelf)), 2, 8)
	hint_glow = _as_bool(cfg.get_value("session", "hint_glow", hint_glow))
	hint_rounds = maxi(0, int(cfg.get_value("session", "hint_rounds", hint_rounds)))
	shuffle_every = maxi(0, int(cfg.get_value("session", "shuffle_every", shuffle_every)))
	theme = _as_id(cfg.get_value("session", "theme", theme))
	idle_repeat_seconds = clampf(float(cfg.get_value("session", "idle_repeat_seconds", idle_repeat_seconds)), 3.0, 60.0)
	help_clear_after = clampi(int(cfg.get_value("session", "help_clear_after", help_clear_after)), 2, 5)
	attract_idle_seconds = clampf(float(cfg.get_value("session", "attract_idle_seconds", attract_idle_seconds)), 3.0, 600.0)
	parent_exit_hold_seconds = clampf(float(cfg.get_value("session", "parent_exit_hold_seconds", parent_exit_hold_seconds)), 1.0, 10.0)
	screen_awake_seconds = AwakeClock.clamp_seconds(float(cfg.get_value("session", "screen_awake_seconds", screen_awake_seconds)))
	activities = _as_activities(cfg.get_value("session", "activities", activities))

	order_skills = _as_skills(cfg.get_value("learning", "order_skills", order_skills))
	fixed_level = clampi(int(cfg.get_value("learning", "fixed_level", fixed_level)), 0, 4)

	voice_speed = clampf(float(cfg.get_value("voice", "voice_speed", voice_speed)), 0.5, 2.0)
	tts = _as_bool(cfg.get_value("voice", "tts", tts))
	tts_voice = str(cfg.get_value("voice", "tts_voice", tts_voice)).strip_edges()
	tts_volume = clampi(int(cfg.get_value("voice", "tts_volume", tts_volume)), 0, 100)
	return self


## Apply a dictionary of overrides (section-agnostic, keyed by field name). Used
## by tests to prove a single knob changes behavior without writing a file.
func set_overrides(overrides: Dictionary) -> GameConfig:
	for key in overrides:
		match key:
			"interaction_mode": interaction_mode = _as_mode(overrides[key])
			"hit_box_size": hit_box_size = float(overrides[key])
			"drop_zone_size": drop_zone_size = float(overrides[key])
			"rounds_per_session": rounds_per_session = int(overrides[key])
			"items_on_shelf": items_on_shelf = int(overrides[key])
			"hint_glow": hint_glow = _as_bool(overrides[key])
			"hint_rounds": hint_rounds = int(overrides[key])
			"shuffle_every": shuffle_every = int(overrides[key])
			"theme": theme = _as_id(overrides[key])
			"idle_repeat_seconds": idle_repeat_seconds = clampf(float(overrides[key]), 3.0, 60.0)
			"help_clear_after": help_clear_after = clampi(int(overrides[key]), 2, 5)
			"attract_idle_seconds": attract_idle_seconds = float(overrides[key])
			"parent_exit_hold_seconds": parent_exit_hold_seconds = float(overrides[key])
			"screen_awake_seconds": screen_awake_seconds = AwakeClock.clamp_seconds(float(overrides[key]))
			"voice_speed": voice_speed = clampf(float(overrides[key]), 0.5, 2.0)
			"tts": tts = _as_bool(overrides[key])
			"tts_voice": tts_voice = str(overrides[key]).strip_edges()
			"tts_volume": tts_volume = clampi(int(overrides[key]), 0, 100)
			"order_skills": order_skills = _as_skills(overrides[key])
			"fixed_level": fixed_level = clampi(int(overrides[key]), 0, 4)
			"activities": activities = _as_activities(overrides[key])
			_: push_warning("GameConfig: unknown override '%s'" % key)
	return self


## Whether the id exists is ThemePick's question; this only tidies the text.
func _as_id(v: Variant) -> String:
	return str(v).to_lower().strip_edges()


## "find,count" or a list → known names only, "find" always first.
func _as_skills(v: Variant) -> PackedStringArray:
	var raw: Array = []
	if v is Array or v is PackedStringArray:
		raw = Array(v)
	else:
		raw = Array(str(v).split(","))
	var out := PackedStringArray(["find"])
	for x in raw:
		var s := str(x).to_lower().strip_edges()
		if s in ORDER_SKILLS and not out.has(s):
			out.append(s)
	return out


## "restock,coins" or a list → known names only, in the order given, none twice.
func _as_activities(v: Variant) -> PackedStringArray:
	var raw: Array = []
	if v is Array or v is PackedStringArray:
		raw = Array(v)
	else:
		raw = Array(str(v).split(","))
	var out := PackedStringArray()
	for x in raw:
		var s := str(x).to_lower().strip_edges()
		if s in ACTIVITIES and not out.has(s):
			out.append(s)
	return out
func _as_mode(v: Variant) -> String:
	var s := str(v).to_lower().strip_edges()
	return s if s in _VALID_MODES else "drag"


## Accepts on/off, true/false, yes/no, 1/0, and real bools.
func _as_bool(v: Variant) -> bool:
	if v is bool:
		return v
	var s := str(v).to_lower().strip_edges()
	return s in ["on", "true", "yes", "1"]
