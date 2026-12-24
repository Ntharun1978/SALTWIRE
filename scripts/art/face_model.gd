class_name FaceModel
extends MeshInstance3D
## A face that moves: skin, eyes, lashes, teeth and tongue of one person, made of a real human head by tools/people/make_face.py.
## Every movement is a change of shape of its own, so that eyes shut, lips part and brows rise the way muscles draw them.

## All movements a face can make, in the order the engine keeps them.
const DOES: Array[String] = ["blink", "wide", "squint", "up", "worry", "stern", "smile", "frown", "press", "open", "round", "spread", "sneer"]
## What a face shows for each mood. Speech and blinks come on top.
const MOODS: Dictionary = {
	"calm": {},
	"glad": {"smile": 0.85, "squint": 0.25, "up": 0.10},
	"soft": {"smile": 0.35, "worry": 0.12},
	"worry": {"worry": 1.15, "frown": 0.45},
	"sad": {"worry": 0.95, "frown": 0.80, "squint": 0.20},
	"stern": {"stern": 0.90, "press": 0.35},
	"angry": {"stern": 1.45, "press": 0.55, "sneer": 0.45, "squint": 0.20, "frown": 0.20},
	"laugh": {"smile": 1.05, "squint": 0.50, "up": 0.15, "open": 0.14},
	"wry": {"smile": 0.45, "squint": 0.28, "up": 0.18},
	"curious": {"up": 0.60, "wide": 0.18, "worry": 0.12},
	"grave": {"stern": 0.42, "worry": 0.35, "press": 0.22, "frown": 0.20},
	"startled": {"up": 0.75, "wide": 0.80, "open": 0.35, "worry": 0.30},
	"effort": {"stern": 0.90, "squint": 0.45, "spread": 0.35},
	"pain": {"stern": 1.10, "squint": 0.90, "spread": 0.75, "worry": 0.50, "sneer": 0.40},
}
## What speech moves, in the order of Speech.LETTERS.
const LIPS: Array[String] = ["open", "round", "spread", "press"]
## How quickly a feeling settles on the face, and how quickly lips move in speech, in shares per second.
const SETTLE: float = 7.0
const SPEECH: float = 26.0
## Beyond this distance in metres nobody can see a mouth move.
const FAR: float = 24.0

var gaze: Vector2 = Vector2.ZERO
## Movements this person always makes a little: a friendly mouth, sleepy lids.
var rest: Dictionary = {}
var _now: PackedFloat32Array = []
var _goal: PackedFloat32Array = []
var _talk: float = 0.0
var _mood: String = "calm"
## While a line is on the screen the lips follow its words. Otherwise act() moves them.
var _speech: Speech = Speech.new()
var _reading: bool = false


static func make(shape: ArrayMesh, skin_of: Dictionary, rig: HumanRig) -> FaceModel:
	## `skin_of` names the "sheet" of the skin and gives the colours of "brow" and "roots", how much hair ("crown") and how much
	## beard ("beard") shows on the skin, and the look of the face at "rest".
	var f: FaceModel = FaceModel.new()
	f.mesh = shape
	var m: ShaderMaterial = Art.own("face")
	m.set_shader_parameter("relief", load("res://assets/people/%s_a.png" % skin_of["sheet"]))
	m.set_shader_parameter("touch", load("res://assets/people/%s_b.png" % skin_of["sheet"]))
	m.set_shader_parameter("coils", load("res://assets/people/coils.png"))
	m.set_shader_parameter("grain", load("res://assets/people/grain.png"))
	m.set_shader_parameter("brow_colour", skin_of["brow"])
	m.set_shader_parameter("root_colour", skin_of.get("roots", skin_of["brow"]))
	m.set_shader_parameter("crown", skin_of.get("crown", 1.0))
	m.set_shader_parameter("beard", skin_of.get("beard", 0.0))
	# Skin first: the soft ends of hair mix with it.
	m.render_priority = -1
	f.material_override = m
	f.rest = skin_of.get("rest", {})
	f._now.resize(DOES.size())
	f._goal.resize(DOES.size())
	rig.add_child(f)
	f.skeleton = NodePath("..")
	f.skin = rig.create_skin_from_rest_transforms()
	f.show_now({})
	return f


static func shape(id: String, paint: Dictionary, place: Transform3D, shift: PackedVector3Array = [], light: PackedVector3Array = [], more: PackedStringArray = [], share: float = 1.0) -> ArrayMesh:
	## The mesh of a face with its movements. `shift` and `light` make a shared net one person's, `more` are beards and curls on it.
	var q: Dictionary = PeopleParts.get_part(id)
	var p: PackedVector3Array = (q["p"] as PackedVector3Array).duplicate()
	for i: int in shift.size():
		p[i] += shift[i]
	var n: PackedVector3Array = (light if not light.is_empty() else q["n"] as PackedVector3Array).duplicate()
	var lists: Array[PackedInt32Array] = [q["i0"], q["i1"], q["i2"]]
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_TANGENT] = q["t"]
	a[Mesh.ARRAY_COLOR] = _tone(q, paint)
	a[Mesh.ARRAY_TEX_UV] = q["uv"]
	a[Mesh.ARRAY_TEX_UV2] = q["uv2"]
	a[Mesh.ARRAY_CUSTOM0] = q["info"]
	a[Mesh.ARRAY_BONES] = q["b"]
	a[Mesh.ARRAY_WEIGHTS] = q["w"]
	for extra: String in more:
		var e: Dictionary = PeopleParts.get_part(extra)
		var from: int = p.size()
		var by: PackedVector3Array = FolkFace.follow(e, shift)
		var at: PackedVector3Array = (e["p"] as PackedVector3Array).duplicate()
		for i: int in at.size():
			at[i] += by[i]
		p.append_array(at)
		n.append_array(e["n"])
		for pair: Array in [[Mesh.ARRAY_TANGENT, "t"], [Mesh.ARRAY_TEX_UV, "uv"], [Mesh.ARRAY_TEX_UV2, "uv2"], [Mesh.ARRAY_CUSTOM0, "info"], [Mesh.ARRAY_BONES, "b"], [Mesh.ARRAY_WEIGHTS, "w"]]:
			a[pair[0]] = a[pair[0]] + e[pair[1]]
		a[Mesh.ARRAY_COLOR] = a[Mesh.ARRAY_COLOR] + _tone(e, paint)
		for k: int in 3:
			var list: PackedInt32Array = (e["i%d" % k] as PackedInt32Array).duplicate()
			for i: int in list.size():
				list[i] += from
			lists[k] = lists[k] + list
	p = place * p
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = lists[0]
	var out: ArrayMesh = ArrayMesh.new()
	var moved: Array[Array] = []
	for key: String in DOES:
		out.add_blend_shape(key)
		var by: PackedVector3Array = q["morphs"]["do_" + key]
		var turn: PackedVector3Array = q["morphs"]["turn_" + key]
		var all: PackedVector3Array = by.duplicate()
		for extra: String in more:
			all.append_array(FolkFace.follow(PeopleParts.get_part(extra), by))
		all = Transform3D(place.basis, Vector3.ZERO) * all
		var at: PackedVector3Array = p.duplicate()
		var facing: PackedVector3Array = n.duplicate()
		for i: int in at.size():
			at[i] += all[i]
		for i: int in turn.size():
			if turn[i] != Vector3.ZERO:
				facing[i] = (facing[i] + turn[i]).normalized()
		moved.append([at, facing, a[Mesh.ARRAY_TANGENT]])
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var lods: Dictionary = {SkinKit.LOD_ERROR[0] * share: lists[1], SkinKit.LOD_ERROR[1] * share: lists[2]}
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, moved, lods, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


static func _tone(q: Dictionary, paint: Dictionary) -> PackedColorArray:
	var paints: PackedColorArray = []
	for slot: String in q["slots"]:
		paints.append(paint[slot])
	var tone: PackedColorArray = (q["c"] as PackedColorArray).duplicate()
	var slot_of: PackedByteArray = q["slot"]
	for i: int in tone.size():
		tone[i] *= paints[slot_of[i]]
	return tone


func feel(mood: String) -> void:
	_mood = mood if MOODS.has(mood) else "calm"


func say(words: String) -> void:
	## The lips follow these words. Empty for somebody who listens with a still mouth.
	_reading = true
	_speech.say(words)


func hush() -> void:
	## The conversation is over.
	_reading = false
	_speech.say("")
	feel("calm")


func show_now(shapes: Dictionary) -> void:
	## Puts movements on the face at once, for pictures and tests.
	for i: int in DOES.size():
		_now[i] = float(shapes.get(DOES[i], 0.0)) + float(rest.get(DOES[i], 0.0))
		set_blend_shape_value(i, _now[i])


func act(shut: float, look_at: Vector2, brow: float, mouth: float, delta: float) -> void:
	## `shut` 0 open to 1 closed, `brow` -1 stern to 1 raised, `mouth` how loudly the person speaks or breathes, 0 to 1.
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_squared_to(global_position) > FAR * FAR:
		return
	var mood: Dictionary = MOODS[_mood]
	_talk += delta * (5.0 + 3.0 * sin(_talk * 0.31))
	for i: int in DOES.size():
		_goal[i] = float(mood.get(DOES[i], 0.0)) + float(rest.get(DOES[i], 0.0))
	_add("up", maxf(brow, 0.0))
	_add("stern", maxf(-brow, 0.0))
	if _reading:
		var lips: Array = _speech.step(delta)
		for i: int in LIPS.size():
			_add(LIPS[i], lips[i])
	elif mouth > 0.01:
		# Lips travel between open, round and spread, never through the same row of shapes twice.
		var a: float = 0.5 + 0.5 * sin(_talk * 2.3)
		var b: float = 0.5 + 0.5 * sin(_talk * 1.37 + 1.0)
		_add("open", mouth * (0.35 + 0.65 * a))
		_add("round", mouth * 0.75 * maxf(b * 1.6 - 0.6, 0.0))
		_add("spread", mouth * 0.55 * maxf(0.7 - b * 1.4, 0.0))
	var slow: float = 1.0 - exp(-SETTLE * delta)
	var fast: float = 1.0 - exp(-SPEECH * delta)
	for i: int in DOES.size():
		var goal: float = minf(_goal[i], 1.15)
		_now[i] = lerpf(_now[i], goal, fast if DOES[i] in LIPS else slow)
	# A blink is faster than any feeling, and narrow eyes have less far to go.
	var sleepy: float = rest.get("blink", 0.0)
	var lid: float = lerpf(sleepy, 1.0, shut) * (1.0 - 0.45 * _now[2])
	for i: int in DOES.size():
		var v: float = lid if i == 0 else _now[i]
		if absf(get_blend_shape_value(i) - v) > 0.002:
			set_blend_shape_value(i, v)
	if gaze.distance_squared_to(look_at) > 0.00001:
		gaze = gaze.lerp(look_at, 1.0 - exp(-30.0 * delta))
		(material_override as ShaderMaterial).set_shader_parameter("gaze", gaze)


func _add(key: String, much: float) -> void:
	_goal[DOES.find(key)] += much


func flash(much: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("flash", much)
