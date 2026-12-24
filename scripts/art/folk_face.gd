class_name FolkFace
## Gives a townsperson a face. All of them share one net, "folk_face", which holds the measured shape of 25 people.
## Named people have their own. A stranger gets a face between two people of about the same age, sex and complexion.

const PART: String = "folk_face"
## Colour of a beard's shadow on shaven skin, and under a beard, so that no skin shows through.
const SHAVEN: float = 0.13
const BEARDED: float = 0.80


static func key(name: String) -> String:
	return name.to_lower().replace("'", "").replace(" ", "_")


static func shares(look: Dictionary) -> Dictionary[String, float]:
	## Whose faces this person's is made of, and in which shares.
	var known: Dictionary = PeopleParts.get_part(PART)["morphs"]
	var own: String = key(look.get("name", ""))
	if known.has("who_" + own):
		return {own: 1.0}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(JSON.stringify(look) + "face")
	var looks: Dictionary = Data.file("people_looks_r1")["looks"]
	var tone: float = Art.c(look.get("skin", "skin_c")).get_luminance()
	var found: Array[Array] = []
	for id: String in looks:
		if kind(looks[id]) == kind(look) and known.has("who_" + key(id)):
			var other: float = Art.c(looks[id].get("skin", "skin_c")).get_luminance()
			found.append([absf(other - tone) + rng.randf() * 0.16, key(id)])
	found.sort()
	if found.size() < 2:
		return {found[0][1]: 1.0}
	var much: float = rng.randf_range(0.42, 0.68)
	return {found[0][1]: much, found[1][1]: 1.0 - much}


static func kind(look: Dictionary) -> String:
	## Which of the five skins: child, woman, man, old_woman or old_man.
	var age: String = look.get("age", "adult")
	if age == "child":
		return "child"
	return ("old_" if age == "older" else "") + ("man" if float(look.get("curve", 0.5)) < 0.36 else "woman")


static func shape(look: Dictionary) -> PackedVector3Array:
	## How far every point of the shared net moves to become this person.
	var changes: Dictionary = PeopleParts.get_part(PART)["morphs"]
	var out: PackedVector3Array = []
	var mix: Dictionary[String, float] = shares(look)
	for who: String in mix:
		var d: PackedVector3Array = changes["who_" + who]
		if out.is_empty():
			out.resize(d.size())
		var much: float = mix[who]
		for i: int in d.size():
			out[i] += d[i] * much
	return out


static func turned(look: Dictionary) -> PackedVector3Array:
	var q: Dictionary = PeopleParts.get_part(PART)
	var n: PackedVector3Array = (q["n"] as PackedVector3Array).duplicate()
	var mix: Dictionary[String, float] = shares(look)
	for who: String in mix:
		if not q["morphs"].has("face_" + who):
			continue
		var d: PackedVector3Array = q["morphs"]["face_" + who]
		var much: float = mix[who]
		for i: int in n.size():
			n[i] += d[i] * much
	for i: int in n.size():
		n[i] = n[i].normalized()
	return n


static func follow(part: Dictionary, moved: PackedVector3Array) -> PackedVector3Array:
	## How hair, a beard or a hat moves when the skin under it has moved.
	var near: PackedInt32Array = part["near"]
	var share: PackedFloat32Array = part["share"]
	var out: PackedVector3Array = []
	out.resize(near.size() >> 2)
	for i: int in out.size():
		var k: int = i * 4
		out[i] = moved[near[k]] * share[k] + moved[near[k + 1]] * share[k + 1] + moved[near[k + 2]] * share[k + 2] + moved[near[k + 3]] * share[k + 3]
	return out


static func hat(shift: PackedVector3Array) -> Transform3D:
	## Hats keep their form and only grow or shrink with the skull.
	var p: PackedVector3Array = PeopleParts.get_part(PART)["p"]
	var was: AABB = AABB(Vector3(0, 0.19, 0), Vector3.ZERO)
	var now: AABB = was
	for i: int in p.size():
		if p[i].y > 0.165:
			was = was.expand(p[i])
			now = now.expand(p[i] + shift[i])
	var k: Vector3 = Vector3(now.size.x / was.size.x, 1.0, now.size.z / was.size.z)
	return Transform3D(Basis.from_scale(k), Vector3(0, (now.end.y - was.end.y) * 0.5, now.get_center().z - was.get_center().z * k.z))
