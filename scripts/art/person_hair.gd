class_name PersonHair
extends RefCounted
## Chooses hair, beard and hat for a townsperson. All of it follows the head bone; long hair also follows the chest.

## Hats that cover the crown, so that only hair below their edge is needed.
const COVER: Array[String] = ["cap", "beanie", "straw", "wide", "headscarf"]

var body: PersonBody
var place: Transform3D


func _init(b: PersonBody, at: Transform3D) -> void:
	body = b
	place = at


func build() -> void:
	var look: Dictionary = body.look
	var style: String = look.get("hair", "short")
	var hat: String = look.get("hat", "")
	var covered: bool = hat in COVER
	if style != "bald":
		_put("hair_" + style + ("_under" if covered else ""))
	var beard: String = look.get("beard", "")
	if beard != "":
		_put("beard_" + beard)
	if hat != "":
		_put("hat_" + hat)


func _put(id: String) -> void:
	if PeopleParts.has(id):
		body.kit.part(id, body.paint, body.face, place)
