class_name PersonBody
extends RefCounted
## Dresses one townsperson from a look in data/people_looks_r1.json, as a single skinned mesh.
## The pieces are sculpted by tools/make_people.py; here they are chosen, bent to the person's build, painted and joined.

## Which pieces make up each kind of top: trunk, hem, collar and front.
const TOPS: Dictionary = {
	"shirt": ["trunk_thin", "", "collar_shirt", "front_shirt"],
	"tunic": ["trunk_thin", "hem_tunic", "collar_band", ""],
	"dress": ["trunk_thin", "hem_dress", "collar_band", ""],
	"jumper": ["trunk_thick", "hem_shirt", "collar_knit", ""],
	"jacket": ["trunk_thick", "hem_jacket", "collar_coat", "front_buttons"],
	"coat": ["trunk_thick", "hem_coat", "collar_coat", "front_buttons"],
}
const STUFF: Dictionary = {"shirt": SkinKit.CLOTH, "tunic": SkinKit.CLOTH, "dress": SkinKit.CLOTH, "jumper": SkinKit.WOOL, "jacket": SkinKit.TWILL, "coat": SkinKit.WOOL}
## The most triangles one person's clothes and hair may have. The face adds about 5,200, and curls up to 2,000.
const MOST: int = 7400
const SHOULDER: float = 0.134
## Where the right wrist of the sculpted pieces rests.
const WRIST: Vector3 = Vector3(0.40380, 0.89045, 0.012)

var kit: SkinKit = SkinKit.new()
var rig: HumanRig
var look: Dictionary
var skin: Color
var child: bool
## How much of each change of shape this person's clothes take.
var build_shape: Dictionary = {}
var face: ArrayMesh
var broad: float
var paint: Dictionary = {}


func _init(l: Dictionary) -> void:
	look = l
	child = l.get("age", "adult") == "child"
	skin = Art.c(l.get("skin", "skin_c"))


func tint(key: String, other: String) -> Color:
	var id: String = look.get(key, other)
	return Art.c(id if id != "" else other)


func head_scale() -> float:
	# A woman's face is shorter from brow to chin. Slightly larger, it is the same share of her body as a man's: about 1 to 7.5.
	return 1.36 if child else lerpf(1.0, 1.02, smoothstep(0.25, 0.75, float(look.get("curve", 0.5))))


func build() -> HumanRig:
	var curve: float = 0.42 if child else float(look.get("curve", 0.5))
	var girth: float = float(look.get("girth", 1.0)) * (0.86 if child else 1.0)
	broad = minf(lerpf(1.0, look.get("shoulders", 1.0), 0.7) * lerpf(1.08, 0.97, curve) * lerpf(1.0, girth, 0.2) * (0.92 if child else 0.97), 1.17)
	build_shape = {"curve": (curve - 0.5) * 2.0, "girth": (girth - 1.0) / 0.25, "belly": float(look.get("belly", 0.0)) / 0.04, "broad": (broad - 1.0) / 0.18}
	# Lids and lips turn about points that must lie on the eyes and the mouth of a larger head too.
	# The head sits a little lower on the shoulders than Iri's, so that a third of its height shows as neck.
	var low: float = 0.0 if child else lerpf(0.008, 0.016, curve)
	rig = HumanRig.make({"neck": float(HumanRig.DIMS["neck"]) - low, "shoulder_x": SHOULDER * broad, "eye_y": float(HumanRig.DIMS["eye_y"]) * head_scale(), "lip_y": float(HumanRig.DIMS["lip_y"]) * head_scale()})
	kit.lod_share = 0.82
	_paints()
	_head()
	_top()
	_arms()
	_legs()
	_extras()
	# Only a few people wear everything at once. What shows least on them is simplified first.
	for id: String in ["seat", "trunk_thick", "trunk_thin", "scarf", "belt_over", "front_buttons", "scarf_end"]:
		kit.spare(id, MOST)
	return rig


func _paints() -> void:
	var top: Color = tint("top_colour", "slate")
	var trim: Color = tint("trim", look.get("top_colour", "slate"))
	var has_trim: bool = look.has("trim")
	var hair: Color = tint("hair_colour", "hair")
	# Hair in sunlight looks paler and brighter than a flat swatch of the same colour.
	if look.get("hair_colour", "") == "hair_grey":
		hair = hair.darkened(0.22)
	elif look.get("hair_colour", "") == "hair_red":
		hair = hair.darkened(0.30).lerp(Color(0.25, 0.19, 0.16), 0.30)
	var boot: Color = tint("boots", "leather")
	paint = {
		"skin": skin, "hand": tint("gloves", "leather") if look.get("gloves", "") != "" else skin, "iris": _iris(tint("iris", "wood_dark")),
		"hair": hair, "lash": Art.c("hair").lerp(hair, 0.3), "brow": tint("beard_colour", look.get("hair_colour", "hair")).darkened(0.25).lerp(skin, 0.10),
		"beard": tint("beard_colour", look.get("hair_colour", "hair")), "tongue": Color(0.34, 0.15, 0.14), "teeth": Color(0.80, 0.75, 0.68),
		"top": top, "cuff": trim if has_trim else top.darkened(0.08), "trim": trim if has_trim else top.darkened(0.10), "collar": trim.darkened(0.05) if has_trim and look.get("top", "") != "coat" else top.darkened(0.06),
		"button": Art.c("pearl").darkened(0.15), "metal": Art.c("brass"), "legs": tint("trousers", "ink"), "stocking": tint("trousers", "wood_dark").darkened(0.1),
		"boot": boot, "sole": boot.darkened(0.55), "lace": boot.lightened(0.25), "apron": tint("apron", "linen").darkened(0.10), "belt": tint("belt", "leather"),
		"scarf": tint("scarf", "cream"), "badge": Art.c("cream"), "hat": tint("hat_colour", "sand"), "band": tint("hat_band", "leather"),
	}


static func _iris(c: Color) -> Color:
	## The palette is bright. No eye is, not even a blue one.
	return Color.from_hsv(c.h, minf(c.s, 0.42), clampf(c.v, 0.20, 0.46)).lerp(Color(0.30, 0.21, 0.14), 0.18)


func _head() -> void:
	var k: float = head_scale()
	var place: Transform3D = Transform3D(Basis.from_scale(Vector3(k, k, k)), rig.rest[HumanRig.HEAD])
	var shift: PackedVector3Array = FolkFace.shape(look)
	var hair: PersonHair = PersonHair.new(self, place, shift)
	hair.build()
	face = FaceModel.shape(FolkFace.PART, paint, place, shift, FolkFace.turned(look), hair.on_face(), kit.lod_share)


func skin_of() -> Dictionary:
	## What FaceModel.make needs to know about this person's skin.
	var kind: String = FolkFace.kind(look)
	var style: String = look.get("hair", "short")
	# Everybody looks friendly at rest, some more than others.
	var rest: Dictionary = {"smile": clampf(float(look.get("smile", 0.7)), 0.0, 1.5) * 0.24}
	if look.get("stance", "") == "stern":
		rest["stern"] = 0.35
	if look.has("eye_open"):
		rest["blink"] = (1.0 - float(look["eye_open"])) * 0.75
	var beard: float = 0.0
	if kind in ["man", "old_man"]:
		beard = FolkFace.SHAVEN if look.get("beard", "") in ["", "moustache"] else FolkFace.BEARDED
	return {"sheet": "skin_" + kind, "brow": paint["brow"], "roots": paint["hair"], "crown": 0.10 if style == "bald" else 1.0, "beard": beard, "rest": rest}


func _top() -> void:
	var kind: String = look.get("top", "shirt")
	var set_of: Array = TOPS[kind]
	var stuff: Dictionary = {"top": STUFF[kind]}
	kit.part(set_of[0], paint, build_shape, Transform3D.IDENTITY, stuff)
	var hem: String = set_of[1]
	if kind == "shirt" and look.get("belt", "") == "" and look.get("apron", "") == "":
		hem = "hem_shirt"
	if kind != "dress" and look.get("apron", "") != "":
		# Tucked in, so that the apron lies flat.
		hem = ""
	if hem != "":
		kit.part(hem, paint, build_shape, Transform3D.IDENTITY, stuff)
	if look.get("scarf", "") == "":
		kit.part(set_of[2], paint, build_shape, Transform3D.IDENTITY, {"top": STUFF[kind], "collar": STUFF[kind]})
	if set_of[3] != "":
		kit.part(set_of[3], paint, build_shape, Transform3D.IDENTITY, {"top": STUFF[kind], "trim": STUFF[kind]})


func _arms() -> void:
	var top: String = look.get("top", "shirt")
	var thick: bool = top in ["coat", "jacket", "jumper"]
	var stuff: Dictionary = {"top": STUFF[top], "cuff": STUFF[top]}
	for s: int in 2:
		var side: String = ["_l", "_r"][s]
		var kind: String = look.get("sleeves", "long")
		if kind == "one_rolled":
			kind = "rolled" if s == 1 else "long"
		if kind == "":
			kind = "long"
		var shape: Dictionary = build_shape.duplicate()
		if thick:
			shape["girth"] = float(shape["girth"]) + 0.55
		kit.part("sleeve_" + kind + side, paint, shape, Transform3D.IDENTITY, stuff)
		if kind != "long":
			kit.part("bare_arm" + side, paint, build_shape)
		var wrist: Vector3 = rig.rest[HumanRig.HAND_L + s * 6]
		var size: float = lerpf(1.10, 0.95, clampf(float(look.get("curve", 0.5)) * 1.2, 0.0, 1.0)) * (0.92 if child else 1.0)
		kit.part(("glove" if look.get("gloves", "") != "" else "hand") + side, paint, {}, Transform3D(Basis.from_scale(Vector3.ONE * size), wrist - WRIST * Vector3(-size if s == 0 else size, size, size)))


func _legs() -> void:
	var tall: bool = look.get("tall_boots", false)
	if look.get("top", "") == "dress":
		kit.part("shins", paint, build_shape)
	else:
		kit.part("seat", paint, build_shape)
		kit.part("breeches" if tall else "trousers", paint, build_shape)
	kit.part("boots_tall" if tall else "boots", paint, build_shape)


func _extras() -> void:
	var top: String = look.get("top", "shirt")
	var thick: bool = top in ["coat", "jacket", "jumper"]
	var over: Transform3D = Transform3D(Basis.from_scale(Vector3(1.05, 1.0, 1.07)), Vector3.ZERO) if thick else Transform3D.IDENTITY
	if look.get("apron", "") != "":
		kit.part("apron_long" if top == "dress" else "apron_short", paint, build_shape, over, {"apron": SkinKit.LEATHER} if look["apron"] == "leather" else {})
	if look.get("belt", "") != "":
		kit.part("belt_over" if thick or top == "tunic" or look.get("apron", "") != "" else "belt", paint, build_shape)
	if look.get("scarf", "") != "":
		kit.part("scarf", paint, build_shape)
		kit.part("scarf_end_long" if look.get("scarf_knots", false) else "scarf_end", paint, build_shape)
	if look.get("badge", "") == "fish":
		kit.part("badge_fish", paint, build_shape)
	PersonProps.new(self).add(look.get("prop", ""))
