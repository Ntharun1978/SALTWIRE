class_name RouteInk
## Draws a way on the chart: round dots where Iri walks, long strokes where she sails, a small picture for each part.

const DOT_PX: float = 8.0
const DASH_PX: float = 13.0
const REST_PX: float = 7.0


static func draw(on: Control, r: WayRoute, to_screen: Callable, from_m: float) -> void:
	if r == null or not r.is_real():
		return
	var ink: Color = Color.BLACK if Ui.strong() else Ui.pen()
	var halo: Color = Color.WHITE if Ui.strong() else Color(Ui.col("card"), 0.92)
	for leg: Dictionary in r.legs():
		var line: PackedVector2Array = _line(leg["points"], to_screen)
		if line.size() < 2:
			continue
		on.draw_polyline(line, halo, 6.5, true)
		if leg["by"] == WayRoute.By.SAIL:
			_dashes(on, line, ink)
		else:
			_dots(on, line, ink, leg["by"] == WayRoute.By.RIDE)
	if not r.whole:
		# An open ring: from here on nobody can promise the way.
		var end: Vector2 = to_screen.call(r.points[-1])
		on.draw_circle(end, 7.0, halo, true, -1.0, true)
		on.draw_arc(end, 5.0, 0, TAU, 20, ink, 1.8, true)
	if from_m < r.length():
		_pictures(on, r, to_screen, ink, halo)


static func _line(points: PackedVector3Array, to_screen: Callable) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for p: Vector3 in points:
		var at: Vector2 = to_screen.call(p)
		if out.is_empty() or out[-1].distance_to(at) > 0.6:
			out.append(at)
	return out


static func _dots(on: Control, line: PackedVector2Array, ink: Color, small: bool) -> void:
	var carry: float = DOT_PX / 2.0
	for i: int in range(1, line.size()):
		var far: float = line[i - 1].distance_to(line[i])
		while carry < far:
			var at: Vector2 = line[i - 1].lerp(line[i], carry / far)
			if on.get_rect().size.x + 9.0 > at.x and at.x > -9.0 and at.y > -9.0 and at.y < on.size.y + 9.0:
				on.draw_circle(at, 1.5 if small else 2.3, ink, true, -1.0, true)
			carry += DOT_PX * (0.6 if small else 1.0)
		carry -= far


static func _dashes(on: Control, line: PackedVector2Array, ink: Color) -> void:
	var place: float = 0.0
	for i: int in range(1, line.size()):
		var a: Vector2 = line[i - 1]
		var far: float = a.distance_to(line[i])
		var t: float = 0.0
		while t < far:
			var phase: float = fmod(place + t, DASH_PX + REST_PX)
			var drawn: bool = phase < DASH_PX
			var run: float = minf((DASH_PX if drawn else DASH_PX + REST_PX) - phase + 0.01, far - t)
			if drawn:
				on.draw_line(a.lerp(line[i], t / far), a.lerp(line[i], minf((t + run) / far, 1.0)), ink, 2.8, true)
			t += maxf(run, 0.05)
		place += far


static func _pictures(on: Control, r: WayRoute, to_screen: Callable, ink: Color, halo: Color) -> void:
	## Boots or a boat in the middle of every part that is long enough on the paper.
	var parts: Array[Array] = []
	for i: int in range(1, r.points.size()):
		var sea: bool = r.by[i] == WayRoute.By.SAIL
		if parts.is_empty() or parts[-1][0] != sea:
			parts.append([sea, r.along[i - 1], r.along[i]])
		parts[-1][2] = r.along[i]
	for part: Array in parts:
		var a: Vector2 = to_screen.call(r.point_at(part[1]))
		var b: Vector2 = to_screen.call(r.point_at(part[2]))
		if a.distance_to(b) < 64.0:
			continue
		var at: Vector2 = to_screen.call(r.point_at((part[1] + part[2]) / 2.0))
		on.draw_circle(at, 11.0, halo, true, -1.0, true)
		on.draw_arc(at, 11.0, 0, TAU, 28, ink, 1.3, true)
		on.draw_texture_rect(Ui.icon("skiff" if part[0] else "walk"), Rect2(at - Vector2(7, 7), Vector2(14, 14)), false, ink)


static func metres(m: float) -> String:
	return Data.text("metres", [roundi(m)]) if m < 995.0 else Data.text("way_far", ["%.1f" % (m / 1000.0)])
