class_name IriMoves
extends RefCounted
## Attack poses as keys over time. Time 1 is the contact, whatever `at_s` a move has in data/weapons_r1.json.
## A chained swing starts where the last one hit, so the first part of each key list is the follow-through.

const H: int = Pose.HAND_R
const HL: int = Pose.HAND_L
const A: int = Pose.AIM_R
const AL: int = Pose.AIM_L
const FL: int = Pose.FOOT_L
const FR: int = Pose.FOOT_R
const HP: int = Pose.HIP_P
const HR: int = Pose.HIP_R
const SP: int = Pose.SPINE
const CH: int = Pose.CHEST
const HD: int = Pose.HEAD
const PR: int = Pose.POLE_R
const PL: int = Pose.POLE_L

static var _cache: Dictionary = {}


static func guard(weapon: String) -> Pose:
	## Ready to fight: knees soft, side on, weapon between her and the trouble.
	var p: Pose = Pose.new()
	p.v[HP] = Vector3(0, -0.055, 0.02)
	p.v[HR] = Vector3(-0.06, -0.38, 0)
	p.v[SP] = Vector3(-0.06, 0.05, 0)
	p.v[CH] = Vector3(-0.04, 0.10, 0)
	p.v[HD] = Vector3(0.10, 0.26, 0)
	p.v[FL] = Vector3(-0.12, 0, -0.17)
	p.v[FR] = Vector3(0.14, 0, 0.17)
	p.v[Pose.TREAD_L] = Vector3(0, 0.05, 0)
	p.v[Pose.TREAD_R] = Vector3(-0.12, -0.75, 0)
	p.v[Pose.KNEE] = Vector3(0.1, 0.25, 0)
	p.v[Pose.GRIP] = Vector3(0, 1, 0)
	p.v[Pose.CURL] = Vector3(0.6, 1.0, 0)
	p.v[HL] = Vector3(-0.17, -0.09, -0.26)
	p.v[H] = Vector3(0.22, -0.16, -0.17)
	p.v[A] = Vector3(-0.25, 0.75, -0.6)
	if weapon == "needles":
		p.v[Pose.GRIP] = Vector3(1, 1, 0)
		p.v[Pose.CURL] = Vector3(1, 1, 0)
		p.v[HL] = Vector3(-0.16, -0.04, -0.29)
		p.v[AL] = Vector3(0.10, 0.32, -0.95)
		p.v[H] = Vector3(0.25, -0.13, -0.04)
		p.v[A] = Vector3(-0.22, 0.22, -0.95)
	elif weapon == "spool":
		p.v[Pose.GRIP] = Vector3(1, 1, 1)
		p.v[Pose.CURL] = Vector3(1, 1, 0)
		p.v[H] = Vector3(0.12, -0.08, -0.24)
		p.v[A] = Vector3(0.45, 0.85, -0.10)
	return p


static func at(weapon: String, kind: String, chain: int, u: float, out: Pose) -> void:
	## Fills `out` with the attack pose at time u.
	var keys: Array = _keys(weapon, kind if kind != "chain" else "chain_%d" % chain)
	var i: int = 0
	while i < keys.size() - 2 and u > float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var t: float = clampf((u - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	match int(b[2]):
		0: t = t * t * (3.0 - 2.0 * t)
		1: t = pow(t, 1.7)
		2: t = 1.0 - pow(1.0 - t, 2.2)
	out.copy(a[1])
	out.mix(b[1], t)


static func _keys(weapon: String, id: String) -> Array:
	var name: String = weapon + "/" + id
	if not _cache.has(name):
		var made: Array = []
		var last: Pose = guard(weapon)
		for q: Array in _script(weapon, id):
			var p: Pose = Pose.new()
			p.copy(last)
			for k: int in q[1]:
				p.v[k] = q[1][k]
			# Easing into this key: 0 both ends, 1 gathers speed, 2 comes to rest, 3 steady.
			made.append([q[0], p, q[2]])
			last = p
		_cache[name] = made
	return _cache[name]


static func _script(weapon: String, id: String) -> Array:
	match weapon:
		"needles": return _needles(id)
		"spool": return _spool(id)
	return _shuttle(id)


static func _shuttle(id: String) -> Array:
	match id:
		"chain_0":
			return [
				[0.0, {}, 0],
				[0.52, {HR: Vector3(-0.02, -0.55, 0.05), SP: Vector3(0.04, -0.28, 0), CH: Vector3(0.04, -0.42, 0.06), HD: Vector3(0.02, 1.0, 0), H: Vector3(0.36, 0.13, 0.12), A: Vector3(0.55, 0.65, 0.55), PR: Vector3(0.6, -0.8, 0.5), HL: Vector3(-0.14, 0.04, -0.34), HP: Vector3(0.03, -0.08, 0.10), FL: Vector3(-0.12, 0.02, -0.20), FR: Vector3(0.15, 0, 0.24)}, 2],
				[0.70, {CH: Vector3(0.05, -0.50, 0.06), H: Vector3(0.37, 0.15, 0.16)}, 3],
				[0.88, {HR: Vector3(-0.10, -0.10, 0), SP: Vector3(-0.06, -0.02, 0), CH: Vector3(-0.08, -0.06, 0), HD: Vector3(0.10, 0.15, 0), H: Vector3(0.36, 0.05, -0.22), A: Vector3(0.9, 0.15, -0.4), HL: Vector3(-0.26, -0.06, -0.06), HP: Vector3(0, -0.10, -0.06), FL: Vector3(-0.12, 0.0, -0.36), FR: Vector3(0.15, 0.03, 0.22)}, 1],
				[1.0, {HR: Vector3(-0.14, 0.16, 0), SP: Vector3(-0.08, 0.10, 0), CH: Vector3(-0.10, 0.18, -0.05), HD: Vector3(0.14, -0.35, 0), H: Vector3(0.08, 0.02, -0.41), A: Vector3(-0.15, 0.0, -1), HL: Vector3(-0.32, -0.12, 0.08)}, 3],
				[1.14, {HR: Vector3(-0.12, 0.30, 0), SP: Vector3(-0.08, 0.20, 0), CH: Vector3(-0.10, 0.36, -0.06), HD: Vector3(0.14, -0.66, 0), H: Vector3(-0.20, 0.02, -0.28), A: Vector3(-0.95, 0.10, 0.1), HL: Vector3(-0.33, -0.18, 0.14)}, 2],
				[1.6, {H: Vector3(-0.22, 0.02, -0.22), A: Vector3(-0.85, 0.25, 0.4)}, 2]]
		"chain_1":
			return [
				[0.0, {HR: Vector3(-0.14, 0.16, 0), SP: Vector3(-0.08, 0.10, 0), CH: Vector3(-0.10, 0.18, -0.05), HD: Vector3(0.14, -0.35, 0), H: Vector3(0.08, 0.02, -0.41), A: Vector3(-0.15, 0.0, -1), HL: Vector3(-0.32, -0.12, 0.08), FL: Vector3(-0.12, 0, -0.36), FR: Vector3(0.15, 0.03, 0.22), HP: Vector3(0, -0.10, -0.06)}, 0],
				[0.30, {HR: Vector3(-0.10, 0.42, 0), SP: Vector3(-0.04, 0.24, 0), CH: Vector3(-0.04, 0.48, 0.05), HD: Vector3(0.10, -0.95, 0), H: Vector3(-0.21, 0.10, -0.24), A: Vector3(-0.80, 0.50, 0.35), HL: Vector3(-0.30, -0.16, 0.10), PR: Vector3(0.9, -0.2, 0.0)}, 2],
				[0.68, {HR: Vector3(-0.08, 0.50, 0), CH: Vector3(-0.02, 0.54, 0.05), H: Vector3(-0.20, 0.14, -0.20), FL: Vector3(-0.12, 0, -0.26), FR: Vector3(0.15, 0.06, 0.05), HP: Vector3(0, -0.07, 0.0)}, 3],
				[0.88, {HR: Vector3(-0.10, 0.20, 0), SP: Vector3(-0.06, 0.06, 0), CH: Vector3(-0.08, 0.14, 0), HD: Vector3(0.12, -0.30, 0), H: Vector3(-0.08, 0.08, -0.36), A: Vector3(-0.70, 0.15, -0.75), FR: Vector3(0.13, 0.0, -0.30), FL: Vector3(-0.13, 0, 0.12), HP: Vector3(0, -0.10, -0.05)}, 1],
				[1.0, {HR: Vector3(-0.12, -0.10, 0), SP: Vector3(-0.08, -0.08, 0), CH: Vector3(-0.08, -0.14, 0.04), HD: Vector3(0.14, 0.26, 0), H: Vector3(0.12, 0.06, -0.41), A: Vector3(0.15, 0.05, -1), HL: Vector3(-0.20, -0.06, -0.20)}, 3],
				[1.14, {HR: Vector3(-0.08, -0.32, 0), SP: Vector3(-0.04, -0.18, 0), CH: Vector3(-0.02, -0.36, 0.05), HD: Vector3(0.10, 0.70, 0), H: Vector3(0.37, 0.10, -0.08), A: Vector3(0.95, 0.20, 0.25), PR: Vector3(0.5, -0.6, 0.6)}, 2],
				[1.6, {H: Vector3(0.36, 0.06, 0.02), A: Vector3(0.8, 0.4, 0.4)}, 2]]
		"chain_2":
			return [
				[0.0, {HR: Vector3(-0.12, -0.10, 0), SP: Vector3(-0.08, -0.08, 0), CH: Vector3(-0.08, -0.14, 0.04), HD: Vector3(0.14, 0.26, 0), H: Vector3(0.12, 0.06, -0.41), A: Vector3(0.15, 0.05, -1), HL: Vector3(-0.20, -0.06, -0.20), FR: Vector3(0.13, 0.0, -0.30), FL: Vector3(-0.13, 0, 0.12), HP: Vector3(0, -0.10, -0.05)}, 0],
				[0.24, {HR: Vector3(-0.02, -0.30, 0), CH: Vector3(0.04, -0.30, 0.04), HD: Vector3(0.04, 0.60, 0), H: Vector3(0.37, 0.16, -0.06), A: Vector3(0.85, 0.50, 0.2), PR: Vector3(0.7, -0.2, 0.4)}, 2],
				[0.60, {HR: Vector3(0.10, -0.16, 0), SP: Vector3(0.14, -0.06, 0), CH: Vector3(0.20, -0.10, 0), HD: Vector3(-0.16, 0.30, 0), H: Vector3(0.15, 0.44, 0.02), A: Vector3(-0.1, 0.35, 0.95), HL: Vector3(-0.13, 0.30, -0.24), PR: Vector3(0.8, 0.3, -0.5), HP: Vector3(0, -0.005, 0.05), FL: Vector3(-0.13, 0.10, -0.10)}, 2],
				[0.72, {CH: Vector3(0.24, -0.10, 0), H: Vector3(0.14, 0.45, 0.05), HP: Vector3(0, 0.0, 0.02)}, 3],
				[0.90, {HR: Vector3(-0.18, 0.0, 0), SP: Vector3(-0.12, 0, 0), CH: Vector3(-0.10, 0.02, 0), HD: Vector3(0.22, 0, 0), H: Vector3(0.11, 0.34, -0.32), A: Vector3(0.0, 0.85, -0.55), HL: Vector3(-0.16, 0.10, -0.30), HP: Vector3(0, -0.10, -0.12), FL: Vector3(-0.13, 0.0, -0.42), FR: Vector3(0.14, 0.03, 0.20)}, 1],
				[1.0, {HR: Vector3(-0.32, 0.06, 0), SP: Vector3(-0.24, 0.05, 0), CH: Vector3(-0.22, 0.06, 0), HD: Vector3(0.50, -0.10, 0), H: Vector3(0.05, -0.04, -0.40), A: Vector3(0.0, -0.10, -1), HL: Vector3(-0.28, -0.12, 0.02), HP: Vector3(0, -0.17, -0.12)}, 3],
				[1.12, {HP: Vector3(0, -0.21, -0.12), H: Vector3(0.0, -0.26, -0.30), A: Vector3(-0.1, -0.75, -0.6), HL: Vector3(-0.32, -0.12, 0.14)}, 2],
				[1.7, {HP: Vector3(0, -0.16, -0.10), H: Vector3(0.05, -0.26, -0.26)}, 2]]
		"dash":
			return [
				[0.0, {HP: Vector3(0, -0.20, 0.0), HR: Vector3(-0.30, -0.30, 0), CH: Vector3(-0.05, -0.30, 0), HD: Vector3(0.30, 0.55, 0), H: Vector3(0.30, -0.10, 0.12), A: Vector3(-0.1, 0.10, -1)}, 0],
				[0.55, {HR: Vector3(-0.28, -0.52, 0), CH: Vector3(-0.05, -0.40, 0), HD: Vector3(0.30, 0.85, 0), H: Vector3(0.32, -0.04, 0.20), HL: Vector3(-0.10, 0.0, -0.36), FL: Vector3(-0.11, 0.05, -0.30), FR: Vector3(0.13, 0.02, 0.36)}, 2],
				[1.0, {HR: Vector3(-0.42, 0.22, 0), SP: Vector3(-0.10, 0.14, 0), CH: Vector3(-0.10, 0.34, 0), HD: Vector3(0.52, -0.55, 0), H: Vector3(0.10, 0.10, -0.42), A: Vector3(-0.25, 0.0, -1), HL: Vector3(-0.36, -0.02, 0.14), HP: Vector3(0, -0.20, -0.16), FL: Vector3(-0.11, 0.0, -0.58), FR: Vector3(0.13, 0.06, 0.40)}, 1],
				[1.6, {H: Vector3(0.10, 0.06, -0.38), HP: Vector3(0, -0.16, -0.12)}, 2]]
	return _fall(Vector3(0.05, 0.42, 0.03), Vector3(0, 0.4, 0.9), Vector3(0.04, -0.22, -0.34), Vector3(0, -0.85, -0.5))


static func _fall(high: Vector3, high_aim: Vector3, low: Vector3, low_aim: Vector3) -> Array:
	## The falling attack. Time runs 0 to 1 while dropping and passes 1 when she lands.
	return [
		[0.0, {HP: Vector3(0, 0, 0), HR: Vector3(0.12, 0, 0), SP: Vector3(0.12, 0, 0), CH: Vector3(0.18, 0, 0), HD: Vector3(-0.1, 0, 0), H: high, A: high_aim, PR: Vector3(0.8, 0.2, -0.4), HL: Vector3(-0.08, 0.36, -0.10), PL: Vector3(-0.8, 0.2, -0.4), FL: Vector3(-0.10, 0.22, 0.12), FR: Vector3(0.11, 0.34, 0.02), Pose.TREAD_L: Vector3(-0.8, 0, 0), Pose.TREAD_R: Vector3(-0.7, 0, 0)}, 0],
		[0.9, {HR: Vector3(0.02, 0, 0), HD: Vector3(0.20, 0, 0), FL: Vector3(-0.10, 0.10, 0.10), FR: Vector3(0.11, 0.18, -0.08)}, 0],
		[1.0, {HR: Vector3(-0.42, 0, 0), SP: Vector3(-0.22, 0, 0), CH: Vector3(-0.22, 0, 0), HD: Vector3(0.62, 0, 0), H: low, A: low_aim, HL: Vector3(-0.30, -0.02, 0.10), PL: Vector3(-0.5, 0, 1), PR: Vector3(0.5, 0, 1), HP: Vector3(0, -0.34, 0.02), FL: Vector3(-0.13, 0.0, -0.26), FR: Vector3(0.15, 0.03, 0.22), Pose.TREAD_L: Vector3.ZERO, Pose.TREAD_R: Vector3(-0.5, -0.4, 0), Pose.KNEE: Vector3(0.3, 0.4, 0)}, 3],
		[2.0, {HP: Vector3(0, -0.24, 0.02), HR: Vector3(-0.30, 0, 0)}, 2]]


static func _needles(id: String) -> Array:
	var right_back: Dictionary = {H: Vector3(0.28, -0.08, 0.12), A: Vector3(-0.15, 0.10, -1)}
	var left_back: Dictionary = {HL: Vector3(-0.28, -0.08, 0.12), AL: Vector3(0.15, 0.10, -1)}
	var right_out: Dictionary = {HR: Vector3(-0.18, 0.18, 0), SP: Vector3(-0.06, 0.12, 0), CH: Vector3(-0.06, 0.38, 0), HD: Vector3(0.2, -0.60, 0), H: Vector3(0.08, 0.08, -0.42), A: Vector3(-0.35, -0.02, -1), FL: Vector3(-0.12, 0, -0.32), FR: Vector3(0.14, 0.03, 0.22), HP: Vector3(0, -0.09, -0.06)}
	var left_out: Dictionary = {HR: Vector3(-0.18, -0.26, 0), SP: Vector3(-0.06, -0.12, 0), CH: Vector3(-0.06, -0.38, 0), HD: Vector3(0.2, 0.70, 0), HL: Vector3(-0.08, 0.10, -0.42), AL: Vector3(0.35, -0.02, -1), FL: Vector3(-0.12, 0, -0.30), FR: Vector3(0.14, 0.02, 0.18), HP: Vector3(0, -0.09, -0.07)}
	match id:
		"chain_0": return [
			[0.0, {}, 0],
			[0.50, _with(left_out, {H: Vector3(0.28, -0.04, 0.16), A: Vector3(-0.1, 0.1, -1), HL: Vector3(-0.12, 0.02, -0.34)}), 2],
			[1.0, _with(right_out, left_back), 1],
			[1.8, {H: Vector3(0.12, 0.02, -0.34)}, 2]]
		"chain_1": return [
			[0.0, _with(right_out, left_back), 0],
			[0.40, {HL: Vector3(-0.30, -0.04, 0.16)}, 2],
			[1.0, _with(left_out, right_back), 1],
			[1.8, {HL: Vector3(-0.12, 0.02, -0.34)}, 2]]
		"chain_2": return [
			[0.0, _with(left_out, right_back), 0],
			[0.45, {H: Vector3(0.36, 0.16, 0.04), A: Vector3(0.75, 0.6, -0.1), HR: Vector3(-0.10, -0.40, 0), CH: Vector3(0, -0.45, 0.05)}, 2],
			[1.0, _with(right_out, {H: Vector3(0.0, 0.02, -0.38), A: Vector3(-0.45, -0.25, -0.9), HL: Vector3(-0.26, 0.02, -0.05), AL: Vector3(-0.3, 0.6, -0.6)}), 1],
			[1.25, {H: Vector3(-0.18, -0.10, -0.24), A: Vector3(-0.9, -0.4, 0.0)}, 2],
			[1.8, {}, 3]]
		"chain_3": return [
			[0.0, _with(right_out, {H: Vector3(0.0, 0.02, -0.38), A: Vector3(-0.45, -0.25, -0.9), HL: Vector3(-0.26, 0.02, -0.05), AL: Vector3(-0.3, 0.6, -0.6)}), 0],
			[0.45, {HL: Vector3(-0.36, 0.16, 0.02), AL: Vector3(-0.75, 0.6, -0.1), H: Vector3(-0.14, -0.10, -0.24), A: Vector3(-0.9, -0.3, 0), CH: Vector3(0, 0.48, -0.05)}, 2],
			[1.0, _with(left_out, {HL: Vector3(0.0, 0.02, -0.38), AL: Vector3(0.45, -0.25, -0.9), H: Vector3(0.26, 0.0, -0.05), A: Vector3(0.3, 0.6, -0.6)}), 1],
			[1.25, {HL: Vector3(0.18, -0.10, -0.24), AL: Vector3(0.9, -0.4, 0.0)}, 2],
			[1.8, {}, 3]]
		"chain_4": return [
			[0.0, _with(left_out, {HL: Vector3(0.0, 0.02, -0.38), AL: Vector3(0.45, -0.25, -0.9), H: Vector3(0.26, 0.0, -0.05), A: Vector3(0.3, 0.6, -0.6)}), 0],
			[0.45, {HR: Vector3(0.08, 0, 0), SP: Vector3(0.12, 0, 0), CH: Vector3(0.20, 0, 0), HD: Vector3(-0.1, 0, 0), H: Vector3(0.34, 0.30, 0.10), A: Vector3(0.55, 0.75, 0.3), HL: Vector3(-0.34, 0.30, 0.10), AL: Vector3(-0.55, 0.75, 0.3), HP: Vector3(0, -0.03, 0.06), PR: Vector3(0.8, -0.5, 0.3), PL: Vector3(-0.8, -0.5, 0.3), FL: Vector3(-0.12, 0.08, -0.12)}, 2],
			[0.62, {CH: Vector3(0.24, 0, 0)}, 3],
			[1.0, {HR: Vector3(-0.34, 0, 0), SP: Vector3(-0.18, 0, 0), CH: Vector3(-0.16, 0, 0), HD: Vector3(0.50, 0, 0), H: Vector3(0.05, 0.0, -0.40), A: Vector3(-0.35, -0.10, -1), HL: Vector3(-0.05, 0.03, -0.40), AL: Vector3(0.35, -0.05, -1), HP: Vector3(0, -0.15, -0.12), FL: Vector3(-0.12, 0, -0.46), FR: Vector3(0.14, 0.04, 0.24)}, 1],
			[1.18, {H: Vector3(-0.16, -0.12, -0.28), A: Vector3(-0.9, -0.35, -0.2), HL: Vector3(0.16, -0.08, -0.28), AL: Vector3(0.9, -0.3, -0.2)}, 2],
			[1.8, {H: Vector3(-0.10, -0.16, -0.26), HL: Vector3(0.10, -0.14, -0.26)}, 2]]
		"dash": return [
			[0.0, {HP: Vector3(0, -0.20, 0), HR: Vector3(-0.35, 0, 0)}, 0],
			[0.45, {HR: Vector3(-0.30, 0, 0), H: Vector3(0.27, -0.02, 0.14), A: Vector3(-0.05, 0.05, -1), HL: Vector3(-0.27, -0.02, 0.14), AL: Vector3(0.05, 0.05, -1), HD: Vector3(0.35, 0, 0)}, 2],
			[1.0, {HR: Vector3(-0.55, 0, 0), SP: Vector3(-0.12, 0, 0), CH: Vector3(-0.05, 0, 0), HD: Vector3(0.65, 0, 0), H: Vector3(0.09, 0.10, -0.42), HL: Vector3(-0.09, 0.10, -0.42), HP: Vector3(0, -0.20, -0.18), FL: Vector3(-0.11, 0, -0.55), FR: Vector3(0.12, 0.08, 0.44)}, 1],
			[2.0, {HP: Vector3(0, -0.16, -0.12)}, 2]]
	var fall: Array = _fall(Vector3(0.16, 0.40, 0.04), Vector3(0.1, -0.35, -0.9), Vector3(0.14, -0.20, -0.33), Vector3(0.05, -0.95, -0.3))
	for q: Array in fall:
		if q[1].has(H):
			q[1][HL] = (q[1][H] as Vector3) * Vector3(-1, 1, 1)
			q[1][AL] = (q[1][A] as Vector3) * Vector3(-1, 1, 1)
	return fall


static func _spool(id: String) -> Array:
	match id:
		"chain_0": return [
			[0.0, {}, 0],
			[0.40, {HR: Vector3(0.0, -0.75, 0.04), SP: Vector3(0.02, -0.32, 0), CH: Vector3(0.02, -0.48, 0.06), HD: Vector3(0.04, 1.25, 0), H: Vector3(0.22, -0.02, 0.02), A: Vector3(0.85, 0.30, 0.55), PR: Vector3(0.4, -0.8, 0.7), HP: Vector3(0.05, -0.13, 0.12), FL: Vector3(-0.12, 0.0, -0.22), FR: Vector3(0.18, 0, 0.28)}, 2],
			[0.68, {HR: Vector3(0.02, -0.85, 0.04), CH: Vector3(0.03, -0.55, 0.06), H: Vector3(0.23, 0.0, 0.05), A: Vector3(0.75, 0.32, 0.75), HP: Vector3(0.06, -0.15, 0.14)}, 3],
			[0.86, {HR: Vector3(-0.10, -0.25, 0), SP: Vector3(-0.06, -0.06, 0), CH: Vector3(-0.06, -0.12, 0), HD: Vector3(0.14, 0.35, 0), H: Vector3(0.26, 0.0, -0.25), A: Vector3(0.95, 0.10, -0.25), HP: Vector3(0, -0.14, -0.02), FL: Vector3(-0.14, 0, -0.38)}, 1],
			[1.0, {HR: Vector3(-0.16, 0.20, 0), SP: Vector3(-0.08, 0.14, 0), CH: Vector3(-0.08, 0.24, -0.04), HD: Vector3(0.18, -0.50, 0), H: Vector3(0.06, 0.02, -0.38), A: Vector3(0.05, 0.0, -1), HP: Vector3(-0.02, -0.15, -0.08), FR: Vector3(0.18, 0.04, 0.20)}, 3],
			[1.12, {HR: Vector3(-0.12, 0.55, 0), SP: Vector3(-0.06, 0.24, 0), CH: Vector3(-0.06, 0.46, -0.05), HD: Vector3(0.12, -1.0, 0), H: Vector3(-0.18, 0.02, -0.26), A: Vector3(-0.95, 0.12, 0.05), PR: Vector3(0.9, -0.4, 0.0)}, 2],
			[1.5, {H: Vector3(-0.18, 0.06, -0.20), A: Vector3(-0.75, 0.35, 0.55)}, 2]]
		"chain_1": return [
			[0.0, {HR: Vector3(-0.16, 0.20, 0), SP: Vector3(-0.08, 0.14, 0), CH: Vector3(-0.08, 0.24, -0.04), HD: Vector3(0.18, -0.50, 0), H: Vector3(0.06, 0.02, -0.38), A: Vector3(0.05, 0.0, -1), HP: Vector3(-0.02, -0.15, -0.08), FL: Vector3(-0.14, 0, -0.38), FR: Vector3(0.18, 0.04, 0.20)}, 0],
			[0.16, {HR: Vector3(-0.08, 0.60, 0), SP: Vector3(-0.04, 0.26, 0), CH: Vector3(-0.02, 0.50, -0.05), HD: Vector3(0.10, -1.05, 0), H: Vector3(-0.17, 0.06, -0.24), A: Vector3(-0.90, 0.30, 0.25), PR: Vector3(0.9, -0.2, 0.0), HP: Vector3(-0.03, -0.12, -0.02)}, 2],
			[0.42, {HR: Vector3(0.06, 0.20, 0), SP: Vector3(0.12, 0.08, 0), CH: Vector3(0.18, 0.12, 0), HD: Vector3(-0.12, -0.35, 0), H: Vector3(0.0, 0.42, -0.10), A: Vector3(-0.25, 0.85, 0.50), PR: Vector3(0.9, 0.1, -0.3), PL: Vector3(-0.9, 0.0, -0.3), HP: Vector3(0, -0.03, 0.05), FL: Vector3(-0.14, 0, -0.20), FR: Vector3(0.14, 0, 0.18)}, 0],
			[0.66, {HR: Vector3(0.12, 0.0, 0), SP: Vector3(0.18, 0.0, 0), CH: Vector3(0.24, 0.0, 0), HD: Vector3(-0.18, 0.0, 0), H: Vector3(0.05, 0.45, 0.03), A: Vector3(0.0, 0.30, 0.95), HP: Vector3(0, 0.0, 0.05), FL: Vector3(-0.14, 0.13, -0.16)}, 0],
			[0.86, {HR: Vector3(-0.16, 0, 0), SP: Vector3(-0.12, 0, 0), CH: Vector3(-0.08, 0, 0), HD: Vector3(0.26, 0, 0), H: Vector3(0.05, 0.36, -0.30), A: Vector3(0.0, 0.90, -0.45), HP: Vector3(0, -0.12, -0.12), FL: Vector3(-0.14, 0.02, -0.44), FR: Vector3(0.14, 0.04, 0.22)}, 1],
			[1.0, {HR: Vector3(-0.42, 0, 0), SP: Vector3(-0.28, 0, 0), CH: Vector3(-0.26, 0, 0), HD: Vector3(0.66, 0, 0), H: Vector3(0.04, -0.12, -0.36), A: Vector3(0.0, 0.42, -1), PR: Vector3(0.6, 0, 1), PL: Vector3(-0.6, 0, 1), HP: Vector3(0, -0.26, -0.12), FL: Vector3(-0.14, 0, -0.44)}, 3],
			[1.10, {HP: Vector3(0, -0.23, -0.12), H: Vector3(0.04, -0.09, -0.35)}, 2],
			[1.6, {HP: Vector3(0, -0.24, -0.11)}, 0]]
		"dash": return [
			[0.0, {HP: Vector3(0, -0.20, 0), HR: Vector3(-0.25, -0.40, 0), H: Vector3(0.24, -0.06, 0.0), A: Vector3(0.9, 0.10, 0.4)}, 0],
			[0.30, {HR: Vector3(-0.12, -0.70, 0), CH: Vector3(0, -0.50, 0), HD: Vector3(0.1, 1.1, 0), H: Vector3(0.24, 0.0, 0.02), A: Vector3(0.85, 0.15, 0.6), HP: Vector3(0, -0.15, 0)}, 2],
			# One whole turn with the reel at arm's length.
			[0.70, {Pose.ROLL: Vector3(0, PI, 0), HR: Vector3(-0.10, -0.20, 0), CH: Vector3(0, -0.10, 0), HD: Vector3(0.1, 0.4, 0), H: Vector3(0.18, 0.03, -0.32), A: Vector3(0.75, 0.05, -0.65), FL: Vector3(-0.12, 0.05, -0.16), FR: Vector3(0.14, 0.0, 0.14)}, 1],
			[1.0, {Pose.ROLL: Vector3(0, TAU - 0.05, 0), HR: Vector3(-0.14, 0.12, 0), CH: Vector3(-0.05, 0.20, 0), HD: Vector3(0.18, -0.30, 0), H: Vector3(0.06, 0.03, -0.38), A: Vector3(0.0, 0.0, -1), FL: Vector3(-0.14, 0, -0.34), FR: Vector3(0.18, 0.02, 0.22), HP: Vector3(0, -0.16, -0.05)}, 3],
			[1.25, {Pose.ROLL: Vector3(0, TAU, 0), HR: Vector3(-0.12, 0.45, 0), CH: Vector3(-0.05, 0.40, 0), HD: Vector3(0.12, -0.80, 0), H: Vector3(-0.17, 0.02, -0.26), A: Vector3(-0.95, 0.12, 0.05)}, 2],
			[1.8, {}, 2]]
	return _fall(Vector3(0.05, 0.44, 0.0), Vector3(0, 0.55, 0.85), Vector3(0.04, -0.14, -0.35), Vector3(0, 0.42, -1))


static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate()
	out.merge(b, true)
	return out
