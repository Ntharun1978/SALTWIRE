class_name HumanParts
extends RefCounted
## Small helpers shared by everything that is laid over a HumanRig.


static func side(s: int) -> float:
	return -1.0 if s == 0 else 1.0


static func around(q: Array, a: float, grow: float = 0.0, square: float = 0.92) -> Vector3:
	## A point on a torso station. Angle 0 is the right side, a quarter turn is the front.
	var c: float = signf(cos(a)) * pow(absf(cos(a)), square)
	var s: float = signf(sin(a)) * pow(absf(sin(a)), square)
	var z: float = -s * (float(q[2]) + grow) if s > 0.0 else -s * (float(q[3]) + grow)
	return Vector3(c * (float(q[1]) + grow), q[0], z + (q[4] if q.size() > 4 else 0.0))
