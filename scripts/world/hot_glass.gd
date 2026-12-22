class_name HotGlass
extends Node3D
## Molten glass that warns before it burns. A pool runs through cool, hissing and hot by itself.
## The river waits for a foot, hisses for the same two seconds, then burns.

enum Phase {COOL, HISS, HOT}

var region: RegionKiln
var phase: Phase = Phase.COOL
var time: float = 0.0
var size: Vector2 = Vector2(9, 4.5)
var is_river: bool = false
var tune: Dictionary = Data.file("fights_r1")["hot_glass"]
var _mat: ShaderMaterial
var _edge: FloorMark
var _steam: CPUParticles3D
var _heat: float = 0.0


static func pool(of: RegionKiln, area_size: Vector2, start: float) -> HotGlass:
	var g: HotGlass = HotGlass.new()
	g.region = of
	g.size = area_size
	g.time = start
	return g


static func river(of: RegionKiln) -> HotGlass:
	var g: HotGlass = HotGlass.new()
	g.region = of
	g.is_river = true
	return g


func _ready() -> void:
	add_to_group("hot_glass")
	_steam = Steam.make(26, 1.1, 1.3)
	add_child(_steam)
	if is_river:
		return
	_mat = KilnGlass.material(0.25, 0.35)
	var line: Array = []
	for i: int in 9:
		var x: float = (i / 8.0 - 0.5) * size.x
		var at: Vector3 = to_global(Vector3(x, 0, 0))
		line.append(Vector4(at.x, at.y, at.z, size.y / 2.0 * (0.72 + 0.28 * sin(PI * i / 8.0))))
	var n: MeshInstance3D = MeshInstance3D.new()
	n.mesh = GlassRibbon.sheet(line, region.terrain, 0.1)
	n.material_override = _mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.top_level = true
	add_child(n)
	n.global_transform = Transform3D.IDENTITY
	_edge = FloorMark.make("lane", Vector2(size.y + 0.8, size.x))
	add_child(_edge)
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_steam.emission_box_extents = Vector3(size.x / 2.0, 0.1, size.y / 2.0)


func holds(at: Vector3) -> bool:
	if at.y > region.terrain.height_at(at) + 0.42:
		return false
	if is_river:
		return region.glass.river_gap(at) < 0.0
	var p: Vector3 = to_local(at)
	return absf(p.x) < size.x / 2.0 - 0.3 and absf(p.z) < size.y / 2.0 - 0.15


func is_burning() -> bool:
	return phase == Phase.HOT


func _go(next: Phase) -> void:
	phase = next
	time = 0.0
	var near: bool = global_position.distance_to(App.world.player.global_position) < 26.0
	if next == Phase.HISS and near:
		Audio.play("glass_hiss", global_position)


func _physics_process(delta: float) -> void:
	time += delta
	var player: Player = App.world.player
	var hot: bool = region.is_hot()
	var on: bool = hot and holds(player.global_position) and player.state != Player.State.TALK
	if is_river:
		_run_river(on, player)
	elif not hot:
		phase = Phase.COOL
		time = 0.0
	else:
		var length: float = float(tune[["cool_s", "hiss_s", "hot_s"][phase]])
		if time >= length:
			_go((phase + 1) % 3 as Phase)
	if on and phase == Phase.HOT:
		player.combat.hurt_field(delta)
	_show(delta)


func _run_river(on: bool, player: Player) -> void:
	if on:
		global_position = player.global_position
		if phase == Phase.COOL:
			_go(Phase.HISS)
		elif phase == Phase.HISS and time >= float(tune["hiss_s"]):
			_go(Phase.HOT)
	elif phase != Phase.COOL and (not region.is_hot() or player.is_on_floor()):
		_go(Phase.COOL)


func _show(delta: float) -> void:
	_steam.emitting = phase == Phase.HISS or (is_river and phase == Phase.HOT)
	if is_river:
		return
	var goal: float = 1.0 if phase == Phase.HOT else 0.55 * time / float(tune["hiss_s"]) if phase == Phase.HISS else 0.0
	_heat = move_toward(_heat, goal, delta * (2.5 if goal > _heat else 0.9))
	_mat.set_shader_parameter("heat", _heat)
	_edge.visible = phase == Phase.HISS
	if _edge.visible:
		_edge.show_at(global_position + Vector3.UP * 0.12, global_rotation.y + PI / 2.0, time / float(tune["hiss_s"]))
