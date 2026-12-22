class_name Look
## Look movement collected from touch or mouse until the camera consumes it.

static var _pending: Vector2 = Vector2.ZERO
## Screen position of the last short tap in the look area, or null.
static var tap: Variant = null


static func add(delta_degrees: Vector2) -> void:
	_pending += delta_degrees


static func take() -> Vector2:
	var out: Vector2 = _pending
	_pending = Vector2.ZERO
	return out


static func clear() -> void:
	_pending = Vector2.ZERO
	tap = null
