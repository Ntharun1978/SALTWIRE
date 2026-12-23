class_name LetterText
## Words for the letters and people pages. Reads only what the player has already heard.


static func title(id: String) -> String:
	var q: Dictionary = Data.quest(id)
	return Data.boss(q["boss"])["name"] if q.has("boss") else q["title"]


static func met_people() -> Array[String]:
	var out: Array[String] = []
	var known: Dictionary = Data.file("presentation_r1")["people"]
	for id: String in SaveStore.state.get("scenes_heard", []):
		for line: Array in Data.scene(id).get("lines", []):
			if known.has(line[0]) and not line[0] in out:
				out.append(line[0])
	return out
