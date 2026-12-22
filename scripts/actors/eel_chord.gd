class_name EelChord
extends RefCounted
## The Eel's chord: three raised keys, three jets of water, one after the other where Iri stood.

var eel: LocksmithEel
var spots: Array[Vector3] = []


func _init(owner: LocksmithEel) -> void:
	eel = owner


func run() -> void:
	var tune: Dictionary = eel.tune
	var tell: float = eel.slow(tune["chord_tell_s"])
	var gap: float = tune["chord_gap_s"]
	var p: Player = eel.world.player
	if spots.size() < 3 and eel.time >= spots.size() * gap:
		spots.append(eel.course.ground_spot(p.global_position, 5.2))
		if spots.size() > 1:
			Audio.play("reed_1", spots[-1], 1.0 + 0.2 * spots.size())
	eel.model.raised = clampi(int(eel.time / gap), 0, 2) * 2 + 1
	for i: int in spots.size():
		var t: float = (eel.time - i * gap) / tell
		eel.water.circle(i, spots[i], tune["chord_r"], t)
		if t >= 1.0 and not eel.water.has_jet(i):
			eel.water.jet(i, spots[i])
			Audio.play("dodge", spots[i], 0.6)
			if Geo.flat_distance(p.global_position, spots[i]) < float(tune["chord_r"]) and p.global_position.y < eel.arena_centre.y + 1.4:
				p.combat.hurt("light")
	if eel.time >= tell + 2.0 * gap + float(tune["chord_rest_s"]):
		eel.go(Boss.State.PATTERN)
