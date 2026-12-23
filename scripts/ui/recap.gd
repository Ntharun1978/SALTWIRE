class_name Recap
## Plain sentences built from the last committed save.


static func lines() -> Array[String]:
	var s: Dictionary = SaveStore.state
	var out: Array[String] = [last_event(String(s["last_event"]))]
	var q: Dictionary = Data.quest(s["tracked"])
	if not q.is_empty():
		out.append(q["next_step"])
	var post: String = nearest_post(s)
	if post != "":
		out.append(Data.text("recap_post", [Travel.posts()[post]["name"]]))
	return out


static func last_event(id: String) -> String:
	var table: Dictionary = Data.file("strings")["events"]
	if table.has(id):
		return table[id]
	for key: String in table:
		if id.begins_with(key):
			return table[key]
	return table["default"] % Data.text("region_" + SaveStore.state["region"])


static func nearest_post(s: Dictionary) -> String:
	var p: Array = s["safe_transform"]["pos"]
	var here: Vector3 = Vector3(p[0], p[1], p[2])
	var best: String = ""
	var best_d: float = INF
	for id: String in s["posts"]:
		var d: float = Travel.pad(id).distance_to(here)
		if d < best_d:
			best = id
			best_d = d
	return best
