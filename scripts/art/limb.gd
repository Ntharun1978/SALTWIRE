class_name Limb
## Two-bone reach. Turns a root, a foot and a bending direction into a knee, and lays the two bones along it.


static func knee(root: Vector3, foot: Vector3, bend: Vector3, a: float, b: float) -> Vector3:
	var to: Vector3 = foot - root
	var d: float = clampf(to.length(), absf(a - b) + 0.05, a + b - 0.01)
	var dir: Vector3 = to.normalized()
	var along: float = clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var out: Vector3 = (bend - dir * bend.dot(dir)).normalized()
	return root + dir * a * along + out * a * sqrt(1.0 - along * along)


static func lay(bone: Node3D, from: Vector3, to: Vector3, length: float) -> void:
	## Points the bone's +Y along the line and stretches it to fit.
	var y: Vector3 = to - from
	var up: Vector3 = y.normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	bone.transform = Transform3D(Basis(side, up * (y.length() / length), side.cross(up)), from)
