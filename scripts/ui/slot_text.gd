class_name SlotText
## One-line description of a save slot.


static func summary(n: int) -> String:
	var s: Dictionary = SaveStore.peek(n)
	if s.is_empty():
		return Data.text("slot_empty", [n])
	var place: String = Data.text("region_" + s["region"])
	return Data.text("slot_line", [n, place, goal(s), clock(s["playtime_s"]), date(s["saved_at"])])


static func goal(s: Dictionary) -> String:
	return Data.text("free_sailing") if str(s["tracked"]) == "" or Data.quest(s["tracked"]).is_empty() else LetterText.title(s["tracked"])


static func clock(seconds: float) -> String:
	var m: int = int(seconds / 60.0)
	return "%d:%02d" % [int(m / 60.0), m % 60]


static func date(unix: float) -> String:
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix))
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]
