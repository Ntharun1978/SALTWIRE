class_name EveningSky
extends RefCounted
## Turns the painted sky, the sea and the air to a festival evening and back again.

const DOME: Dictionary = {"top": "eve_top", "middle_air": "eve_mid", "low": "eve_low", "sun": "eve_sun", "cloud_lit": "eve_cloud", "cloud_shade": "eve_shade"}
const SEA: Dictionary = {"deep": "eve_deep", "mid": "eve_sea", "middle_air": "eve_mid", "top": "eve_top", "low": "eve_low", "sun": "eve_sun"}

var _sky: SeaSky
var _day: Dictionary = {}
var _on: bool = false


func _init(sky: SeaSky) -> void:
	_sky = sky


func set_evening(v: float) -> void:
	if not is_instance_valid(_sky) or not _sky.is_inside_tree():
		return
	_on = v > 0.0
	if _on:
		_sky.get_tree().call_group("night", "hold", true)
	for part: Array in [[_sky.dome, DOME, "dome"], [_sky.sea, SEA, "sea"]]:
		var m: ShaderMaterial = part[0].material_override
		for key: String in part[1]:
			var id: String = part[2] + key
			if not _day.has(id):
				_day[id] = m.get_shader_parameter(key)
			if _day[id] != null:
				m.set_shader_parameter(key, Color(_day[id]).lerp(Art.c(part[1][key]), v))
	hold()
	if _on:
		_sky._first = true  # Arrive in the evening instead of fading into it.
	else:
		_sky.room = {}
		_sky._first = true
		_sky.get_tree().call_group("night", "hold", false)


func hold() -> void:
	## The hall around the real Iri also sets the air, so this is said again every frame.
	if _on:
		_sky.room = Data.file("fights_r1")["evening_air"]
