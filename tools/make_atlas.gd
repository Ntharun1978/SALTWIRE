extends SceneTree
## Puts the play interface's shapes and icons on one picture, so the phone can draw them together.
## godot --headless --path . --script res://tools/make_atlas.gd

const SIDE: int = 1024
const BIG: int = 256
const CELL: int = 128
## Icons that menus use and play does not.
const MENU: Array[String] = ["assists", "back", "caption", "check", "clock", "controls", "credits", "display", "gear", "health", "load", "lock", "log", "minus", "people", "photo", "plus", "quit", "release", "reset", "resume", "settings", "skip", "sound", "track", "voyage", "next", "home", "flag", "vine"]


func _initialize() -> void:
	var sheet: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(1, 1, 1, 0))
	var places: Dictionary = {}
	var big: Dictionary = {
		"disc": func(p: Vector2) -> float: return 126.0 - p.length(),
		"ring": func(p: Vector2) -> float: return 2.4 - absf(p.length() - 123.6),
		"ring_bold": func(p: Vector2) -> float: return 4.0 - absf(p.length() - 122.0),
		"stick": func(p: Vector2) -> float: return maxf(1.6 - absf(p.length() - 124.4), 1.5 - _chevron(p)),
	}
	var i: int = 0
	for id: String in big:
		places[id] = _shape(sheet, Vector2i(i * BIG, 0), BIG, big[id])
		i += 1
	var small: Dictionary = {
		"rim": func(p: Vector2) -> float: return 3.6 - absf(p.length() - 58.4),
		"diamond": func(p: Vector2) -> float: return (60.0 - absf(p.x) - absf(p.y)) * 0.7071,
		"halo": func(p: Vector2) -> float: return clampf((62.0 - p.length()) / 22.0, 0.0, 1.0) - 0.5,
		"dot": func(_p: Vector2) -> float: return 1.0,
		"fade_right": func(p: Vector2) -> float: return (64.0 - p.x) / 128.0 - 0.5,
		"fade_left": func(p: Vector2) -> float: return (64.0 + p.x) / 128.0 - 0.5,
	}
	i = 0
	for id: String in small:
		places[id] = _shape(sheet, _cell(i), CELL, small[id])
		i += 1
	# A flat patch and the fades must not blend with their neighbours at small sizes.
	for id: String in ["dot", "fade_right", "fade_left"]:
		var r: Array = places[id]
		places[id] = [r[0] if id != "dot" else r[0] + 32, r[1] + 32, r[2] if id != "dot" else 64, 64]
	for file: String in DirAccess.get_files_at("res://assets/icons"):
		var name: String = file.get_basename()
		if not file.ends_with(".svg") or name in MENU:
			continue
		if i >= 48:
			push_error("No room left for " + name)
			break
		var icon: Image = Image.new()
		icon.load_svg_from_string(FileAccess.get_file_as_string("res://assets/icons/" + file), CELL / 32.0)
		icon.convert(Image.FORMAT_RGBA8)
		var at: Vector2i = _cell(i)
		for y: int in icon.get_height():
			for x: int in icon.get_width():
				sheet.set_pixel(at.x + x, at.y + y, Color(1, 1, 1, icon.get_pixel(x, y).a))
		places[name] = [at.x, at.y, CELL, CELL]
		i += 1
	sheet.save_png("res://assets/ui/hud_atlas.png")
	var out: FileAccess = FileAccess.open("res://data/hud_atlas.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(places, " ") + "\n")
	out.close()
	print("%d pictures on the sheet" % places.size())
	quit()


func _cell(i: int) -> Vector2i:
	return Vector2i(i % 8 * CELL, BIG + i / 8 * CELL)


func _shape(sheet: Image, at: Vector2i, edge: int, inside: Callable) -> Array:
	## `inside` gives the distance to the edge in pixels, positive inside.
	for y: int in edge:
		for x: int in edge:
			var a: float = clampf(float(inside.call(Vector2(x + 0.5, y + 0.5) - Vector2.ONE * edge / 2.0)) + 0.5, 0.0, 1.0)
			sheet.set_pixel(at.x + x, at.y + y, Color(1, 1, 1, a))
	return [at.x, at.y, edge, edge]


func _chevron(p: Vector2) -> float:
	## Distance to the nearest of the four small arrows on the stick.
	var q: Vector2 = Vector2(maxf(absf(p.x), absf(p.y)), minf(absf(p.x), absf(p.y)))
	var near: Vector2 = Geometry2D.get_closest_point_to_segment(q, Vector2(116, 0), Vector2(107.5, 6.6))
	return near.distance_to(q)
