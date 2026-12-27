class_name ShopAudio
extends Node

## Sound for the shop: two audio buses (SFX, Voice), a small pool of players, a
## named cue per game event, and the customers' speech.
##
## Every sound is fetched BY SLUG through AssetLibrary, so real SFX and voice
## clips drop in with zero code change (see docs/DESIGN.md "Asset naming
## contract"). Nothing here hard-codes a path or crashes over a missing file.
##
## Speech (M0-3): game code asks for a line by slug: play_order(), play_thanks(),
## play_oops(), or say(). For each line, most specific first:
##   recorded clip <slug>_c<n>  ->  recorded clip <slug>
##   ->  the device's built-in voice speaking Lines.text(slug)  ->  silence.
## Lines wait their turn (one at a time, never cut off), and every request is
## written to a spoken log whichever way it was answered, so tests can check the
## words on a machine with no voice. DeviceSpeech below is the ONLY code in the
## game that calls DisplayServer.tts_* (hard boundary 4).
##
## Usage: add as a child node, call config(), then play("pop"),
## play_order(item_id, customer_no), play_thanks(customer_no).


## Something that can speak text aloud. The default is DeviceSpeech; tests put
## in a fake with set_speech_backend().
class SpeechBackend extends RefCounted:
	func available() -> bool:
		return false

	## Speak `text`; call `_on_done` exactly once when it ends or is cancelled.
	func speak(_text: String, _pitch: float, _rate: float, _on_done: Callable) -> void:
		pass

	func stop() -> void:
		pass

	## True while a voice may still turn up and none may be asked for yet
	## (docs/specs/M5-2a.md §4.4). Never causes a look.
	func warming() -> bool:
		return false


## The device's built-in text-to-speech. Looks for a voice at the first ask; on a
## tablet not before the process is four seconds old, and again every two
## seconds while none is found (the engine wakes in the background), at most 15
## times. On a desktop one look is all there is: with no voice it reports
## unavailable and never touches the speech engine again (under xvfb the feature
## exists but has no voices, and speaking would log errors).
class DeviceSpeech extends SpeechBackend:
	const VOICE_RETRY_SECONDS := 2.0
	const VOICE_RETRY_LIMIT := 15            ## 30 seconds in all; after that, silent for this run
	const FIRST_LOOK_AFTER_SECONDS := 4.0    ## on a tablet only: no look before the process is this old

	var _voice_id := ""
	var _voice_hint := ""
	var _volume := 80
	var _utterance := 0
	var _on_done: Callable = Callable()
	var _clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
	var _voices: Callable = _device_voices
	var _is_tablet: bool = OS.has_feature("mobile")
	var _looks := 0
	var _last_look := 0.0
	var _callbacks_set := 0                  ## tests

	func _init(voice_hint: String = "", volume: int = 80) -> void:
		_volume = clampi(volume, 0, 100)
		_voice_hint = voice_hint

	## The device's voices; [] when the machine or the project has no speech.
	static func _device_voices() -> Array:
		if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
			return []
		if not ProjectSettings.get_setting("audio/general/text_to_speech", false):
			return []
		return DisplayServer.tts_get_voices()

	## The one place that asks for voices.
	func _look(now_s: float) -> void:
		_looks += 1
		_last_look = now_s
		_voice_id = _pick_voice(_voices.call(), _voice_hint)
		if _voice_id == "":
			return
		_callbacks_set += 1
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _utterance_over)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _utterance_over)

	func _may_look(now_s: float) -> bool:
		if not _is_tablet:
			return _looks == 0
		if now_s < FIRST_LOOK_AFTER_SECONDS or _looks >= VOICE_RETRY_LIMIT:
			return false
		return _looks == 0 or now_s - _last_look >= VOICE_RETRY_SECONDS

	static func _is_english(v: Dictionary) -> bool:
		return str(v.get("language", "")).to_lower().begins_with("en")

	static func _rank(v: Dictionary) -> int:
		var lang := str(v.get("language", "")).to_lower().replace("-", "_")
		return 0 if lang.begins_with("en_us") else (1 if lang.begins_with("en_gb") else 2)

	static func _before(a: Dictionary, b: Dictionary) -> bool:
		var ra := _rank(a)
		var rb := _rank(b)
		if ra != rb:
			return ra < rb
		return str(a.get("id", "")) < str(b.get("id", ""))

	## Offline first, the same one every time (docs/specs/M5-2a.md §4.2).
	static func _pick_voice(voices: Array, voice_hint: String) -> String:
		var pool: Array = []
		for v in voices:
			if _is_english(v):
				pool.append(v)
		var hint := voice_hint.strip_edges().to_lower()
		if hint != "":
			var hinted: Array = []
			for v in pool:
				if str(v.get("name", "")).to_lower().contains(hint) or str(v.get("id", "")).to_lower().contains(hint):
					hinted.append(v)
			if not hinted.is_empty():
				pool = hinted
		if pool.is_empty():
			pool = voices.duplicate()
		var local: Array = []
		for v in pool:
			if not (str(v.get("id", "")).to_lower().contains("network") or str(v.get("name", "")).to_lower().contains("network")):
				local.append(v)
		if not local.is_empty():
			pool = local
		if pool.is_empty():
			return ""
		pool.sort_custom(_before)
		return str(pool[0].get("id", ""))

	func set_volume(volume: int) -> void:
		_volume = clampi(volume, 0, 100)

	func warming() -> bool:
		return _is_tablet and _voice_id == "" and float(_clock.call()) < FIRST_LOOK_AFTER_SECONDS

	func available() -> bool:
		if _voice_id == "":
			var now := float(_clock.call())
			if _may_look(now):
				_look(now)
		return _voice_id != ""

	func speak(text: String, pitch: float, rate: float, on_done: Callable) -> void:
		if _voice_id == "":
			if on_done.is_valid():
				on_done.call_deferred()
			return
		_utterance += 1
		_on_done = on_done
		DisplayServer.tts_speak(text, _voice_id, _volume, clampf(pitch, 0.0, 2.0), clampf(rate, 0.1, 10.0), _utterance, false)

	func stop() -> void:
		_on_done = Callable()
		if _voice_id != "":
			DisplayServer.tts_stop()

	func _utterance_over(id: int) -> void:
		if id != _utterance:
			return
		var cb := _on_done
		_on_done = Callable()
		if cb.is_valid():
			cb.call()


const _SFX_BUS := "SFX"
const _VOICE_BUS := "Voice"

## Game event → sfx slug (AssetLibrary resolves <slug>.ogg, then <slug>.wav).
const _CUES := {
	"pop": "pop",         # item lifts off the shelf
	"boing": "boing",     # item floats back to its slot
	"cheer": "cheer",     # correct delivery
	"giggle": "giggle",   # wrong item — customer giggles and asks again
	"coin": "coin",       # coin bounces onto the counter
	"till": "till",       # till counter ticks up
}

## Every sound slug a cue can ask for (the asset check counts them).
static func cue_slugs() -> Array:
	var out: Array = []
	for slug in _CUES.values():
		if not out.has(slug):
			out.append(slug)
	return out


const _SFX_VOICES := 6   # small pool so overlapping cues don't cut each other off

## Device-speech pitch per customer, so each one keeps one voice for the whole
## game: 1 child, 2 grandma, 3 dog, 4 robot, 5 rabbit.
## The data (data/customers.json) sets the live table with set_pitches(); these
## five are the built-in default.
const _TTS_PITCH := {1: 1.25, 2: 0.95, 3: 1.10, 4: 0.80, 5: 1.35}

const _QUEUE_CAP := 3     # lines waiting behind the one being spoken
const _LOG_CAP := 200
## If a line has not reported its end after this long, move on, so one lost
## device callback can never leave the customers silent for the whole session.
const _LINE_TIMEOUT_S := 10.0

## One device voice for the whole run: the voice is looked up once, and its
## callbacks stay valid across scene changes.
static var _device: DeviceSpeech = null
static var _pitches: Dictionary = {}   ## {} → _TTS_PITCH

var _rate: float = 0.9
var _tts_on := true
var _tts_voice := ""
var _tts_volume := 80
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var _voice_player: AudioStreamPlayer

var _backend: SpeechBackend = null
var _clip_lookup: Callable = Callable()
var _queue: Array = []            # waiting lines: {slug, customer}
var _current: Dictionary = {}     # the line being spoken; empty when idle
var _token := 0                   # identifies the current line to late callbacks
var _line_age := 0.0
var _log: Array = []
var _cue_log: PackedStringArray = []   ## every cue asked for (tests)


func config(cfg: GameConfig) -> void:
	if cfg != null:
		_rate = cfg.voice_speed
		_tts_on = cfg.tts
		_tts_voice = cfg.tts_voice
		_tts_volume = cfg.tts_volume
		if _device != null:
			_device.set_volume(_tts_volume)


func _ready() -> void:
	for i in _SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = _SFX_BUS if _bus_exists(_SFX_BUS) else "Master"
		add_child(p)
		_sfx_players.append(p)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = _VOICE_BUS if _bus_exists(_VOICE_BUS) else "Master"
	_voice_player.finished.connect(_on_clip_finished)
	add_child(_voice_player)


func _exit_tree() -> void:
	stop_speech()


func _process(delta: float) -> void:
	if _current.is_empty():
		return
	_line_age += delta
	if _line_age > _LINE_TIMEOUT_S:
		_line_done(_token)


## Play a game-event SFX cue by name (see _CUES). No-op if no file is present yet.
func play(cue: String) -> void:
	if not _CUES.has(cue):
		push_warning("ShopAudio: unknown cue '%s'" % cue)
		return
	_cue_log.append(cue)
	if _cue_log.size() > _LOG_CAP:
		_cue_log.remove_at(0)
	var stream := AssetLibrary.sfx(_CUES[cue])
	if stream == null:
		return
	var player := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	player.stream = stream
	player.play()


# --- speech -------------------------------------------------------------------

## Speak a customer's order: "Can I have an apple, please?"
func play_order(item_id: String, customer_no: int = -1) -> void:
	say("order_" + item_id, customer_no)


## The thank-you after a correct delivery.
func play_thanks(customer_no: int = -1) -> void:
	say("thanks", customer_no)


## After a wrong item: the customer names what she was given, kindly.
func play_oops(item_id: String, customer_no: int = -1) -> void:
	say("oops_" + item_id, customer_no)


## Queue a line by slug. It starts at once when nothing is being said, else it
## waits. At most _QUEUE_CAP lines wait; when full the oldest waiting line is
## dropped (never the one being spoken). A line said with `keep` (a counted
## number, docs/specs/M3-2.md) is never the one dropped: the oldest waiting line
## without it goes instead, and when every waiting line is kept none is dropped.
func say(slug: String, customer_no: int = -1, keep: bool = false) -> void:
	var line := {"slug": slug, "customer": customer_no, "keep": keep}
	if _current.is_empty():
		_start(line)
		return
	_queue.append(line)
	while _queue.size() > _QUEUE_CAP:
		var drop := -1
		for i in _queue.size():
			if not bool(_queue[i].get("keep", false)):
				drop = i
				break
		if drop < 0:
			break
		_queue.remove_at(drop)


## Lines queued behind the one being spoken.
func waiting_count() -> int:
	return _queue.size()


## Like say(), but does nothing when that line is already being spoken or is
## waiting (a tap on the customer repeats the order once, not in a stack).
func say_once(slug: String, customer_no: int = -1) -> void:
	if not _current.is_empty() and _current["slug"] == slug:
		return
	for line in _queue:
		if line["slug"] == slug:
			return
	say(slug, customer_no)


func is_speaking() -> bool:
	return not _current.is_empty()


## Drop every waiting line and silence the one being spoken.
func stop_speech() -> void:
	_queue.clear()
	_current = {}
	_token += 1
	if _voice_player != null and _voice_player.playing:
		_voice_player.stop()
	if _backend != null:
		_backend.stop()


## Use this voice instead of the device's (tests). Call before or after _ready.
## The device voice may still be on its way and must not be asked for yet
## (docs/specs/M5-2a.md §4.4): the title holds its first invitation meanwhile.
func speech_warming() -> bool:
	return _tts_on and _speech_backend().warming()


func set_speech_backend(b: SpeechBackend) -> void:
	_backend = b


## Replace "is there a recorded clip for this slug?" (tests). An invalid
## Callable restores the default, which asks AssetLibrary.
func set_clip_lookup(lookup: Callable) -> void:
	_clip_lookup = lookup


## What was asked to be spoken, oldest first: Array of
## { slug, text, backend ("clip" | "tts" | "none"), customer }.
func spoken_log() -> Array:
	return _log.duplicate(true)


func cue_log() -> PackedStringArray:
	return _cue_log.duplicate()


func clear_spoken_log() -> void:
	_log.clear()


## { customer id: pitch } from the data; {} restores the built-in five.
static func set_pitches(table: Dictionary) -> void:
	_pitches = table.duplicate()


static func tts_pitch_for(customer_no: int) -> float:
	var table: Dictionary = _pitches if not _pitches.is_empty() else _TTS_PITCH
	return float(table.get(customer_no, 1.0))


# --- internals --------------------------------------------------------------

## Decide how a line will be answered. Returns { slug, text, backend }; `slug`
## is the one that was resolved (thanks_c2 when that clip exists, else thanks).
func _resolve(slug: String, customer_no: int) -> Dictionary:
	var text := Lines.text(slug)
	if customer_no >= 1:
		var own := "%s_c%d" % [slug, customer_no]
		if _has_clip(own):
			return {"slug": own, "text": text, "backend": "clip"}
	if _has_clip(slug):
		return {"slug": slug, "text": text, "backend": "clip"}
	if _tts_on and text != "":
		var voice := _speech_backend()
		if voice != null and voice.available():
			return {"slug": slug, "text": text, "backend": "tts"}
	return {"slug": slug, "text": text, "backend": "none"}


func _has_clip(slug: String) -> bool:
	if _clip_lookup.is_valid():
		return bool(_clip_lookup.call(slug))
	return AssetLibrary.voice(slug) != null


func _speech_backend() -> SpeechBackend:
	if _backend == null:
		if _device == null:
			_device = DeviceSpeech.new(_tts_voice, _tts_volume)
		_backend = _device
	return _backend


func _start(line: Dictionary) -> void:
	var how := _resolve(line["slug"], line["customer"])
	_token += 1
	_line_age = 0.0
	_current = line
	_log.append({"slug": how["slug"], "text": how["text"], "backend": how["backend"], "customer": line["customer"]})
	while _log.size() > _LOG_CAP:
		_log.pop_front()
	var token := _token
	match how["backend"]:
		"clip":
			var stream := AssetLibrary.voice(how["slug"])
			if stream != null and _voice_player != null and _voice_player.is_inside_tree():
				_voice_player.stream = stream
				_voice_player.pitch_scale = 1.0   # clips keep their natural speed and pitch
				_voice_player.play()
			else:
				_line_done.call_deferred(token)
		"tts":
			_backend.speak(how["text"], tts_pitch_for(line["customer"]), _rate, _line_done.bind(token))
		_:
			_line_done.call_deferred(token)   # nothing to say: finish on the next frame


func _on_clip_finished() -> void:
	_line_done(_token)


func _line_done(token: int) -> void:
	if token != _token or _current.is_empty():
		return   # a late callback for a line that was stopped or timed out
	_current = {}
	if not _queue.is_empty():
		_start(_queue.pop_front())


func _bus_exists(bus_name: String) -> bool:
	return AudioServer.get_bus_index(bus_name) != -1
