class_name IriBody
extends RefCounted
## Iri's figure and clothes: teal courier jacket over a cream shirt, ink trousers, strapped boots, satchel and reel.
## The pieces are sculpted by tools/people/make_iri.py; here they get their colours and become one mesh.

var kit: SkinKit = SkinKit.new()
var rig: HumanRig = HumanRig.make()
var face: FaceModel


func build() -> HumanRig:
	var skin: Color = Art.c("skin")
	var cream: Color = Art.c("cream").darkened(0.10)
	var paint: Dictionary = {
		"sheet": "iri_skin", "tongue": Color(0.34, 0.15, 0.14),
		"skin": skin, "iris": Art.c("iris").lerp(Color(0.27, 0.145, 0.075), 0.75).darkened(0.10), "hair": Art.c("hair").lerp(Color(0.135, 0.095, 0.085), 0.7), "brow": Color(0.13, 0.085, 0.07), "lash": Art.c("hair").darkened(0.3),
		"mouth": Color(0.24, 0.09, 0.08), "teeth": Color(0.80, 0.75, 0.68), "ribbon": Art.c("teal_light"),
		"teal": Art.c("teal"), "cream": cream, "ink": Art.c("ink"), "hide": Art.c("leather"), "tan": Art.c("leather").lerp(Art.c("leather_light"), 0.30), "sole": Art.c("wood_dark").darkened(0.3),
		"brass": Art.c("brass"), "metal": Art.c("brass"), "linen": Art.c("linen").darkened(0.12), "thread": Art.c("teo_thread"), "thread_cream": cream,
		"dark": Art.c("brass_dark").darkened(0.45), "cape": _wool(Art.vermilion()).darkened(0.07),
	}
	var at: Transform3D = Transform3D(Basis.IDENTITY, rig.rest[HumanRig.HEAD])
	kit.part("iri_hair", paint, {}, at)
	face = FaceModel.make(FaceModel.shape("iri_face", paint, at), paint, rig)
	for id: String in ["iri_trunk", "iri_skirt", "iri_arms", "iri_legs", "iri_boots", "iri_cowl", "iri_satchel", "iri_spool"]:
		kit.part(id, paint)
	return rig


static func _wool(c: Color) -> Color:
	## figure.gdshader takes a tenth of the colour out of cloth and cape.gdshader next to nothing. This makes the two sheets match.
	var q: Color = c.srgb_to_linear()
	var grey: float = q.r * 0.3 + q.g * 0.55 + q.b * 0.15
	return Color(maxf(grey + (q.r - grey) * 1.09, 0.0), maxf(grey + (q.g - grey) * 1.09, 0.0), maxf(grey + (q.b - grey) * 1.09, 0.0)).linear_to_srgb()
