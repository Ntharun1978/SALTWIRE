class_name IriModel
extends Node3D
## Iri Sen. Body in iri_body, motion in iri_anim, cape in iri_cape, weapons in iri_arms.

var rig: HumanRig
var anim: IriAnim
var cape: IriCape
var arms: IriArms
var skin_mesh: MeshInstance3D
var face: FaceModel
var _flash: float = 0.0


func _ready() -> void:
	var body: IriBody = IriBody.new()
	rig = body.build()
	add_child(rig)
	face = body.face
	skin_mesh = rig.dress(body.kit, Art.own("figure"))
	set_meta("triangles", body.kit.triangles())
	rig.hold(Pose.new())
	cape = IriCape.new(rig)
	add_child(cape)
	arms = IriArms.new(rig)
	add_child(arms)
	anim = IriAnim.new(self, rig)


func cue(id: String) -> void:
	## jump, land, lift, dodge, strike_1 to strike_5, strike_dash, strike_drop, swap, hurt, drink, cast, down.
	anim.cue(id)
	if id == "swap":
		arms.swap_pop()
	elif id == "hurt":
		_flash = 1.0


func animate(p: Node, delta: float) -> void:
	anim.tick(p, delta)
	cape.spread = anim.glide
	cape.tick(delta)
	var free: bool = anim.mode in ["swim", "climb", "skiff", "talk", "mantle", "glide", "down", "drink"]
	var ready_to_fight: bool = not free and anim.is_armed() and not anim.mode in ["cast", "dodge"]
	arms.tick(anim.weapon, ready_to_fight, anim.slicing(), anim.mode == "drink", free and anim.weapon == "spool", delta)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 6.0, 0.0)
		(skin_mesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("flash", _flash * 0.35)
		face.flash(_flash * 0.35)
