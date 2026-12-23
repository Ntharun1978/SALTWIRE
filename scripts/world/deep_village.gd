class_name DeepVillage
extends Dressing
## The landing side of Lantern Deep: the harbour houses, boats, boulders and sea grass. The hollow is DeepDress.

static func build(r: Region) -> DeepVillage:
	var v: DeepVillage = DeepVillage.new()
	v.begin(r)
	v.houses()
	v.harbour_props(v.kit("village"), v.kit("village_fine"), v.kit("cloth"))
	v.shore_rocks("reef_rock", 1100, 0.35, -1.2, 1.4, Vector2(0.5, 2.2))
	v.shore_rocks("sea_grass", 1100, 0.4, 0.4, 1.8, Vector2(0.7, 1.2))
	v.finish()
	return v
