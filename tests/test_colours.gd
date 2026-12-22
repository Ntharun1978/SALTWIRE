# Vermilion and signal yellow belong to Iri and the thread. Nothing in the scenery may come near them, also for
# players who see less red or less green. The measure is CIEDE2000, as in tools/validate_data.py.
extends Node

const RESERVED: Array[String] = ["#E23B24", "#FFD400"]
const MIN_DELTA_E: float = 20.0
## Skin, hair, eyes and lips belong to people, never to scenery, so a real range of them is allowed.
## Clothes, tools and everything else a person carries must keep clear.
const PEOPLE: Array[String] = ["skin", "hair_", "iris", "lip"]
const VISION: Dictionary = {
	"normal": [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]],
	"red-weak": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
	"green-weak": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.01182, 0.04294, 0.968881]],
}


func test_scenery_keeps_clear_of_reserved_colours() -> String:
	return _check("scenery")


func test_sky_and_sea_keep_clear_of_reserved_colours() -> String:
	return _check("sky")


func test_measure_matches_a_known_pair() -> String:
	# From the published CIEDE2000 test set (Sharma, Wu and Dalal), pair 1.
	var d: float = _delta(Vector3(50.0, 2.6772, -79.7751), Vector3(50.0, 0.0, -82.7485))
	return "" if absf(d - 2.0425) < 0.001 else "CIEDE2000 gives %.4f, wanted 2.0425" % d


func test_dressing_uses_known_colours() -> String:
	var known: Dictionary = Data.file("colours_r1")["scenery"]
	var data: Dictionary = Data.file("dressing_r1")
	for area: String in data:
		if not data[area] is Dictionary:
			continue
		for row: Array in data[area].get("houses", []):
			for i: int in [6, 7, 8]:
				if not known.has(row[i]):
					return "%s: house colour %s is unknown" % [area, row[i]]
		for id: String in data[area].get("ground", {}).values():
			if not known.has(id):
				return "%s: ground colour %s is unknown" % [area, id]
	return ""


func _check(group: String) -> String:
	var colours: Dictionary = Data.file("colours_r1")[group]
	var bad: PackedStringArray = []
	var measured: int = 0
	for id: String in colours:
		if PEOPLE.any(func(part: String) -> bool: return id.begins_with(part)):
			continue
		measured += 1
		for vision: String in VISION:
			for r: String in RESERVED:
				var d: float = _delta(_lab(Color(r), VISION[vision]), _lab(Color(String(colours[id])), VISION[vision]))
				if d < MIN_DELTA_E:
					bad.append("%s vs %s in %s vision: %.1f" % [id, r, vision, d])
	return ", ".join(bad) if measured >= 10 else "only %d colours were measured" % measured


func _lab(c: Color, m: Array) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var v: Array[float] = []
	for r: Array in m:
		v.append(clampf(r[0] * l.r + r[1] * l.g + r[2] * l.b, 0.0, 1.0))
	var f: Array[float] = []
	for r: Array in [[0.4124, 0.3576, 0.1805, 0.9505], [0.2126, 0.7152, 0.0722, 1.0], [0.0193, 0.1192, 0.9505, 1.089]]:
		var t: float = (r[0] * v[0] + r[1] * v[1] + r[2] * v[2]) / r[3]
		f.append(pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0)
	return Vector3(116.0 * f[1] - 16.0, 500.0 * (f[0] - f[1]), 200.0 * (f[1] - f[2]))


func _delta(p: Vector3, q: Vector3) -> float:
	var c7: float = pow((Vector2(p.y, p.z).length() + Vector2(q.y, q.z).length()) / 2.0, 7.0)
	var g: float = 0.5 * (1.0 - sqrt(c7 / (c7 + pow(25.0, 7.0))))
	var a: Vector2 = Vector2(p.y * (1.0 + g), p.z)
	var b: Vector2 = Vector2(q.y * (1.0 + g), q.z)
	var c1: float = a.length()
	var c2: float = b.length()
	var h1: float = fposmod(rad_to_deg(a.angle()), 360.0)
	var h2: float = fposmod(rad_to_deg(b.angle()), 360.0)
	var dh: float = fposmod(h2 - h1 + 180.0, 360.0) - 180.0
	var hm: float = fposmod(h1 + dh / 2.0, 360.0)
	var lm: float = (p.x + q.x) / 2.0
	var cm: float = (c1 + c2) / 2.0
	var t: float = 1.0 - 0.17 * cos(deg_to_rad(hm - 30.0)) + 0.24 * cos(deg_to_rad(2.0 * hm)) + 0.32 * cos(deg_to_rad(3.0 * hm + 6.0)) - 0.2 * cos(deg_to_rad(4.0 * hm - 63.0))
	var sl: float = 1.0 + 0.015 * pow(lm - 50.0, 2.0) / sqrt(20.0 + pow(lm - 50.0, 2.0))
	var rt: float = -2.0 * sqrt(pow(cm, 7.0) / (pow(cm, 7.0) + pow(25.0, 7.0))) * sin(deg_to_rad(60.0 * exp(-pow((hm - 275.0) / 25.0, 2.0))))
	var x: float = (q.x - p.x) / sl
	var y: float = (c2 - c1) / (1.0 + 0.045 * cm)
	var z: float = 2.0 * sqrt(c1 * c2) * sin(deg_to_rad(dh / 2.0)) / (1.0 + 0.015 * cm * t)
	return sqrt(x * x + y * y + z * z + rt * y * z)
