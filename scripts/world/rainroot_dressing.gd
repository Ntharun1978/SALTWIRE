class_name RainrootDressing
extends Dressing
## Rainroot's scenery: the mangrove forest, its rocks and reeds, and the upside-down tree.


static func build(r: Region) -> RainrootDressing:
	var d: RainrootDressing = RainrootDressing.new()
	d.begin(r)
	d.shore_rocks("boulder", 1500, 0.35, -1.0, 1.2, Vector2(0.5, 2.0))
	d.shore_rocks("reeds", 1800, 0.5, 0.5, 1.4, Vector2(0.9, 1.3))
	d.cliff_rocks("boulder", 2, Vector2(1.3, 2.9))
	d.finish()
	return d
