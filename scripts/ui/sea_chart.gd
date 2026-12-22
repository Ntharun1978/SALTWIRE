class_name SeaChart
## What the chart knows about the sea: regions, their centres and the lanes between them.
## Reads data/regions.json when it is there. Without it the first voyage's single lane remains.

const FIRST: Dictionary = {"H": "quay", "A": "rainroot"}


static func _file() -> Dictionary:
	var f: Variant = Data.file("regions")
	return f if f is Dictionary else {}


static func area(region: String) -> String:
	var all: Dictionary = _file().get("regions", {})
	return all[region].get("area", "") if all.has(region) else FIRST.get(region, "")


static func centre(region: String) -> Variant:
	## Where lanes meet a region: its dock if the layout has one, else its origin. Null for an unknown region.
	var a: String = area(region)
	var layout: Dictionary = Data.file("layout_r1")
	if a == "" or not layout["origins"].has(a):
		var marks: Dictionary = Data.file("presentation_r1")["landmarks"]
		return Geo.to_world(marks[region]["at"][0], marks[region]["at"][1]) if marks.has(region) else null
	return Data.point(a, "DOCK") if layout.has(a) and layout[a].has("DOCK") else Data.origin(a)


static func lanes() -> Array:
	var out: Array = _file().get("lanes", [["H", "A"]]).duplicate()
	if QuestBook.has_grant("northern_channel") and _file().has("northern_channel"):
		out.append(_file()["northern_channel"])
	return out


static func charted(region: String) -> bool:
	## True when the island itself is drawn, so its silhouette is no longer needed.
	return App.world != null and App.world.regions.has(region)


static func lane_name(a: String, b: String) -> String:
	var key: String = "lane_" + (a + b).to_lower()
	var other: String = "lane_" + (b + a).to_lower()
	var words: Dictionary = Data.file("strings")
	return words.get(key, words.get(other, ""))


static func quest_region(id: String) -> String:
	## Q_A1, B_GA, S_A2 and so on carry the island in their name. The rest belong to the Quay or to Bellwake.
	if id == "Q_00":
		return "H"
	if id.begins_with("Q_4") or id.begins_with("Q_5") or id == "B_BF":
		return "E"
	var letter: String = id.substr(3, 1) if id.begins_with("B_") else id.substr(2, 1)
	return letter if letter in ["A", "B", "C", "D"] else "SEA"
