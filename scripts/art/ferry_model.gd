class_name FerryModel
extends Node3D
## A small village ferry with a striped awning and a destination board.

func _ready() -> void:
	var k: MeshKit = MeshKit.new(9)
	var rows: Array[PackedVector3Array] = []
	for i: int in 9:
		var t: float = i / 8.0
		var z: float = lerpf(-4.2, 4.0, t)
		var w: float = 1.5 * pow(sin(clampf(t * 0.82 + 0.13, 0.0, 1.0) * PI), 0.45)
		rows.append(PackedVector3Array([Vector3(-w, 1.0 + 0.25 * absf(t - 0.5), z), Vector3(-w * 0.85, 0.2, z), Vector3(0, -0.45, z), Vector3(w * 0.85, 0.2, z), Vector3(w, 1.0 + 0.25 * absf(t - 0.5), z)]))
	k.grid(rows, [Art.c("teal"), Art.c("cream"), Art.c("cream"), Art.c("teal")], false, true)
	rows.reverse()
	k.grid(rows, [Art.c("wood"), Art.c("wood"), Art.c("wood"), Art.c("wood")], false, true)
	k.box(Vector3(0, 0.55, 0), Vector3(2.5, 0.08, 6.6), Art.c("wood_light"))
	for x: float in [-1.15, 1.15]:
		for z: float in [-2.0, 0.2, 2.4]:
			k.cyl(Vector3(x, 0.6, z), Vector3(x, 2.7, z), 0.05, 0.05, Art.c("wood_dark"), 6)
	for i: int in 10:
		var z: float = -2.4 + i * 0.52
		var c: Color = Art.c("teal") if i % 2 else Art.c("cream")
		k.sheet(Vector3(-1.5, 2.55, z), Vector3(-1.5, 2.55, z + 0.52), Vector3(0, 3.0, z + 0.52), Vector3(0, 3.0, z), c)
		k.sheet(Vector3(0, 3.0, z), Vector3(0, 3.0, z + 0.52), Vector3(1.5, 2.55, z + 0.52), Vector3(1.5, 2.55, z), c)
	k.box(Vector3(0, 2.35, -2.5), Vector3(1.7, 0.4, 0.08), Art.c("paper"))
	k.box(Vector3(-0.8, 0.85, 1.0), Vector3(0.5, 0.5, 2.6), Art.c("wood"))
	k.box(Vector3(0.8, 0.85, 1.0), Vector3(0.5, 0.5, 2.6), Art.c("wood"))
	add_child(k.node())
