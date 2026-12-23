class_name WayRoute
extends RefCounted
## One way from Iri to a goal: a line of points, and for each stretch whether she walks, sails or rides it.

enum By {WALK, SAIL, RIDE}

var points: PackedVector3Array = []
## By and area of the stretch that ends at point i. The first entry repeats the second.
var by: PackedByteArray = []
var areas: PackedStringArray = []
## Metres from the start to each point.
var along: PackedFloat32Array = [0.0]
var goal: Vector3 = Vector3.ZERO
## False when the last certain point comes before the goal, for instance at a gate that nobody has opened yet.
var whole: bool = false
## Milliseconds the search took on its thread.
var cost_ms: float = 0.0


func add(p: Vector3, how: By, area: String) -> void:
	if not points.is_empty() and points[-1].distance_squared_to(p) < 0.0025:
		return
	if not points.is_empty():
		along.append(along[-1] + points[-1].distance_to(p))
	points.append(p)
	by.append(how)
	areas.append(area)
	if points.size() == 2:
		by[0] = how
		areas[0] = area


func join(next: WayRoute) -> void:
	for i: int in next.points.size():
		# The step from one part to the next, such as from the pier into the boat, belongs to the part it leads to.
		add(next.points[i], next.by[i] as By, next.areas[i])
	whole = next.whole


func is_real() -> bool:
	return points.size() > 1


func length() -> float:
	return along[-1] if points.size() > 1 else 0.0


func rest() -> float:
	## Metres from the last certain point to the goal, as the gull flies.
	return 0.0 if whole or points.is_empty() else points[-1].distance_to(goal)


func nearest(at: Vector3, from_m: float = 0.0) -> Array:
	## [metres along the way, metres beside it] for a place. Looks a little back and well ahead of `from_m`.
	var best: Array = [from_m, INF]
	for i: int in range(1, points.size()):
		if along[i] < from_m - 12.0:
			continue
		if along[i - 1] > from_m + 140.0 and best[1] < 30.0:
			break
		var a: Vector3 = points[i - 1]
		var b: Vector3 = points[i]
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(at, a, b)
		var off: float = Geo.flat_distance(near, at) + maxf(absf(near.y - at.y) - 1.5, 0.0) * (0.0 if by[i] == By.SAIL else 1.0)
		if off < best[1]:
			best = [along[i - 1] + a.distance_to(near), off]
	return best


func point_at(metres: float) -> Vector3:
	var i: int = index_at(metres)
	if i <= 0:
		return points[0]
	var span: float = along[i] - along[i - 1]
	return points[i - 1].lerp(points[i], clampf((metres - along[i - 1]) / maxf(span, 0.001), 0.0, 1.0))


func index_at(metres: float) -> int:
	## The point that ends the stretch at this distance.
	return clampi(along.bsearch(metres), 1, points.size() - 1) if points.size() > 1 else 0


func legs() -> Array[Dictionary]:
	## The same way as runs of one kind, for drawing: {by, points}.
	var out: Array[Dictionary] = []
	for i: int in range(1, points.size()):
		if out.is_empty() or out[-1]["by"] != by[i]:
			out.append({"by": by[i], "points": PackedVector3Array([points[i - 1]])})
		var run: PackedVector3Array = out[-1]["points"]
		run.append(points[i])
		out[-1]["points"] = run
	return out


func metres_by(how: By) -> float:
	var sum: float = 0.0
	for i: int in range(1, points.size()):
		if by[i] == how:
			sum += along[i] - along[i - 1]
	return sum
