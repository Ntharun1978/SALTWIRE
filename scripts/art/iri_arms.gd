class_name IriArms
extends Node3D
## The three weapons and the flask. Each is built once with its grip at the origin and its working end along +Y.

## Where the trail starts and ends along each weapon.
const REACH: Dictionary = {"shuttle": [0.14, 0.62], "needles": [0.16, 0.80], "spool": [0.42, 0.90]}

var rig: HumanRig
var held: Dictionary = {}
var trails: Array[SwingTrail] = [SwingTrail.new(), SwingTrail.new()]
## 0 is put away, 1 is in hand.
var drawn: float = 0.0
var _shown: String = ""
var _pop: float = 1.0


func _init(r: HumanRig) -> void:
	rig = r
	var mat: ShaderMaterial = Art.shader("figure")
	held["shuttle"] = [_from(IriWeapons.shuttle().mesh(mat))]
	var needle: ArrayMesh = IriWeapons.needle().mesh(mat)
	held["needles"] = [_from(needle), _from(needle)]
	held["spool"] = [_from(IriWeapons.great_spool().mesh(mat))]
	held["flask"] = [_from(IriWeapons.flask().mesh(mat))]
	for t: SwingTrail in trails:
		add_child(t)


func _from(m: ArrayMesh) -> MeshInstance3D:
	var n: MeshInstance3D = MeshInstance3D.new()
	n.mesh = m
	n.visible = false
	add_child(n)
	return n


func swap_pop() -> void:
	_pop = 0.0


func tick(id: String, want_drawn: bool, slicing: bool, drinking: bool, hidden: bool, delta: float) -> void:
	if id != _shown:
		_shown = id
		_pop = 0.0
	_pop = move_toward(_pop, 1.0, delta / 0.20)
	drawn = move_toward(drawn, 1.0 if want_drawn else 0.0, delta / (0.07 if want_drawn else 0.22))
	var size: float = 1.0 if _pop >= 1.0 else maxf(_spring(_pop), 0.02)
	for key: String in held:
		for n: MeshInstance3D in held[key]:
			n.visible = (key == id and not hidden) or (key == "flask" and drinking)
	var hands: Array[Transform3D] = [rig.palm_r, rig.palm_l]
	var ease_in: float = smoothstep(0.0, 1.0, drawn)
	for i: int in held[id].size():
		var now: Transform3D = hands[i]
		if drawn < 1.0 and id != "spool":
			var home: Transform3D = _sheath(id, i)
			now = Transform3D(Basis(home.basis.get_rotation_quaternion().slerp(now.basis.get_rotation_quaternion(), ease_in)), home.origin.lerp(now.origin, ease_in))
		held[id][i].transform = now.scaled_local(Vector3.ONE * size)
	if drinking:
		held["flask"][0].transform = rig.palm_r
	var world: Transform3D = (get_parent() as Node3D).global_transform
	for i: int in 2:
		var hand: Transform3D = world * hands[i]
		trails[i].feed(hand * Vector3(0, REACH[id][0], 0), hand * Vector3(0, REACH[id][1], 0), slicing and i < held[id].size(), delta)


static func _spring(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0) * cos(t * 7.0)


func _sheath(id: String, i: int) -> Transform3D:
	## Where a weapon hangs when it is not in hand: on the right hip.
	var hip: Transform3D = rig.bone_at(HumanRig.HIPS)
	if id == "shuttle":
		return hip * Transform3D(Basis.from_euler(Vector3(PI - 0.45, 0.2, 0.10)), Vector3(0.198, 0.115, -0.035))
	return hip * Transform3D(Basis.from_euler(Vector3(PI - 0.55 - i * 0.16, 0, 0.13)), Vector3(0.200 + i * 0.022, 0.11, -0.06 + i * 0.03))
