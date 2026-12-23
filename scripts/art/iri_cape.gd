class_name IriCape
extends MeshInstance3D
## The short vermilion cape: a small cloth simulation that hugs the shoulders and comes to a point behind.

const COLS: int = 13
const ROWS: int = 7
## Where the cloth starts and ends around the neck, in degrees. 0 is her right side, 90 the front, -90 the back.
const FROM: float = 56.0
const TO: float = -236.0
const FULL_DRAG_SPEED: float = 6.0
## The sheet that is drawn has this many cells. The shader lays it over the simulated points.
const FINE: Vector2i = Vector2i(34, 14)

var rig: HumanRig
## 0 hangs, 1 is stretched between her hands as a sail.
var spread: float = 0.0
var wind: Vector3 = Vector3(0.25, 0, 0.12)
var _home: PackedVector3Array = []
var _pin: PackedFloat32Array = []
var _at: PackedVector3Array = []
var _was: PackedVector3Array = []
var _down: PackedFloat32Array = []
var _over: PackedFloat32Array = []
var _time: float = 0.0
var _origin: Vector3 = Vector3.ZERO
var _fresh: bool = true
var _shown: PackedVector3Array = []


func _init(r: HumanRig) -> void:
	rig = r
	mesh = _sheet()
	# The shader moves every point, so the box around the cloth is fixed and roomy.
	custom_aabb = AABB(Vector3(-1.6, -0.6, -1.6), Vector3(3.2, 3.2, 3.2))
	var m: ShaderMaterial = Art.own("cape")
	PeopleParts.dress(m)
	m.set_shader_parameter("tint", Art.vermilion())
	material_override = m
	reline()
	Events.quest_completed.connect(func(_id: String) -> void: reline())
	_cut()


func reline() -> void:
	## The gardener's gift is a straw-coloured lining, pale enough never to look like the thread.
	var gift: bool = QuestBook.has_grant("cape_lining_yellow")
	material_override.set_shader_parameter("inside", Art.c("straw").darkened(0.12) if gift else Art.vermilion().darkened(0.42))


func _cut() -> void:
	## The pattern, measured from the chest bone.
	var chest: Vector3 = rig.rest[HumanRig.CHEST]
	for j: int in ROWS:
		for i: int in COLS:
			var u: float = float(i) / (COLS - 1)
			var a: float = deg_to_rad(lerpf(FROM, TO, u))
			var behind: float = maxf(-sin(a), 0.0)
			var side: float = absf(cos(a))
			var neck: Vector3 = HumanParts.around([1.292, 0.082, 0.074, 0.082, 0.008], a)
			var tip: Vector3 = HumanParts.around([1.215 + 0.050 * side * side, 0.177, 0.112, 0.108, 0.008], a, 0.0, 0.85)
			# The hem: elbow length at the sides, a long point behind.
			var hem: float = lerpf(1.075, 0.70, pow(behind, 1.8)) + 0.03 * maxf(sin(a), 0.0)
			var flare: float = lerpf(1.13, 1.20, behind)
			var low: Vector3 = Vector3(tip.x * flare * lerpf(1.0, 0.92, behind), hem, tip.z * lerpf(1.05, 1.45, behind) + 0.01)
			var p: Vector3
			if j == 0:
				p = neck
			elif j == 1:
				p = neck.lerp(tip, 0.58) + Vector3(0, 0.018 * side, 0)
			elif j == 2:
				p = tip
			else:
				p = tip.lerp(low, float(j - 2) / (ROWS - 3))
			_home.append(p - chest)
			var pin: float = 1.0 if j < 1 else (0.9 if j == 1 else (0.4 if j == 2 else 0.0))
			# Held flat under the reel.
			if behind > 0.86 and p.y > 1.02:
				pin = 1.0
			_pin.append(pin)
	for j: int in ROWS:
		for i: int in COLS:
			var k: int = j * COLS + i
			_down.append(_home[k].distance_to(_home[k - COLS]) if j > 0 else 0.0)
			_over.append(_home[k].distance_to(_home[k - 1]) * 1.02 if i > 0 else 0.0)
	_at = _home.duplicate()
	_was = _home.duplicate()
	_shown = _home.duplicate()


func tick(delta: float) -> void:
	var body: Transform3D = (get_parent() as Node3D).global_transform
	var chest: Transform3D = body * rig.bone_at(HumanRig.CHEST)
	var moved: Vector3 = chest.origin - _origin
	_origin = chest.origin
	if _fresh or moved.length() > 1.2:
		_fresh = false
		for k: int in _home.size():
			_at[k] = chest * _home[k]
			_was[k] = _at[k]
		_draw_cloth(body)
		return
	_time += delta
	# Beyond a run, and in long falls, the air carries the cloth along so it never turns inside out.
	var speed: float = moved.length() / maxf(delta, 0.001)
	var carry: Vector3 = Vector3(moved.x, 0, moved.z) * clampf(1.0 - FULL_DRAG_SPEED / maxf(speed, 0.1), 0.0, 1.0) + Vector3(0, moved.y * 0.72, 0)
	var keep: float = pow(0.955, delta * 60.0)
	var pull: Vector3 = Vector3(0, -9.8, 0) * delta * delta
	var gust: float = 0.35 + minf(speed, 9.0) * 0.55
	for k: int in _at.size():
		var home: Vector3 = chest * _home[k]
		if _pin[k] >= 1.0:
			_at[k] = home
			_was[k] = home
			continue
		var now: Vector3 = _at[k] + carry
		var sway: float = sin(_time * (3.0 + speed * 1.1) + k * 0.9) * gust
		var blow: Vector3 = (wind * (1.0 + 0.6 * sin(_time * 1.7 + k * 0.3)) + chest.basis.z * sway * 0.35 + chest.basis.x * sway * 0.22) * delta * delta
		var next: Vector3 = now + (now - _was[k] - carry) * keep + pull + blow
		_was[k] = now
		_at[k] = next.lerp(home, _pin[k] * 0.6) if _pin[k] > 0.0 else next
	if spread > 0.0:
		_sail(body, chest)
	else:
		for step: int in 2:
			_tighten()
			_collide(body)
	_draw_cloth(body)


func _sail(body: Transform3D, chest: Transform3D) -> void:
	## The cloth runs from hand to hand along the arms and trails to a point behind her.
	var line: PackedVector3Array = [body * rig.spot[HumanRig.HAND_R], body * rig.spot[HumanRig.FORE_R], body * rig.spot[HumanRig.ARM_R], chest * Vector3(0, 0.17, 0.09), body * rig.spot[HumanRig.ARM_L], body * rig.spot[HumanRig.FORE_L], body * rig.spot[HumanRig.HAND_L]]
	var k: float = smoothstep(0.0, 1.0, spread)
	for i: int in COLS:
		var u: float = float(i) / (COLS - 1)
		var f: float = u * 6.0
		var edge: Vector3 = line[int(f)].lerp(line[mini(int(f) + 1, 6)], f - int(f))
		var side: float = absf(u * 2.0 - 1.0)
		var long: float = lerpf(0.86, 0.10, pow(side, 1.25))
		for j: int in ROWS:
			var t: float = float(j) / (ROWS - 1)
			var belly: float = sin(PI * minf(t * 0.75 + 0.12, 1.0)) * 0.13 * (1.0 - side * 0.6)
			var flap: float = sin(_time * 19.0 - t * 5.0 + u * 9.0) * 0.016 * t
			# Under the reel in the middle, then clear of the jacket.
			var close: float = 0.012 + 0.050 * smoothstep(0.10, 0.24, side) + 0.165 * smoothstep(0.12, 0.36, long * t)
			var out: float = lerpf(close, 0.045 + belly, smoothstep(0.20, 0.55, side)) + flap * minf(side * 3.0 + long * t, 1.0)
			var want: Vector3 = edge + chest.basis.y * (0.035 - long * t) + chest.basis.z * out
			var n: int = j * COLS + i
			_at[n] = _at[n].lerp(want, k)
			_was[n] = _was[n].lerp(want, k)


func _tighten() -> void:
	for k: int in range(COLS, _at.size()):
		# Down the cloth: the upper point barely gives.
		var d: Vector3 = _at[k] - _at[k - COLS]
		var l: float = d.length()
		if _pin[k] < 1.0:
			if l > _down[k]:
				var fix: Vector3 = d * (1.0 - _down[k] / l)
				_at[k] -= fix * 0.85
				if _pin[k - COLS] < 0.5:
					_at[k - COLS] += fix * 0.15
			elif l < _down[k] * 0.8:
				_at[k] += d * (_down[k] * 0.8 / maxf(l, 0.001) - 1.0) * 0.5
		if k % COLS > 0:
			var e: Vector3 = _at[k] - _at[k - 1]
			var m: float = e.length()
			var want: float = _over[k]
			if m > want or m < want * 0.72:
				var fix: Vector3 = e * (1.0 - (want if m > want else want * 0.72) / maxf(m, 0.001)) * 0.45
				if _pin[k] < 1.0:
					_at[k] -= fix
				if _pin[k - 1] < 1.0:
					_at[k - 1] += fix


func _collide(body: Transform3D) -> void:
	var chest: Transform3D = body * rig.bone_at(HumanRig.CHEST)
	var hips: Transform3D = body * rig.bone_at(HumanRig.HIPS)
	var to_chest: Transform3D = chest.affine_inverse()
	var to_hips: Transform3D = hips.affine_inverse()
	var arms: PackedVector3Array = [body * rig.spot[HumanRig.ARM_L], body * rig.spot[HumanRig.FORE_L], body * rig.spot[HumanRig.ARM_R], body * rig.spot[HumanRig.FORE_R]]
	var legs: PackedVector3Array = [body * rig.spot[HumanRig.THIGH_L], body * rig.spot[HumanRig.SHIN_L], body * rig.spot[HumanRig.THIGH_R], body * rig.spot[HumanRig.SHIN_R]]
	for k: int in range(COLS, _at.size()):
		if _pin[k] >= 1.0:
			continue
		var p: Vector3 = _at[k]
		var q: Vector3 = to_chest * p
		if q.y > -0.14:
			q = _outside(q, Vector2(0.142, 0.108))
			p = chest * q
		else:
			q = to_hips * p
			q = _outside(q, Vector2(lerpf(0.200, 0.140, clampf(q.y / 0.13, 0.0, 1.0)), lerpf(0.180, 0.112, clampf(q.y / 0.13, 0.0, 1.0))))
			p = hips * q
		var s: int = 0 if k % COLS > COLS / 2.0 else 2
		p = _off_bone(p, arms[s], arms[s + 1], 0.074)
		if p.y < legs[s].y + 0.05:
			p = _off_bone(p, legs[s], legs[s + 1], 0.098)
		_at[k] = p


static func _outside(q: Vector3, r: Vector2) -> Vector3:
	var d: float = sqrt(q.x * q.x / (r.x * r.x) + q.z * q.z / (r.y * r.y))
	return Vector3(q.x / d, q.y, q.z / d) if d < 1.0 and d > 0.001 else q


static func _off_bone(p: Vector3, a: Vector3, b: Vector3, r: float) -> Vector3:
	var ab: Vector3 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var d: Vector3 = p - (a + ab * t)
	var l: float = d.length()
	return p + d * (r / l - 1.0) if l < r and l > 0.001 else p


func _draw_cloth(body: Transform3D) -> void:
	var back: Transform3D = body.affine_inverse()
	for k: int in _at.size():
		_shown[k] = back * _at[k]
	(material_override as ShaderMaterial).set_shader_parameter("cloth", _shown)


static func _sheet() -> ArrayMesh:
	## The outside, the lining and the edge that joins them, as places on the cloth.
	var p: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var side: PackedVector2Array = []
	var index: PackedInt32Array = []
	var row: int = FINE.x + 1
	var all: int = row * (FINE.y + 1)
	for layer: int in 2:
		for j: int in FINE.y + 1:
			for i: int in row:
				uv.append(Vector2(float(i) / FINE.x, float(j) / FINE.y))
				side.append(Vector2(layer, 0))
				p.append(Vector3(uv[-1].x, 1.0 - uv[-1].y, layer))
		for j: int in range(1, FINE.y + 1):
			for i: int in range(1, row):
				var k: int = layer * all + j * row + i
				if layer == 0:
					index.append_array([k - row - 1, k, k - row, k - row - 1, k - 1, k])
				else:
					index.append_array([k - row - 1, k - row, k, k - row - 1, k, k - 1])
	var rim: PackedInt32Array = []
	for j: int in FINE.y + 1:
		rim.append(j * row)
	for i: int in range(1, row):
		rim.append(FINE.y * row + i)
	for j: int in range(FINE.y - 1, -1, -1):
		rim.append(j * row + FINE.x)
	for i: int in range(1, rim.size()):
		var a: int = rim[i - 1]
		var b: int = rim[i]
		index.append_array([a, a + all, b, b, a + all, b + all])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = p
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = side
	arrays[Mesh.ARRAY_INDEX] = index
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
