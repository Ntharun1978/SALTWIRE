class_name PaperCut
extends Control
## One sheet of cut paper in a layered picture. It is drawn once and then only moved.

var _shapes: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func ground(top: PackedVector2Array, low: float, tone: Color, tone_low: Color, shadow: float = 12.0) -> PaperCut:
	## A sheet that fills everything below a skyline.
	_shapes.append({"kind": "ground", "pts": top, "low": low, "tone": tone, "tone_low": tone_low, "shadow": shadow})
	return self


func shape(pts: PackedVector2Array, tone: Color, shadow: float = 6.0, edge: float = 0.35) -> PaperCut:
	_shapes.append({"kind": "shape", "pts": pts, "tone": tone, "shadow": shadow, "edge": edge})
	return self


func line(pts: PackedVector2Array, tone: Color, width: float) -> PaperCut:
	_shapes.append({"kind": "line", "pts": pts, "tone": tone, "width": width})
	return self


func _draw() -> void:
	for s: Dictionary in _shapes:
		var pts: PackedVector2Array = s["pts"]
		var tone: Color = s["tone"]
		match s["kind"]:
			"line":
				draw_polyline(pts, tone, s["width"], true)
			"shape":
				for i: int in 6:
					if s["shadow"] > 0.0:
						draw_colored_polygon(Transform2D(0.0, Vector2(0, s["shadow"] * (i + 1) / 6.0)) * pts, Color(0.02, 0.08, 0.12, 0.05))
				draw_colored_polygon(pts, tone)
				var ring: PackedVector2Array = pts.duplicate()
				ring.append(pts[0])
				draw_polyline(ring, tone.lightened(s["edge"] * 0.5), 1.2, true)
			"ground":
				_draw_ground(pts, s)


func _draw_ground(top: PackedVector2Array, s: Dictionary) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var tones: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var haze: PackedVector2Array = PackedVector2Array()
	var haze_tones: PackedColorArray = PackedColorArray()
	for i: int in top.size():
		pts.append_array([top[i], Vector2(top[i].x, s["low"])])
		tones.append_array([s["tone"], s["tone_low"]])
		haze.append_array([top[i] - Vector2(0, s["shadow"]), top[i] + Vector2(0, 1)])
		haze_tones.append_array([Color(0.02, 0.08, 0.12, 0.0), Color(0.02, 0.08, 0.12, 0.30)])
		if i > 0:
			var k: int = i * 2 - 2
			idx.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3])
	if s["shadow"] > 0.0:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, haze, haze_tones)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, tones)
	draw_polyline(top, s["tone"].lightened(0.30), 1.6, true)


# Outlines

static func hills(x0: float, x1: float, base: float, height: float, seed_id: float, step: float = 10.0) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = maxi(6, int((x1 - x0) / step))
	for i: int in n + 1:
		var t: float = i / float(n)
		var rise: float = pow(sin(t * PI), 0.7) * (0.62 + 0.24 * sin(t * 7.0 + seed_id) + 0.14 * sin(t * 17.0 + seed_id * 2.3))
		out.append(Vector2(lerpf(x0, x1, t), base - height * maxf(rise, 0.0)))
	return out


static func waves(width: float, base: float, height: float, length: float, phase: float) -> PackedVector2Array:
	## Rounded crests with sharp troughs, as a child would cut them.
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = int((width + 240.0) / 6.0)
	for i: int in n + 1:
		var x: float = -120.0 + i * 6.0
		out.append(Vector2(x, base - height * absf(sin((x + phase) / length * PI)) - sin(x * 0.011 + phase) * height * 0.4))
	return out


static func cloud(at: Vector2, scale_by: float, seed_id: int) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var puffs: Array = [[-52, 0, 15], [-30, -11, 21], [0, -20, 27], [30, -10, 21], [52, 0, 14]]
	for x: int in range(-66, 67, 3):
		var y: float = 0.0
		for p: Array in puffs:
			var r: float = p[2] + 3.0 * sin(seed_id * 1.7 + p[0])
			var d: float = absf(x - p[0])
			if d < r:
				y = minf(y, p[1] - sqrt(r * r - d * d) + 6.0)
		out.append(at + Vector2(x, y) * scale_by)
	out.append(at + Vector2(66, 7) * scale_by)
	out.append(at + Vector2(-66, 7) * scale_by)
	return out


static func curve(points: Array, steps: int = 8) -> PackedVector2Array:
	## A smooth closed or open outline through the points.
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in points.size() - 1:
		var a: Vector2 = points[maxi(i - 1, 0)]
		var d: Vector2 = points[mini(i + 2, points.size() - 1)]
		for k: int in steps:
			out.append((points[i] as Vector2).cubic_interpolate(points[i + 1], a, d, k / float(steps)))
	out.append(points[-1])
	return out
