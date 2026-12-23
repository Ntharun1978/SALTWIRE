class_name HallKit
## Puts a sorting hall into the test world where Bellwake will hold it, with every quest before it done.

const FULL: Array[String] = ["Q_00", "Q_A1", "B_MA", "Q_A2", "B_GA", "Q_A3", "Q_B1", "B_MB", "Q_B2", "B_GB", "Q_B3", "Q_C1", "B_MC", "Q_C2", "B_GC", "Q_C3",
	"Q_D1", "B_MD", "Q_D2", "B_GD", "Q_D3", "Q_40", "Q_41", "Q_42", "Q_43"]
const SIDES: Array[String] = ["S_A1", "S_B1", "S_C1", "S_D1"]


static func grant(last: String = "Q_43") -> void:
	for id: String in FULL:
		QuestBook.complete(id)
		if id == last:
			break
	SaveStore.state["scene_queue"].clear()
	QuestBook.set_puzzle("has_flask", true)


static func hall(world: Node) -> SortingHall:
	var h: SortingHall = SortingHall.new()
	h.position = Geo.to_world(0, 1080, 46)
	world.add_child(h)
	return h


static func stand(h: SortingHall, east: float, north: float, look: Vector3, up: float = 0.1) -> void:
	var at: Vector3 = h.to_global(Geo.to_world(east, north, up))
	App.world.player.place(at, Geo.yaw_to(at, look))


static func buttons(text: String) -> Array:
	## Buttons with these words on the screen that lies on top.
	return App.stack[-1].find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text)


static func pick(id: String) -> bool:
	## On the decision screen: the card, then the one confirmation.
	var tree: SceneTree = App.get_tree()
	var cards: Array = buttons(Data.text("decide_pick"))
	var at: int = Decision.OPTIONS.find(id)
	if App.top_name() != "decision" or at >= cards.size():
		return false
	cards[at].pressed.emit()
	await tree.process_frame
	await tree.process_frame
	var yes: Array = buttons(Data.text("decide_yes"))
	if yes.size() != 1:
		return false
	yes[0].pressed.emit()
	await tree.process_frame
	return Decision.chosen() == id
