extends Node
## Posts, travel rules, safe pads and skiff recall. The world node registers itself here.

var world: Node = null
var moving: bool = false
## Tests and the recovery path set this to make the next load fail.
var fail_next_load: bool = false


func all_posts() -> Dictionary:
	return Data.file("presentation_r1")["posts"]


func posts() -> Dictionary:
	## The posts Iri can know about. "after" names the puzzle piece that puts a hidden place on her chart.
	var out: Dictionary = {}
	for id: String in all_posts():
		if not all_posts()[id].has("after") or QuestBook.puzzle(all_posts()[id]["after"], false):
			out[id] = all_posts()[id]
	return out


func pad(post_id: String) -> Vector3:
	var p: Dictionary = all_posts()[post_id]
	return Data.point(p["area"], post_id)


func radio_ready() -> bool:
	return world == null or world.is_radio_time()


func blocked_reason(post_id: String) -> String:
	## Empty when travel is allowed, otherwise a text key that explains why not.
	if moving:
		return "travel_busy"
	if not QuestBook.has_post(post_id):
		return "travel_unstamped"
	if world == null:
		return "travel_busy"
	return world.travel_block()


func go_to_post(post_id: String) -> bool:
	if blocked_reason(post_id) != "":
		return false
	moving = true
	var info: Dictionary = all_posts()[post_id]
	var origin: Dictionary = world.snapshot_player()
	InputActions.release_all()
	await App.travel_cover(true)
	var ok: bool = not fail_next_load and await world.ensure_region(info["region"])
	fail_next_load = false
	if not ok:
		world.restore_player(origin)
		await App.travel_cover(false)
		moving = false
		Events.toast.emit(Data.text("travel_failed"))
		return false
	var landing: Dictionary = safe_landing(post_id)
	world.arrive(landing["pos"], landing["yaw"], info["region"])
	recall_skiff(info["region"])
	SaveStore.commit("arrived_" + landing["post"])
	await App.travel_cover(false)
	moving = false
	return true


func safe_landing(post_id: String) -> Dictionary:
	## The post itself, then the region's dock pad, then the Quay.
	var tries: Array[String] = [post_id, fallback_post(all_posts()[post_id]["region"]), "POST_H0"]
	for id: String in tries:
		var spot: Vector3 = landing_spot(id)
		if world.is_pad_safe(spot):
			return {"post": id, "pos": spot, "yaw": Geo.yaw_to(spot, facing_point(id))}
	return {"post": "POST_H0", "pos": landing_spot("POST_H0"), "yaw": 0.0}


func landing_spot(post_id: String) -> Vector3:
	## A little in front of the post, on the side it faces.
	var at: Vector3 = pad(post_id)
	return at + Geo.flat(facing_point(post_id) - at).normalized() * 1.8


func facing_point(post_id: String) -> Vector3:
	var p: Dictionary = all_posts()[post_id]
	return Data.point(p["area"], p["face"])


func fallback_post(region: String) -> String:
	return Data.file("presentation_r1")["region_fallback"][region]


func recall_skiff(region: String) -> void:
	if world != null and QuestBook.has_grant("skiff"):
		world.recall_skiff_to_dock(region)
