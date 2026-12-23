class_name CopySide
extends Node3D
## One half of phase 2: three balconies on one wall, the platform with its drum, the cooling wheel and the net below.
## Everything comes down on chains when it is needed and goes back up afterwards.

var side: int = 1
var launch: ThreadRing
var ledges: Array[ThreadRing] = []
var flags: Array[MeshInstance3D] = []
var panel: ThreadRing
var wheel: ThreadRing
var vent: Updraft
var down: float = 0.0
var goal: float = 0.0
var vent_on: bool = false
var broken: float = 0.0
var spin: float = 0.0
var _phase: CopyPhase
var _parts: Array[Node3D] = []
var _shapes: Array[CollisionShape3D] = []
var _roller: Node3D
var _barrel: MeshInstance3D
var _roller_mat: ShaderMaterial
var _wheel_spin: Node3D
var _hot: MeshInstance3D
var _halo: MeshInstance3D
var _net: MeshInstance3D
var _bounce: float = 0.0


static func make(which: int, phase: CopyPhase) -> CopySide:
	var s: CopySide = CopySide.new()
	s.side = which
	s._phase = phase
	return s


func deck_at() -> Vector3:
	return SortingHall.local("DRUM_%d" % side)


func ledge_at(i: int) -> Vector3:
	return SortingHall.local("LEDGE_%d_%d" % [side, i + 1])


func inward() -> float:
	## +1 where the machine lies to the east, -1 on the other side.
	return 1.0 if side == 1 else -1.0


func drum_at() -> Vector3:
	return deck_at() + Vector3(1.1 * inward(), 0, -1.0)


func panel_at() -> Vector3:
	return deck_at() + Vector3(-0.5 * inward(), 0, 1.9)


func _ready() -> void:
	var names: Array = [1, 2, 3].map(func(i: int) -> String: return "LEDGE_%d_%d" % [side, i])
	launch = RegistrarPhase.ring("LAUNCH_%d" % side, "bridge", names, "bird", self, SortingHall.local("LAUNCH_%d" % side))
	launch.needs_rootline = true
	launch.enabled = func() -> bool: return _phase.may_launch(side)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1 << 10
	body.collision_mask = 0
	add_child(body)
	for i: int in 3:
		var n: Node3D = _part(ledge_at(i))
		var k: MeshKit = MeshKit.new(70 + i)
		CopyArt.ledge(k)
		k.push(Transform3D(Basis.IDENTITY, Vector3(-1.5 * inward(), 0, 0.6 - i * 0.6)))
		CopyArt.flag_pole(k)
		k.pop()
		n.add_child(k.node())
		var f: MeshInstance3D = CopyArt.flag(Art.c("teal"))
		n.add_child(f)
		f.position = Vector3(-1.5 * inward(), 2.55, 0.6 - i * 0.6)
		f.rotation.y = -0.5 if side == 1 else PI + 0.5
		flags.append(f)
		var r: ThreadRing = RegistrarPhase.ring(names[i], "bridge", [], "bird", n, Geo.flat(SortingHall.local("LAUNCH_%d" % side) - ledge_at(i)).normalized() * 1.85)
		r.enabled = func() -> bool: return _phase.may_launch(side)
		ledges.append(r)
		_shapes.append(SortingHall._cylinder(body, ledge_at(i) + Vector3.DOWN * 0.2, 2.0, 0.4))
	vent = Updraft.make("heat", 1.9, 6.0)
	vent.enabled = func() -> bool: return vent_on
	add_child(vent)
	_build_deck(body)
	var w: Node3D = _part(SortingHall.local("WHEEL_%d" % side))
	_wheel_spin = Node3D.new()
	w.add_child(_wheel_spin)
	var wk: MeshKit = MeshKit.new(75)
	CopyArt.cooling_wheel(wk)
	_wheel_spin.add_child(wk.node(null, false))
	_wheel_spin.position.y = 1.4
	wheel = RegistrarPhase.ring("WHEEL_%d" % side, "signal", [], "wheel", w, Vector3(0, 0, 1.2))
	wheel.enabled = func() -> bool: return _phase.panel_live(side)
	panel = RegistrarPhase.ring("PANEL_%d" % side, "signal", ["WHEEL_%d" % side], "wheel", self, panel_at())
	panel.is_source = true
	panel.enabled = func() -> bool: return _phase.panel_live(side)
	var net: MeshKit = MeshKit.new(76)
	CopyArt.net(net, 6.4)
	_net = net.node(null, false)
	add_child(_net)
	_net.position = Vector3(-9.6 * inward(), 0, -3.0)
	pose(0.0)


func _part(at: Vector3) -> Node3D:
	var n: Node3D = Node3D.new()
	add_child(n)
	n.set_meta("home", at)
	_parts.append(n)
	return n


func _build_deck(body: StaticBody3D) -> void:
	var n: Node3D = _part(deck_at())
	var k: MeshKit = MeshKit.new(74)
	CopyArt.deck(k)
	k.push(Transform3D(Basis(Vector3.UP, 0.5 * inward()), drum_at() - deck_at()))
	CopyArt.drum(k)
	k.pop()
	k.push(Transform3D(Basis.IDENTITY, panel_at() - deck_at() + Vector3(0, 0, 0.5)))
	CopyArt.hot_panel(k)
	k.pop()
	n.add_child(k.node(null, false))
	var hot: MeshKit = MeshKit.new(78)
	CopyArt.hot_bars(hot)
	_hot = hot.node(Art.own("hall_glow"), false)
	_hot.position = panel_at() - deck_at() + Vector3(0, 0, 0.5)
	n.add_child(_hot)
	_halo = HallArt.halo(Color(1.0, 0.62, 0.36, 0.5), 3.4)
	_halo.position = _hot.position + Vector3.UP
	n.add_child(_halo)
	_roller_mat = Art.own("solid")
	_roller = Node3D.new()
	_barrel = CopyArt.roller().node(_roller_mat)
	_roller.add_child(_barrel)
	_roller.position = drum_at() - deck_at() + Vector3.UP * 1.45
	_roller.rotation.y = 0.5 * inward()
	n.add_child(_roller)
	_shapes.append(SortingHall._cylinder(body, deck_at() + Vector3.DOWN * 0.25, 2.95, 0.5))
	_shapes.append(SortingHall._box(body, drum_at() + Vector3.UP * 1.2, Vector3(2.7, 2.4, 1.9), Basis(Vector3.UP, 0.5 * inward())))


func flash(v: float) -> void:
	_roller_mat.set_shader_parameter("flash", v)


func bounce() -> void:
	_bounce = 1.0


func set_flag(i: int, wind: float) -> void:
	flags[i].mesh.surface_get_material(0).set_shader_parameter("wind", wind)


func pose(delta: float) -> void:
	## Slides the scenery on its chains and turns the drum.
	down = move_toward(down, goal, delta * 0.8)
	var ease: float = smoothstep(0.0, 1.0, down)
	visible = down > 0.0
	for n: Node3D in _parts:
		n.position = n.get_meta("home") + Vector3.UP * (1.0 - ease) * 14.0
	for s: CollisionShape3D in _shapes:
		if s.disabled != (down < 1.0):
			s.set_deferred("disabled", down < 1.0)
	_net.position.y = lerpf(-1.0, 0.0, ease) + sin(_bounce * 18.0) * _bounce * 0.3
	_bounce = move_toward(_bounce, 0.0, delta * 1.5)
	_barrel.rotation.x += delta * (2.6 if broken <= 0.0 else 0.0)
	_roller.position.y = drum_at().y - deck_at().y + 1.45 - 0.45 * broken
	_roller.rotation.z = 0.32 * broken
	_wheel_spin.rotation.z += delta * spin
	spin = move_toward(spin, 0.4, delta * 2.0)
	var hot: bool = _phase.panel_live(side)
	_hot.mesh.surface_get_material(0).set_shader_parameter("power", 1.0 if hot else 0.25)
	_halo.visible = hot
