class_name Turn
extends RefCounted

## One customer's request that is more than "one named thing" (docs/specs/M3-2.md):
## "three apples", and later colours, sizes and two-part orders. Plain rules: no
## nodes, no pictures, only slugs. TurnMaker builds one; ServeActivity asks it.
##
## A placement answers "more" (taken, keep going), "correct" (the request is
## full) or "again" (not this one). Nothing she gives is ever taken back, and she
## can never give too many: the turn ends on the last one.

var skill: String = ""
var level: int = 1
var order_line: String = ""       ## "order_apple_x3"
## One entry per shelf place; {} = an empty place. Entry:
## { "key": String, "sprite": String, "scale": float, "oops": String }
var shelf: Array = []
## [{ "key": String, "count": int, "got": int, "counting": bool, "done_line": String }]
var wants: Array = []
## The bubble: [{ "sprite", "count", "scale", "faded", "fill": bool, "want": int (-1 = none) }]
## fill = true: the copies start pale and turn full as they are handed over.
var pictures: Array = []
var base_hint: bool = false       ## glow from the start (L1)

var _wrong := 0
var _last_want := -1


## The thing in `slot` matches the first want with its key that is not full →
## got += 1 and the place is emptied, then filled again with the same thing when
## fewer copies of it are left than are still owed. Anything else → "again"
## (a real thing offered wrongly is one wrong try). A finished turn changes nothing.
func place(slot: int) -> String:
	if is_done() or slot < 0 or slot >= shelf.size():
		return "again"
	var entry: Dictionary = shelf[slot]
	if entry.is_empty():
		return "again"
	var key := String(entry.get("key", ""))
	for i in wants.size():
		var w: Dictionary = wants[i]
		if String(w["key"]) == key and int(w["got"]) < int(w["count"]):
			w["got"] = int(w["got"]) + 1
			_last_want = i
			shelf[slot] = {}
			if _copies(key) < _owed(key):
				shelf[slot] = entry
			return "correct" if is_done() else "more"
	_wrong += 1
	return "again"


## For the thing just accepted: "" unless its want is counted; then "count_<got>"
## while it is not full, and its done_line once it is.
func step_line() -> String:
	if _last_want < 0 or _last_want >= wants.size():
		return ""
	var w: Dictionary = wants[_last_want]
	if not bool(w.get("counting", false)):
		return ""
	if int(w["got"]) < int(w["count"]):
		return "count_%d" % int(w["got"])
	return String(w.get("done_line", ""))


func again_lines(slot: int) -> PackedStringArray:
	if slot < 0 or slot >= shelf.size() or (shelf[slot] as Dictionary).is_empty():
		return PackedStringArray()
	var oops := String(shelf[slot].get("oops", ""))
	return PackedStringArray([oops]) if oops != "" else PackedStringArray()


## The order line, with the pictures' "got" filled in from the wants.
func prompt(speaker: int) -> Prompt:
	var p := Prompt.new()
	p.line_slug = order_line
	p.speaker = speaker
	for pic in pictures:
		var d: Dictionary = (pic as Dictionary).duplicate(true)
		var wi := int(d.get("want", -1))
		d["got"] = int(wants[wi]["got"]) if wi >= 0 and wi < wants.size() else 0
		p.pictures.append(d)
	return p


## Every slot holding a thing the first unfilled want accepts, ascending.
func hint_slots() -> PackedInt32Array:
	var out := PackedInt32Array()
	for w in wants:
		if int(w["got"]) < int(w["count"]):
			for i in shelf.size():
				if not (shelf[i] as Dictionary).is_empty() and String(shelf[i]["key"]) == String(w["key"]):
					out.append(i)
			return out
	return out


func wrong_tries() -> int:
	return _wrong


func is_done() -> bool:
	if wants.is_empty():
		return false
	for w in wants:
		if int(w["got"]) < int(w["count"]):
			return false
	return true


## [{ "slot", "sprite", "item": key, "scale" }] for the places that are not empty.
func sources() -> Array:
	var out: Array = []
	for i in shelf.size():
		var e: Dictionary = shelf[i]
		if not e.is_empty():
			out.append({"slot": i, "sprite": String(e["sprite"]), "item": String(e["key"]), "scale": float(e.get("scale", 1.0))})
	return out


func _copies(key: String) -> int:
	var n := 0
	for e in shelf:
		if not (e as Dictionary).is_empty() and String(e["key"]) == key:
			n += 1
	return n


func _owed(key: String) -> int:
	var n := 0
	for w in wants:
		if String(w["key"]) == key:
			n += maxi(0, int(w["count"]) - int(w["got"]))
	return n
