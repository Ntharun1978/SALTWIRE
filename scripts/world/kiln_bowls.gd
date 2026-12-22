class_name KilnBowls
extends Node3D
## Quest B2: four bowls on a bench, one honest crack, and an empty window that wants the right one.

const REAL: int = 2

var region: RegionKiln
var cart: KilnCart
var _bowls: Array[Node3D] = []
var _placed: Node3D
var _image: Breakfast
var _pane: MeshInstance3D


func _ready() -> void:
	cart = KilnCart.new()
	cart.region = region
	region.add_child.call_deferred(cart)
	for i: int in 4:
		var n: Node3D = Node3D.new()
		var k: MeshKit = MeshKit.new(40)
		KilnParts.bowl(k, Art.c("glass_pale"), "real" if i == REAL else "copy")
		var m: MeshInstance3D = k.node()
		m.scale = Vector3.ONE * 1.5
		n.add_child(m)
		add_child(n)
		n.global_position = spot(i)
		n.rotation.y = PI
		var take: Interactable = Interactable.make("step_take", 1.5, _take.bind(i), func() -> bool: return is_open() and held() != i)
		take.position = Vector3(0, -1.0, -1.2)
		n.add_child(take)
		_bowls.append(n)
	var place: Interactable = Interactable.make("step_place", 2.6, _place, func() -> bool: return is_open() and held() >= 0)
	place.priority = 1
	add_child(place)
	place.global_position = region.pt("EMPTY_WINDOW") + Vector3(0, 0, 0.8)
	_make_window()
	refresh()


func is_open() -> bool:
	return QuestBook.is_open("Q_B2") and not has_placed()


func has_placed() -> bool:
	return QuestBook.puzzle("bowl_placed", false)


func held() -> int:
	return int(QuestBook.puzzle("bowl", -1))


func spot(i: int) -> Vector3:
	return region.pt("BOWLS") + Vector3(-3.6 + i * 2.4, 1.02, 2.4)


func _take(i: int) -> void:
	QuestBook.set_puzzle("bowl", i)
	Audio.play("bowl_tap" if i == REAL else "thread_lock", spot(i))
	Events.toast.emit(Data.text("bowl_real" if i == REAL else "bowl_copy"))
	refresh()


func _place() -> void:
	if held() != REAL:
		QuestBook.set_puzzle("bowl", -1)
		Audio.play("thread_fail", _placed.global_position)
		Events.toast.emit(Data.text("bowl_wrong"))
		refresh()
		return
	QuestBook.set_puzzle("bowl_placed", true)
	Audio.play("motif_2", _placed.global_position)
	refresh()
	Dialogue.request("B2_BOWL")


func _make_window() -> void:
	## A pane that stays dark until the bowl stands on its sill. Then the recording goes on behind it.
	var w: Vector3 = region.pt("EMPTY_WINDOW") + Vector3(0, 0, -0.7)
	_placed = Node3D.new()
	var k: MeshKit = MeshKit.new(40)
	KilnParts.bowl(k, Art.c("glass_pale"), "real")
	var m: MeshInstance3D = k.node()
	m.scale = Vector3.ONE * 1.5
	_placed.add_child(m)
	add_child(_placed)
	_placed.global_position = w + Vector3(0, 0.92, 0.1)
	_placed.rotation.y = 0.0
	_pane = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(4.8, 2.6)
	_pane.mesh = q
	_pane.material_override = Art.own("pane")
	_pane.material_override.set_shader_parameter("tint", Art.c("glass_deep"))
	add_child(_pane)
	_pane.global_position = w + Vector3(0, 2.2, -0.1)
	_image = Breakfast.make("parcel")
	add_child(_image)
	_image.global_position = w + Vector3(0, 0.15, -2.4)
	var table: MeshKit = MeshKit.new(3)
	KilnParts.table(table)
	var t: MeshInstance3D = table.node()
	_image.add_child(t)


func refresh() -> void:
	var done: bool = has_placed()
	for i: int in 4:
		_bowls[i].visible = i != held() and not (done and i == REAL)
	_placed.visible = done
	_image.visible = done
	_image.set_process(done)
	_pane.material_override.set_shader_parameter("fog", 0.08 if done else 0.9)


func goal() -> Vector3:
	if not QuestBook.puzzle("cart_left", false):
		return region.pt("CART_VENT") if cart.rail() == "" else cart.global_position
	return region.pt("BOWLS") if held() < 0 else region.pt("EMPTY_WINDOW")


func goal_step() -> int:
	if not QuestBook.puzzle("cart_left", false):
		return 0 if cart.rail() == "" else 1
	return 2 if held() < 0 else 3
