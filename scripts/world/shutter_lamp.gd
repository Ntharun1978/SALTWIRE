class_name ShutterLamp
extends Node3D
## One of Una's lamps. A lit open palm means yes. A shutter crossed by a bar means wait.
## Knock, leave the spool alone while the bar is up, and the hand appears.

signal answered
signal rushed

enum Sign {DARK, BARRED, PALM}

## Seconds a knock has to wait, and how long the palm then stays open. Zero keeps it open.
var wait_s: float = 2.0
var open_s: float = 0.0
var shown: Sign = Sign.DARK
var waiting: bool = false
var clock: float = 0.0
var _open: float = 0.0
var _barred: float = 0.0
var _glow: ShaderMaterial
var _slats: MultiMesh
var _bar: Node3D
var _hand: Node3D
var _light: OmniLight3D


static func make(tall: float = 1.7, size: float = 1.0, lit: bool = true) -> ShutterLamp:
	## `tall` is the height of the lamp's middle. Zero hangs it on a wall.
	var l: ShutterLamp = ShutterLamp.new()
	l._build(tall, size, lit)
	l._apply()
	return l


func _build(tall: float, size: float, lit: bool) -> void:
	var wood: Color = Art.c("shutter")
	var dark: Color = Art.c("shutter_dark")
	var head: Node3D = Node3D.new()
	head.position.y = tall
	head.scale = Vector3.ONE * size
	add_child(head)
	var k: MeshKit = MeshKit.new(11)
	if tall > 0.0:
		k.cyl(Vector3(0, -tall / size, -0.12), Vector3(0, -0.6, -0.12), 0.1, 0.07, Art.c("brass_dark"), 7)
		k.box(Vector3(0, -tall / size + 0.08, -0.12), Vector3(0.7, 0.16, 0.6), Art.c("reef_dark"))
	k.box(Vector3(0, 0, -0.2), Vector3(1.12, 1.36, 0.1), Art.c("reef_dark"))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.58 * s, 0, -0.05), Vector3(0.1, 1.44, 0.34), Art.c("brass"))
		k.box(Vector3(0, 0.7 * s, -0.05), Vector3(1.26, 0.1, 0.36), Art.c("brass"))
		k.box(Vector3(0.58 * s, 0, 0.16), Vector3(0.12, 0.2, 0.1), Art.c("brass_dark"))
	k.cone_roof(Vector3(0, 0.76, -0.05), Vector3(1.2, 0.3, 0.3), dark, 0.12)
	head.add_child(k.node())
	_glow = Art.own("lampglass")
	_hand = Node3D.new()
	_hand.position.z = -0.1
	head.add_child(_hand)
	var h: MeshKit = MeshKit.new()
	h.jitter = 0.0
	h.box(Vector3(0, 0, -0.03), Vector3(1.04, 1.28, 0.02), Art.c("lampwarm").darkened(0.45))
	draw_hand(h, 1.0, Art.c("lampglow"))
	_hand.add_child(h.node(_glow, false))
	var m: MeshKit = MeshKit.new()
	m.box(Vector3.ZERO, Vector3(1.03, 0.205, 0.035), Color.WHITE)
	_slats = MultiMesh.new()
	_slats.transform_format = MultiMesh.TRANSFORM_3D
	_slats.use_colors = true
	_slats.mesh = m.commit()
	_slats.instance_count = 6
	for i: int in 6:
		_slats.set_instance_color(i, wood if i % 2 else wood.lightened(0.06))
	var blind: MultiMeshInstance3D = MultiMeshInstance3D.new()
	blind.multimesh = _slats
	blind.custom_aabb = AABB(Vector3(-0.6, -0.8, -0.2), Vector3(1.2, 1.7, 0.5))
	blind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(blind)
	_bar = Node3D.new()
	var b: MeshKit = MeshKit.new(2)
	b.box(Vector3(0, 0, 0.17), Vector3(1.5, 0.17, 0.1), Art.c("coral"))
	b.box(Vector3(0, 0, 0.23), Vector3(0.24, 0.24, 0.05), Art.c("brass"))
	_bar.add_child(b.node(null, false))
	head.add_child(_bar)
	if lit:
		_light = OmniLight3D.new()
		_light.light_color = Art.c("lampwarm")
		_light.omni_range = 6.5
		_light.position = Vector3(0, tall, 0.9)
		_light.light_energy = 0.0
		add_child(_light)


static func draw_hand(k: MeshKit, r: float, col: Color) -> void:
	## An open palm, facing forward.
	k.ball(Vector3(0, -0.2, 0) * r, Vector3(0.21, 0.24, 0.025) * r, col, 12, 6)
	k.box(Vector3(0, -0.44, 0) * r, Vector3(0.2, 0.16, 0.04) * r, col)
	for i: int in 4:
		var x: float = (i - 1.5) * 0.112
		var long: float = [0.4, 0.5, 0.47, 0.34][i]
		var tip: Vector3 = Vector3(x * 1.35, -0.1 + long, 0) * r
		k.tube(PackedVector3Array([Vector3(x, -0.12, 0) * r, tip, tip + Vector3(0, 0.035, 0) * r]), [0.05 * r, 0.044 * r, 0.02 * r], 6, [col])
	k.tube(PackedVector3Array([Vector3(-0.14, -0.26, 0) * r, Vector3(-0.29, -0.1, 0) * r, Vector3(-0.34, 0.0, 0) * r]), [0.06 * r, 0.05 * r, 0.025 * r], 6, [col])


func show_sign(next: Sign, loud: bool = true) -> void:
	if next == shown:
		return
	shown = next
	clock = 0.0
	waiting = false
	if loud and is_inside_tree():
		if next == Sign.PALM:
			Audio.play("palm_lamp", global_position)
		elif next == Sign.BARRED:
			Audio.play("shutter_close", global_position)


func snap() -> void:
	## Jumps to the shown sign without moving parts.
	_open = 1.0 if shown == Sign.PALM else 0.0
	_barred = 1.0 if shown == Sign.BARRED else 0.0
	_apply()


func knock() -> void:
	if shown == Sign.PALM:
		return
	Audio.play("knock", global_position)
	if not waiting:
		show_sign(Sign.BARRED)
	waiting = true
	clock = 0.0


func _physics_process(delta: float) -> void:
	clock += delta
	if waiting:
		if Input.is_action_pressed("thread"):
			if clock > 0.25:
				Audio.play("thread_fail", global_position)
				rushed.emit()
			clock = 0.0
		elif clock >= wait_s:
			show_sign(Sign.PALM)
			answered.emit()
	elif shown == Sign.PALM and open_s > 0.0 and clock >= open_s:
		show_sign(Sign.BARRED)


func _process(delta: float) -> void:
	var open: float = move_toward(_open, 1.0 if shown == Sign.PALM else 0.0, delta * 3.2)
	var barred: float = move_toward(_barred, 1.0 if shown == Sign.BARRED else 0.0, delta * 4.5)
	if open != _open or barred != _barred or waiting:
		_open = open
		_barred = barred
		_apply()


func _apply() -> void:
	for i: int in _slats.instance_count:
		var at: Vector3 = Vector3(0, lerpf(-0.525 + i * 0.21, 0.56 + i * 0.012, _open), 0.04 + i * 0.008 * _open)
		_slats.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, 1.2 * sin(_open * PI)), at))
	_bar.position.y = lerpf(0.95, 0.0, _barred * _barred)
	_bar.rotation.z = lerpf(0.5, 0.32, _barred)
	_bar.visible = _barred > 0.02
	var warm: float = _open + (0.25 + 0.15 * sin(clock * 6.0) if waiting else 0.0)
	_glow.set_shader_parameter("power", 0.25 + 0.95 * warm)
	if _light != null:
		_light.light_energy = 1.5 * warm
		_light.visible = warm > 0.02
