class_name PersonHair
extends RefCounted
## Chooses hair, beard and hat for a townsperson. All of it follows the head bone; long hair also follows the chest.

## Hats that cover the crown, so that only hair below their edge is needed.
const COVER: Array[String] = ["cap", "beanie", "straw", "wide", "headscarf"]

var body: PersonBody
var place: Transform3D
## How the points of the shared face moved to become this person's.
var shift: PackedVector3Array


func _init(b: PersonBody, at: Transform3D, by: PackedVector3Array) -> void:
	body = b
	place = at
	shift = by


func build() -> void:
	## Hair and hats join the clothes in the body's mesh.
	var hat: String = body.look.get("hat", "")
	var id: String = "hair_" + _style()
	if PeopleParts.has(id):
		body.kit.part(id, body.paint, {}, place, {}, FolkFace.follow(PeopleParts.get_part(id), shift))
	if PeopleParts.has("hat_" + hat):
		body.kit.part("hat_" + hat, body.paint, {}, place * FolkFace.hat(shift))


func on_face() -> PackedStringArray:
	## Beards move with the mouth and tight curls need the face's material, so both belong to the face's mesh.
	var out: PackedStringArray = []
	for id: String in ["coil_" + _style(), "beard_" + body.look.get("beard", "")]:
		if PeopleParts.has(id):
			out.append(id)
	return out


func _style() -> String:
	return str(body.look.get("hair", "short")) + ("_under" if body.look.get("hat", "") in COVER else "")
