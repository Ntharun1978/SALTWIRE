class_name GustLane
extends Node3D
## A strip of floor where the wind blows in gusts. Socks flatten and white lines stream 2 s before each one.
## The wind runs along local -Z. It pushes Iri more slowly than she runs, and a shelter stops it.

enum Phase {CALM, WARN, BLOW}

var size: Vector2
var spec: Dictionary = Data.file("fights_r1")["gust"]
var when: Callable
## Answers true for places behind cover.
var sheltered: Callable
var phase: Phase = Phase.CALM
var clock: float = 0.0
var gusts: int = 0
## 0 in calm air, 1 in a full gust. Banners and socks read this.
var strength: float = 0.0
var _mat: ShaderMaterial
var _floor: MeshInstance3D
var _socks: Array[Node3D] = []
var _run: float = 0.0


static func make(across: float, along: float, active: Callable = Callable(), cover: Callable = Callable()) -> GustLane:
	var g: GustLane = GustLane.new()
	g.size = Vector2(across, along)
	g.when = active
	g.sheltered = cover
	return g


func _ready() -> void:
	_floor = MeshInstance3D.new()
	var p: PlaneMesh = PlaneMesh.new()
	p.size = size
	_floor.mesh = p
	_floor.position.y = 0.14
	_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = Art.own("gust")
	_mat.set_shader_parameter("size", size)
	_floor.material_override = _mat
	add_child(_floor)


func add_sock(at: Vector3, height: float = 3.0) -> void:
	## A pole and a striped sock at a local place.
	var pole: MeshKit = MeshKit.new()
	pole.cyl(at, at + Vector3.UP * height, 0.07, 0.05, Art.c("wood"), 6)
	pole.ball(at + Vector3.UP * height, Vector3.ONE * 0.1, Art.c("brass"), 6, 4)
	add_child(pole.node())
	var hinge: Node3D = Node3D.new()
	hinge.position = at + Vector3.UP * (height - 0.15)
	var k: MeshKit = MeshKit.new()
	FoldKit.sock(k, 1.7, Art.c("fold_plum"), Art.c("cream"))
	var m: MeshInstance3D = k.node()
	hinge.add_child(m)
	add_child(hinge)
	_socks.append(hinge)


func wind() -> Vector3:
	return -global_basis.z.normalized()


func active() -> bool:
	return not when.is_valid() or when.call()


func warning_left() -> float:
	return float(spec["warn_s"]) - clock if phase == Phase.WARN else 0.0


func holds(at: Vector3) -> bool:
	var p: Vector3 = to_local(at)
	return absf(p.x) < size.x / 2.0 and absf(p.z) < size.y / 2.0 and p.y > -1.0 and p.y < 4.0


func _physics_process(delta: float) -> void:
	var on: bool = active()
	clock = clock + delta if on else 0.0
	if not on:
		phase = Phase.CALM
	match phase:
		Phase.CALM:
			if clock >= float(spec["calm_s"]):
				_enter(Phase.WARN)
				if App.world.player.global_position.distance_to(global_position) < size.length():
					Audio.play("salt_crackle", global_position, 0.6)
		Phase.WARN:
			if clock >= float(spec["warn_s"]):
				_enter(Phase.BLOW)
				gusts += 1
		Phase.BLOW:
			if clock >= float(spec["blow_s"]):
				_enter(Phase.CALM)
			elif holds(App.world.player.global_position):
				_push(App.world.player, delta)
	strength = move_toward(strength, {Phase.CALM: 0.0, Phase.WARN: 0.55, Phase.BLOW: 1.0}[phase], delta * 2.5)


func _enter(next: Phase) -> void:
	phase = next
	clock = 0.0


func _push(p: Player, delta: float) -> void:
	if p.state in [Player.State.SKIFF, Player.State.TALK, Player.State.DOWN, Player.State.CLIMB, Player.State.MANTLE]:
		return
	if sheltered.is_valid() and sheltered.call(p.global_position):
		return
	p.move_and_collide(wind() * float(spec["push"]) * delta)


func _process(delta: float) -> void:
	_run += delta * lerpf(0.3, 2.4, strength)
	_floor.visible = strength > 0.02
	_mat.set_shader_parameter("strength", strength)
	_mat.set_shader_parameter("clock", _run)
	for i: int in _socks.size():
		# A sock hangs in calm air, trembles in the warning and lies flat in the gust.
		var droop: float = lerpf(1.25, 0.04, smoothstep(0.0, 0.5, strength))
		_socks[i].rotation = Vector3(-droop + sin(_run * 9.0 + i) * 0.07 * (0.4 + strength), sin(_run * 3.0 + i * 2.0) * 0.12, 0)
