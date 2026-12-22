class_name KilnCommons
extends Node3D
## The annealing chamber once Glassmother is free: everybody's kiln. Benches of mended bowls, two potters and a line of washing.

var region: RegionKiln


func _ready() -> void:
	var c: Vector3 = region.pt("GB_ARENA") + Vector3.UP * 0.06
	var k: MeshKit = MeshKit.new(31)
	for q: Array in [[-6.4, 8.8, 0.65], [-8.6, -6.6, -0.75], [7.6, 9.6, -0.6]]:
		var at: Vector3 = c + Vector3(q[0], 0, q[1])
		k.at(at, q[2])
		k.box(Vector3(0, 0.78, 0), Vector3(3.4, 0.10, 0.95), Art.mat("wood_light", Art.PLANK))
		for x: float in [-1.4, 1.4]:
			k.box(Vector3(x, 0.38, 0), Vector3(0.16, 0.76, 0.8), Art.c("wood_dark"))
		for i: int in 5:
			k.push(Transform3D(Basis(Vector3.UP, i * 2.1), Vector3(-1.3 + i * 0.65, 0.84, 0.12 * sin(i * 2.3))))
			KilnParts.bowl(k, Art.c(["glass_pale", "glass_light", "sea_glass", "cream", "lilac"][i]), "real")
			k.pop()
		k.pop()
		for i: int in 3:
			PropKit.crate(k, at + Basis(Vector3.UP, q[2]) * Vector3(2.5, 0.4 * float(i / 2), -0.4 + 0.9 * (i % 2)), 0.7, i * 0.4)
	add_child(k.node())
	for n: Array in [["Villager 2", -5.6, 7.4, 2.4], ["Villager 5", 6.4, 8.2, -2.2]]:
		add_child(Npc.make(n[0], c + Vector3(n[1], 0, n[2]), n[3], "work"))


func show_open(on: bool) -> void:
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
