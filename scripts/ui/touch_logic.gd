class_name TouchLogic
extends RefCounted
## Where the touch controls sit and which finger owns which control. Draws nothing.

const DEG_PER_DP: float = 0.32
const TAP_S: float = 0.22
const TAP_DP: float = 10.0
const DEAD: float = 0.12

var size: Vector2 = Vector2(800, 360)
var inset: Rect2 = Rect2()
## Control id to {centre, diameter}
var layout: Dictionary = {}
## Finger index to {role, start, last, time}
var fingers: Dictionary = {}
var stick_centre: Vector2 = Vector2.ZERO
var stick: Vector2 = Vector2.ZERO
var hidden: Dictionary = {}


func rebuild(screen: Vector2, safe: Rect2) -> void:
	## Percentages are centres inside the safe area. Scaling never drops below the minimum hit area.
	size = screen
	inset = safe
	layout.clear()
	var hud: Dictionary = Data.file("hud")
	var scale: float = Settings.get_value("button_scale")
	var mirrored: bool = Settings.get_value("left_handed")
	var offsets: Dictionary = Settings.get_value("hud_offsets")
	for id: String in hud["controls"]:
		var c: Dictionary = hud["controls"][id]
		var x: float = 100.0 - c["x"] if mirrored else c["x"]
		var d: float = maxf(c["d"] * scale, hud["min_hit_dp"])
		var p: Vector2 = safe.position + Vector2(safe.size.x * x / 100.0, safe.size.y * c["y"] / 100.0)
		var o: Array = offsets.get(id, [0.0, 0.0])
		p += Vector2(o[0], o[1])
		var r: float = d / 2.0
		p = p.clamp(safe.position + Vector2(r, r), (safe.end - Vector2(r, r)).max(safe.position + Vector2(r, r)))
		layout[id] = {"centre": p, "diameter": d}
	_separate(float(hud["min_gap_dp"]), safe)
	stick_centre = layout["move"]["centre"]


func _separate(gap: float, safe: Rect2) -> void:
	## Pushes overlapping controls apart in screen units.
	for pass_i: int in 24:
		var moved: bool = false
		var ids: Array = layout.keys()
		for i: int in ids.size():
			for j: int in range(i + 1, ids.size()):
				var a: Dictionary = layout[ids[i]]
				var b: Dictionary = layout[ids[j]]
				var d: Vector2 = b["centre"] - a["centre"]
				var short: float = (a["diameter"] + b["diameter"]) / 2.0 + gap - d.length()
				if short <= 0.01:
					continue
				moved = true
				var push: Vector2 = (d.normalized() if d.length() > 0.1 else Vector2.UP) * (short / 2.0 + 0.1)
				for pair: Array in [[a, -push], [b, push]]:
					var r: float = pair[0]["diameter"] / 2.0
					pair[0]["centre"] = (pair[0]["centre"] + pair[1]).clamp(safe.position + Vector2(r, r), safe.end - Vector2(r, r))
		if not moved:
			return


func role_at(p: Vector2) -> String:
	var best: String = ""
	var best_d: float = INF
	for id: String in layout:
		if id == "move" or hidden.get(id, false):
			continue
		var d: float = p.distance_to(layout[id]["centre"])
		if d <= layout[id]["diameter"] / 2.0 + 3.0 and d < best_d:
			best = id
			best_d = d
	if best != "":
		return best
	var on_stick_side: bool = p.x < size.x * 0.42
	if Settings.get_value("left_handed"):
		on_stick_side = p.x > size.x * 0.58
	if on_stick_side:
		var near: bool = p.distance_to(layout["move"]["centre"]) <= layout["move"]["diameter"] * 0.75
		if near or (Settings.get_value("floating_stick") and p.y > size.y * 0.3):
			return "move"
		return ""
	return "look"


func press(index: int, p: Vector2) -> String:
	if fingers.has(index):
		release(index, p)
	var role: String = role_at(p)
	for f: int in fingers:
		if fingers[f]["role"] == role and role != "look":
			role = ""
			break
	fingers[index] = {"role": role, "start": p, "last": p, "time": Time.get_ticks_msec(), "moved": 0.0}
	if role == "move":
		stick_centre = p if Settings.get_value("floating_stick") else layout["move"]["centre"]
		_apply_stick(p)
	elif role != "" and role != "look":
		Input.action_press(role)
	return role


func drag(index: int, p: Vector2) -> void:
	## A finger keeps the role it had at touch-down, whatever it passes over.
	if not fingers.has(index):
		return
	var f: Dictionary = fingers[index]
	var step: Vector2 = p - f["last"]
	f["last"] = p
	f["moved"] += step.length()
	if f["role"] == "move":
		_apply_stick(p)
	elif f["role"] == "look" or f["role"] == "thread":
		Look.add(step * DEG_PER_DP)


func release(index: int, p: Vector2, cancelled: bool = false) -> void:
	if not fingers.has(index):
		return
	var f: Dictionary = fingers[index]
	fingers.erase(index)
	if f["role"] == "move":
		stick = Vector2.ZERO
		stick_centre = layout["move"]["centre"]
		_emit_stick()
	elif f["role"] == "look":
		if not cancelled and f["moved"] < TAP_DP and Time.get_ticks_msec() - f["time"] < TAP_S * 1000.0:
			Look.tap = p
	elif f["role"] != "":
		Input.action_release(f["role"])


func cancel_all() -> void:
	for index: int in fingers.keys():
		release(index, fingers[index]["last"], true)
	stick = Vector2.ZERO
	_emit_stick()


func _apply_stick(p: Vector2) -> void:
	var r: float = layout["move"]["diameter"] / 2.0
	var v: Vector2 = (p - stick_centre) / r
	if v.length() > 1.35 and Settings.get_value("floating_stick"):
		stick_centre = p - v.normalized() * r * 1.35
	stick = v.limit_length(1.0)
	if stick.length() < DEAD:
		stick = Vector2.ZERO
	_emit_stick()


func _emit_stick() -> void:
	for pair: Array in [["move_left", -stick.x], ["move_right", stick.x], ["move_up", -stick.y], ["move_down", stick.y]]:
		if pair[1] > 0.0:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])
