extends Node
## Everybody has a face of their own, every spoken line has a mood, and lips follow the words.

const FAR_SKIN: float = 0.0005


func _shape(id: String) -> PackedVector3Array:
	return FolkFace.shape(PersonModel.look_for(id))


func test_every_line_has_a_mood_for_speaker_and_listener() -> String:
	var moods: Dictionary = Data.file("moods")
	for s: Dictionary in Data.file("dialogue")["scenes"]:
		if not moods.has(s["id"]):
			return "%s has no moods" % s["id"]
		var each: PackedStringArray = str(moods[s["id"]]).split(" ")
		if each.size() != s["lines"].size():
			return "%s has %d moods for %d lines" % [s["id"], each.size(), s["lines"].size()]
		for i: int in each.size():
			for mood: String in Feelings.of(s["id"], i):
				if not FaceModel.MOODS.has(mood):
					return "%s knows no mood %s" % [s["id"], mood]
	return ""


func test_named_people_have_their_own_face() -> String:
	var seen: Dictionary = {}
	for id: String in Data.file("people_looks_r1")["looks"]:
		if not PeopleParts.get_part(FolkFace.PART)["morphs"].has("who_" + FolkFace.key(id)):
			return "%s has no face" % id
		var d: PackedVector3Array = _shape(id)
		for other: String in seen:
			var worst: float = 0.0
			for i: int in range(0, d.size(), 7):
				worst = maxf(worst, d[i].distance_to(seen[other][i]))
			if worst < 0.004:
				return "%s looks like %s" % [id, other]
		seen[id] = d
	return ""


func test_strangers_keep_one_face_of_their_own_kind() -> String:
	for i: int in 12:
		var look: Dictionary = PersonModel.look_for("crowd %d" % i)
		var mix: Dictionary[String, float] = FolkFace.shares(look)
		if mix != FolkFace.shares(look):
			return "a stranger's face changed"
		var all: float = 0.0
		for who: String in mix:
			all += mix[who]
		if not is_equal_approx(all, 1.0) or mix.is_empty():
			return "shares add up to %f" % all
		if FolkFace.kind(look) in ["child", "woman"] and look.get("beard", "") != "" and FolkFace.kind(look) == "child":
			return "a child with a beard"
	return ""


func test_hair_and_hats_sit_outside_the_skin() -> String:
	## Every hat has to clear the head it sits on.
	var face: Dictionary = PeopleParts.get_part(FolkFace.PART)
	for id: String in ["Dev", "Venn", "Sailor", "Nurse", "Daughter", "Lio"]:
		var shift: PackedVector3Array = _shape(id)
		var fit: Transform3D = FolkFace.hat(shift)
		var hat: Dictionary = PeopleParts.get_part("hat_cap")
		var top: float = -1.0
		for q: Vector3 in hat["p"]:
			top = maxf(top, (fit * q).y)
		for i: int in shift.size():
			if (face["p"] as PackedVector3Array)[i].y + shift[i].y > top + FAR_SKIN:
				return "%s's head comes through the cap" % id
	return ""


func test_lips_follow_the_words_and_come_to_rest() -> String:
	var s: Speech = Speech.new()
	s.say("Oh, mama.")
	var opened: float = 0.0
	var pressed: float = 0.0
	var time: float = 0.0
	while s.is_on() and time < 5.0:
		var lips: Array = s.step(1.0 / 60.0)
		opened = maxf(opened, lips[0])
		pressed = maxf(pressed, lips[3])
		time += 1.0 / 60.0
	if time >= 5.0 or opened < 0.4 or pressed < 0.4:
		return "opened %.2f, pressed %.2f after %.1f s" % [opened, pressed, time]
	if s.step(0.1)[0] != 0.0:
		return "the mouth keeps moving after the last word"
	s.say("(A thumb up.)")
	return "signs are spoken aloud" if s.is_on() else ""


func test_a_townsperson_shows_the_mood_and_shuts_the_eyes() -> String:
	var m: PersonModel = PersonModel.make("Sela")
	add_child(m)
	m.set_physics_process(false)
	m.face.feel("startled")
	m.face.say("What did you put in there?")
	var most: float = 0.0
	for i: int in 60:
		m.face.act(0.0, Vector2.ZERO, 0.0, 0.0, 1.0 / 60.0)
		most = maxf(most, m.face.get_blend_shape_value(FaceModel.DOES.find("round")))
	var brows: float = m.face.get_blend_shape_value(FaceModel.DOES.find("up"))
	m.face.act(1.0, Vector2.ZERO, 0.0, 0.0, 1.0 / 60.0)
	var lids: float = m.face.get_blend_shape_value(0)
	m.queue_free()
	if brows < 0.6 or most < 0.2 or lids < 0.9:
		return "brows %.2f, lips %.2f, lids %.2f" % [brows, most, lids]
	return ""
