class_name ThreadRing
extends Node3D
## One brass ring. Rings with the same etching can be linked.

## "bridge", "signal", "rope" or "shade".
var kind: String = "bridge"
var ring_id: String = ""
var partners: Array[String] = []
var etch: String = "ring"
## Signal links only. True for the side that sends the pulse.
var is_source: bool = false
var needs_rootline: bool = false
var needs_shade: bool = false
## Set when a link through this pair becomes a permanent road, such as BR_A_SHORTCUT.
var bridge_id: String = ""
var enabled: Callable = Callable()
var spin: Node3D
var lit: float = 0.0
var _mat: ShaderMaterial


static func make(id: String, link_kind: String, with: Array, symbol: String = "ring") -> ThreadRing:
	var r: ThreadRing = ThreadRing.new()
	r.ring_id = id
	r.name = id
	r.kind = link_kind
	r.partners.assign(with)
	r.etch = symbol
	return r


func _ready() -> void:
	add_to_group("rings")
	spin = Node3D.new()
	spin.position.y = float(Data.file("feel_r1")["thread"]["ring_height"])
	add_child(spin)
	var k: MeshKit = MeshKit.new()
	_mat = Art.own("ring")
	_mat.render_priority = MistBanks.OVER
	k.ring(Vector3.ZERO, Vector3.BACK, 0.62, 0.085, Art.signal_yellow(), 22, 6)
	Etch.draw(k, etch, 0.34, Art.signal_yellow())
	spin.add_child(k.node(_mat, false))
	if kind != "signal" or not is_source:
		var post: MeshKit = MeshKit.new()
		post.lathe([Vector2(0.36, 0.0), Vector2(0.36, 0.10), Vector2(0.24, 0.13), Vector2(0.11, 0.22), Vector2(0.075, 0.48), Vector2(0.13, 0.58), Vector2(0.0, 0.64)], 9, [Art.c("stone_dark"), Art.c("stone"), Art.mat("brass_dark", Art.BRASS), Art.mat("brass", Art.BRASS), Art.mat("brass", Art.BRASS), Art.mat("brass", Art.BRASS)])
		if needs_rootline:
			for i: int in 5:
				var a: float = TAU * i / 5.0
				post.tube(PackedVector3Array([Vector3(cos(a) * 0.5, 0, sin(a) * 0.5), Vector3(cos(a + 0.8) * 0.3, 0.5, sin(a + 0.8) * 0.3), Vector3(cos(a + 1.8) * 0.7, 1.3, sin(a + 1.8) * 0.2)]), [0.07, 0.05, 0.02], 5, [Art.c("leaf")])
		add_child(post.node())


func anchor() -> Vector3:
	return spin.global_position


func usable() -> bool:
	return is_inside_tree() and is_visible_in_tree() and (not enabled.is_valid() or enabled.call())


func _process(delta: float) -> void:
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if viewer != null:
		var to: Vector3 = Geo.flat(viewer.global_position - global_position)
		if to.length() > 0.1:
			spin.global_rotation.y = atan2(to.x, to.z)
	lit = move_toward(lit, 0.0, delta * 3.0)
	_mat.set_shader_parameter("lit", lit)
	_mat.set_shader_parameter("live", 1.0 if usable() else 0.25)
