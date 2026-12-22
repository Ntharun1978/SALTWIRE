class_name Geo
## The one place where brief coordinates (east, north, up) become Godot axes.


static func to_world(east: float, north: float, up: float = 0.0) -> Vector3:
	return Vector3(east, up, -north)


static func from_world(point: Vector3) -> Vector3:
	## Returns (east, north, up).
	return Vector3(point.x, -point.z, point.y)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func yaw_to(from: Vector3, to: Vector3) -> float:
	## Yaw that makes a node's -Z axis face the target.
	var d: Vector3 = to - from
	return atan2(-d.x, -d.z)


static func yaw_dir(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))
