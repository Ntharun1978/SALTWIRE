class_name Speech
extends RefCounted
## Lips that follow the words on the screen. Each letter asks for a shape of the mouth, and lips close for m, b and p.

## Letters a person says in one second.
const PACE: float = 14.0
## For each letter: how far the mouth opens, how round and how wide it gets, and how hard the lips press.
const LETTERS: Dictionary = {
	"a": [0.62, 0.0, 0.10, 0.0], "e": [0.40, 0.0, 0.38, 0.0], "i": [0.28, 0.0, 0.48, 0.0], "y": [0.22, 0.0, 0.45, 0.0],
	"o": [0.48, 0.62, 0.0, 0.0], "u": [0.26, 0.72, 0.0, 0.0], "w": [0.10, 0.85, 0.0, 0.0],
	"m": [0.0, 0.0, 0.0, 0.55], "b": [0.0, 0.0, 0.0, 0.60], "p": [0.0, 0.0, 0.0, 0.60], "f": [0.06, 0.0, 0.10, 0.30], "v": [0.06, 0.0, 0.10, 0.30],
	"l": [0.24, 0.0, 0.10, 0.0], "r": [0.18, 0.30, 0.0, 0.0], "s": [0.08, 0.0, 0.30, 0.0], "t": [0.16, 0.0, 0.12, 0.0],
}
const OTHER: Array = [0.14, 0.0, 0.08, 0.0]
const SHUT: Array = [0.0, 0.0, 0.0, 0.0]
## How long a voice rests, counted in letters.
const REST: Dictionary = {",": 3.0, ":": 4.0, ";": 4.0, ".": 6.0, "?": 6.0, "!": 6.0, "—": 5.0, "…": 8.0}

var _words: String = ""
var _at: float = 0.0
var _wait: float = 0.0


func say(text: String) -> void:
	_words = text.to_lower()
	_at = 0.0
	_wait = 3.0
	# Words in brackets are signs, looks and sounds, not speech.
	if text.begins_with("(") or text.begins_with("["):
		_words = ""


func is_on() -> bool:
	return _at < _words.length()


func step(delta: float) -> Array:
	## Moves on by `delta` seconds. Returns open, round, spread and press.
	if not is_on():
		return SHUT
	var by: float = delta * PACE
	if _wait > 0.0:
		_wait -= by
		return SHUT
	var was: int = int(_at)
	_at += by
	var letter: String = _words[was]
	if REST.has(letter) and int(_at) != was:
		_wait = REST[letter]
	if REST.has(letter):
		return SHUT
	return LETTERS.get(letter, OTHER)
