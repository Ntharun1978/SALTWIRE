extends SceneTree
## Turns build/people/parts.json and parts.bin, written by tools/make_people.py, into assets/people/parts.res.


func _initialize() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build/people/parts.json"))
	var bin: PackedByteArray = FileAccess.get_file_as_bytes("res://build/people/parts.bin")
	var store: PeopleStore = PeopleStore.new()
	for id: String in index:
		var out: Dictionary = {"morphs": {}}
		for key: String in index[id]:
			var q: Variant = index[id][key]
			if key == "slots":
				out["slots"] = PackedStringArray(q)
			elif key == "morphs":
				for m: String in q:
					out["morphs"][m] = _read(bin, q[m])
			else:
				out[key] = _read(bin, q)
		store.parts[id] = out
	print(error_string(ResourceSaver.save(store, "res://assets/people/parts.res", ResourceSaver.FLAG_COMPRESS)), " ", store.parts.size(), " parts")
	quit()


func _read(bin: PackedByteArray, q: Array) -> Variant:
	var b: PackedByteArray = bin.slice(int(q[1]), int(q[1]) + int(q[2]))
	match q[0]:
		"v3": return b.to_vector3_array()
		"v2": return b.to_vector2_array()
		"c4": return b.to_color_array()
		"f1": return b.to_float32_array()
		"i4": return b.to_int32_array()
	return b
