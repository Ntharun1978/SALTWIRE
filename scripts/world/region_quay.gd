class_name RegionQuay
extends Region
## Spindle Quay: the post office, the canal, the market, the pier and the dock.

func _init() -> void:
	area = "quay"


func ring_spec() -> Dictionary:
	return {
		"CANAL_RING_E": ["bridge", "ring", "BR_H_CANAL"], "CANAL_RING_W": ["bridge", "ring", "BR_H_CANAL"],
		"BUOY_RING": ["signal", "bell", ""], "BELL_RING": ["signal", "bell", ""],
	}


func berth() -> Dictionary:
	return {"pos": enu(-59.2, 12, 0), "yaw": 0.0, "step": enu(-54.6, 12, 1.0)}


func _layout() -> void:
	var stone: Color = Art.c("stone")
	var dark: Color = Art.c("stone_dark")
	# East block: the post office terrace at 3 m and the canal street at 2 m.
	solids.block(enu(9.5, -2, 1.0), Vector3(35, 4, 48), dark, 0.0, true, stone)
	solids.block(enu(-11.5, -2, 0.0), Vector3(7.2, 4, 48), dark, 0.0, true, stone)
	solids.plank(enu(-7.8, 0, 3.02), enu(-11.4, 0, 2.0), 7.0, stone, 0.5)
	solids.plank(enu(-7.8, 14, 3.02), enu(-11.4, 14, 2.0), 3.0, stone, 0.5)
	# West block: market and pier.
	solids.block(enu(-36.6, 8, 0.0), Vector3(23.2, 4, 44), dark, 0.0, true, stone)
	solids.plank(enu(-47.9, 12, 2.0), enu(-50.6, 12, 1.02), 5.0, Art.c("wood_light"))
	solids.block(enu(-52.6, 12, 0.5), Vector3(8.4, 1.0, 8), Art.c("wood"), 0.0, true, Art.c("wood_light"))
	solids.plank(enu(-47.9, 20.4, 2.0), enu(-50.6, 20.4, 1.02), 3.0, Art.c("wood_light"))
	solids.block(enu(-53.4, 20.4, 0.5), Vector3(7.4, 1.0, 3.6), Art.c("wood"), 0.0, true, Art.c("wood_light"))
	solids.block(enu(-50, 28.4, 0.5), Vector3(5.4, 5.0, 5.4), dark, 0.0, true, stone)
	# Ladders out of the canal and the harbour.
	add_child(Ladder.make(enu(-15.05, 4, -1.4), 3.4, Vector3.LEFT))
	add_child(Ladder.make(enu(-24.95, 4, -1.4), 3.4, Vector3.RIGHT))
	add_child(Ladder.make(enu(-56.9, 9.4, -1.4), 2.4, Vector3.LEFT))
	# The post office: back wall, counter side walls and columns that carry a high roof.
	solids.block(enu(1, 8.2, 6.0), Vector3(20, 6, 0.6), Art.c("plaster"), 0.0, false)
	solids.block(enu(11.2, 3, 6.0), Vector3(0.6, 6, 11), Art.c("plaster"), 0.0, false)
	for e: float in [-8.0, -1.0, 6.0, 11.0]:
		solids.kit.cyl(enu(e, -6.2, 3), enu(e, -6.2, 8.8), 0.34, 0.28, Art.c("stone_warm"), 10)
		solids.pillar(enu(e, -6.2, 3), 5.8, 0.36)
	solids.kit.cyl(enu(-8, 1.6, 3), enu(-8, 1.6, 8.8), 0.34, 0.28, Art.c("stone_warm"), 10)
	solids.pillar(enu(-8, 1.6, 3), 5.8, 0.36)


func _dress() -> void:
	solids.kit.push(Transform3D(Basis.IDENTITY, enu(1.4, 1.0, 9.0)))
	solids.kit.box(Vector3.ZERO, Vector3(21, 0.5, 16), Art.c("wood"))
	solids.kit.cone_roof(Vector3(0, 0.25, 0), Vector3(21, 4.4, 16), Art.c("roof"), 0.8)
	solids.kit.pop()
