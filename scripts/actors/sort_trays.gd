class_name SortTrays
extends Node3D
## The furniture of phase 1: three trays with signs, a loose lead on each and the receivers across the room.

var leads: Array[ThreadRing] = []
var slots: Array[ThreadRing] = []


static func at(i: int) -> Vector3:
	return SortingHall.local("TRAY_" + RegistrarModel.EMBLEMS[i].to_upper())


static func turn(i: int) -> float:
	## The sign stands on the machine's side of the tray and looks at whoever comes from the door.
	return [0.75, 0.0, -0.75][i]


func setup(live: Callable) -> void:
	## `live` says whether the lead of tray i can be threaded now.
	var k: MeshKit = MeshKit.new(51)
	for i: int in 3:
		var symbol: String = RegistrarModel.EMBLEMS[i]
		var tag: String = symbol.to_upper()
		k.push(Transform3D(Basis(Vector3.UP, turn(i)), at(i)))
		HallArt.tray(k, symbol, Vector3(-3.5, 0, 0.2) if i == 1 else Vector3(0, 0, -3.1))
		k.pop()
		var slot: ThreadRing = RegistrarPhase.ring("SLOT_" + tag, "signal", [], symbol, self, SortingHall.local("SLOT_" + tag))
		slot.enabled = live.bind(i)
		slots.append(slot)
		var lead: ThreadRing = RegistrarPhase.ring("LEAD_" + tag, "signal", ["SLOT_" + tag], symbol, self, at(i) + Vector3(0, 1.2, 0))
		lead.is_source = true
		lead.enabled = live.bind(i)
		leads.append(lead)
	add_child(k.node(null, false))
