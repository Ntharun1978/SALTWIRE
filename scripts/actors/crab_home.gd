class_name CrabHome
extends RefCounted
## After the fight the Inward Light walks out through the sea gate and settles on the outer reef, looking outwards.

const WALK: float = 5.5

var light: InwardLight
var at_sea: bool = false
var _trail: Array[Vector3] = []


func _init(owner: InwardLight) -> void:
	light = owner


func leave() -> void:
	var r: RegionDeep = light.region
	_trail = [light.arena_centre + Geo.to_world(13, 0, 0), light.arena_centre + Geo.to_world(26, 0, 0), r.enu(70, 0, 0), r.enu(130, 6, 0), r.pt("REEF_LIGHT")]


func walk(delta: float) -> void:
	if _trail.is_empty():
		return
	var to: Vector3 = Geo.flat(_trail[0] - light.spot)
	light.yaw = lerp_angle(light.yaw, atan2(-to.x, -to.z), 1.0 - exp(-2.5 * delta))
	light.spot += to.limit_length(WALK * delta)
	light.spot.y = lerpf(light.spot.y, light.floor_at(light.spot), 1.0 - exp(-4.0 * delta))
	if to.length() < 1.0:
		_trail.pop_front()
		if _trail.is_empty():
			settle()


func settle() -> void:
	## It hangs from the ground here, so that ships see it from far away while the island rests.
	at_sea = true
	var model: CrabModel = light.model
	light.spot = light.region.pt("REEF_LIGHT")
	light.spot.y = light.floor_at(light.spot)
	light.yaw = -PI / 2.0
	if model.get_parent() == light:
		light.remove_child(model)
		light.region.keep_far(model)
	CaveKit.limit(model, 0.0)
	model.stand(light.spot, light.yaw)
	if light.state != Boss.State.DORMANT:
		light.go(Boss.State.DORMANT)


func look_out(delta: float) -> void:
	var model: CrabModel = light.model
	model.eye_yaw = light.yaw + 1.1 * sin(light.time * 0.25)
	model.narrow = 0.1
	model.power = 1.2
	model.warm = 1.0
	model.duck = 0.0
	model.pose(delta)
