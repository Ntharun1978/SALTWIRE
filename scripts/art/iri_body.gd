class_name IriBody
extends RefCounted
## Iri's figure and clothes: teal courier jacket over a cream shirt, ink trousers, strapped boots, satchel and reel.
## The pieces are sculpted by tools/people/make_iri.py; here they get their colours and become one mesh.

var kit: SkinKit = SkinKit.new()
var rig: HumanRig = HumanRig.make()


func build() -> HumanRig:
	var skin: Color = Art.c("skin")
	var cream: Color = Art.c("cream").darkened(0.10)
	var paint: Dictionary = {
		"skin": skin, "iris": Art.c("iris"), "hair": Art.c("hair").lightened(0.05), "brow": Art.c("hair").lerp(skin, 0.10), "lash": Art.c("hair").darkened(0.3),
		"mouth": Color(0.24, 0.09, 0.08), "teeth": Color(0.44, 0.40, 0.35), "ribbon": Art.c("teal_light"),
		"teal": Art.c("teal"), "cream": cream, "ink": Art.c("ink"), "hide": Art.c("leather"), "tan": Art.c("leather").lerp(Art.c("leather_light"), 0.30), "sole": Art.c("wood_dark").darkened(0.3),
		"brass": Art.c("brass"), "metal": Art.c("brass"), "linen": Art.c("linen").darkened(0.12), "thread": Art.c("teo_thread"), "thread_cream": cream,
		"dark": Art.c("brass_dark").darkened(0.45), "cape": _wool(Art.vermilion()).darkened(0.07),
	}
	var at: Transform3D = Transform3D(Basis.IDENTITY, rig.rest[HumanRig.HEAD])
	for id: String in ["iri_head", "iri_hair"]:
		kit.part(id, paint, {}, at)
	for id: String in ["iri_trunk", "iri_skirt", "iri_arms", "iri_legs", "iri_boots", "iri_cowl", "iri_satchel", "iri_spool"]:
		kit.part(id, paint)
	return rig


static func _wool(c: Color) -> Color:
	## figure.gdshader takes a tenth of the colour out of cloth and cape.gdshader next to nothing. This makes the two sheets match.
	var q: Color = c.srgb_to_linear()
	var grey: float = q.r * 0.3 + q.g * 0.55 + q.b * 0.15
	return Color(maxf(grey + (q.r - grey) * 1.09, 0.0), maxf(grey + (q.g - grey) * 1.09, 0.0), maxf(grey + (q.b - grey) * 1.09, 0.0)).linear_to_srgb()
