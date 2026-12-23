class_name WayRules
## Answers the `when` lines of data/ways.json, such as "done:Q_A1" or "bridge:BR_A_SHORTCUT|thread:SHORTCUT_RING_TOP".


static func holds(rule: String) -> bool:
	if rule == "":
		return true
	for either: String in rule.split("|"):
		var all: bool = true
		for part: String in either.split("&"):
			all = all and _one(part)
		if all:
			return true
	return false


static func _one(part: String) -> bool:
	var kind: String = part.get_slice(":", 0)
	var id: String = part.get_slice(":", 1)
	match kind:
		"done": return QuestBook.is_done(id)
		"grant": return QuestBook.has_grant(id)
		"bridge": return QuestBook.has_bridge(id)
		"found": return QuestBook.has_discovery(id)
		"heard": return Dialogue.heard(id)
		"thread": return _spans(id)
		"puzzle":
			if ">=" in id:
				return int(QuestBook.puzzle(id.get_slice(">=", 0), 0)) >= int(id.get_slice(">=", 1))
			if "=" in id:
				return str(QuestBook.puzzle(id.get_slice("=", 0), "")) == id.get_slice("=", 1)
			return bool(QuestBook.puzzle(id, false))
	push_error("Unknown rule " + part)
	return false


static func _spans(ring: String) -> bool:
	## Whether Iri's own thread holds between this ring and its partner right now.
	if App.world == null or App.world.player == null:
		return false
	var b: ThreadBridge = App.world.player.thread.bridge
	return b != null and is_instance_valid(b) and b.formed and ring in [b.from_id, b.to_id]
