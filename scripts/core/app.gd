extends Node
## Boot, the screen stack, pause and focus loss.

const SCREENS: Dictionary = {
	"setup": "res://scripts/ui/screens/setup_screen.gd",
	"title": "res://scripts/ui/screens/title_screen.gd",
	"voyage": "res://scripts/ui/screens/slots_screen.gd",
	"load": "res://scripts/ui/screens/slots_screen.gd",
	"settings": "res://scripts/ui/screens/settings_screen.gd",
	"layout": "res://scripts/ui/screens/layout_screen.gd",
	"credits": "res://scripts/ui/screens/credits_screen.gd",
	"pause": "res://scripts/ui/screens/pause_screen.gd",
	"resume": "res://scripts/ui/screens/resume_screen.gd",
	"recap": "res://scripts/ui/screens/recap_screen.gd",
	"defeat": "res://scripts/ui/screens/defeat_screen.gd",
	"chart": "res://scripts/ui/screens/chart_screen.gd",
	"bench": "res://scripts/ui/screens/bench_screen.gd",
	"confirm": "res://scripts/ui/screens/confirm_screen.gd",
	"log": "res://scripts/ui/screens/log_screen.gd",
	"ending": "res://scripts/ui/screens/ending_screen.gd",
	"decision": "res://scripts/ui/screens/decision_screen.gd",
	"finale": "res://scripts/ui/screens/finale_screen.gd",
	"practice": "res://scripts/ui/screens/practice_screen.gd",
}
const WORLD: String = "res://scripts/world/world.gd"

var router: InputRouter
var stack: Array[Control] = []
var layer: CanvasLayer
var world: Node = null
var hud: Node = null
var _talking: bool = false
## True while the islands of a voyage are being built.
var loading: bool = false
## Set by the main scene. In unit tests it stays null and no window is touched.
var root_scene: Node = null
var _cover: Node = null


func _init() -> void:
	InputActions.register()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	router = InputRouter.new()
	add_child(router)
	layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_cover = load("res://scripts/ui/travel_cover.gd").new()
	add_child(_cover)
	get_window().size_changed.connect(_fit_window)
	Events.settings_changed.connect(_on_setting)
	_fit_window()
	_on_setting("fps60")


func boot(scene: Node) -> void:
	root_scene = scene
	get_window().title = Data.title()
	push_screen("title")
	if Settings.is_first_launch():
		push_screen("setup")


func _process(_delta: float) -> void:
	# People, water and weather go on while somebody talks. Iri stands still and nothing can hurt her.
	if Dialogue.is_blocking() != _talking:
		_talking = not _talking
		InputActions.release_all()
	var stop: bool = Travel.moving
	for s: Control in stack:
		stop = stop or s.pauses
	if get_tree().paused != stop:
		get_tree().paused = stop
		if stop:
			InputActions.release_all()
	router.set_captured(world != null and stack.is_empty() and not Dialogue.is_blocking())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		back()
	elif event.is_action_pressed("chart") and world != null:
		if stack.is_empty() and not Dialogue.is_blocking() and not Travel.moving:
			push_screen("chart")
		elif top_name() == "chart":
			pop_screen()
	elif event.is_action_pressed("way") and world != null and stack.is_empty() and not Dialogue.is_blocking() and not Travel.moving:
		world.nav.show_way()
	elif event.is_action_pressed("ui_cancel") and not stack.is_empty():
		get_viewport().set_input_as_handled()
		back()


# Screens

func push_screen(screen_name: String, args: Dictionary = {}) -> Control:
	InputActions.release_all()
	var s: Control = load(SCREENS[screen_name]).new()
	s.screen_id = screen_name
	s.args = args
	stack.append(s)
	layer.add_child(s)
	_refresh_visible()
	return s


func pop_screen() -> void:
	if stack.is_empty():
		return
	var s: Control = stack.pop_back()
	s.closing()
	layer.remove_child(s)
	s.queue_free()
	InputActions.release_all()
	_refresh_visible()


func pop_all() -> void:
	while not stack.is_empty():
		pop_screen()


func top_name() -> String:
	return "" if stack.is_empty() else stack.back().screen_id


func has_screen(screen_name: String) -> bool:
	for s: Control in stack:
		if s.screen_id == screen_name:
			return true
	return false


func back() -> void:
	## Closes exactly one layer: the top screen first, then it opens Pause during play.
	if Travel.moving or loading:
		return
	if not stack.is_empty():
		stack.back().on_back()
	elif world != null and not Dialogue.waiting_for_choice:
		push_screen("pause")


func _refresh_visible() -> void:
	for i: int in stack.size():
		stack[i].visible = i == stack.size() - 1 or stack[i + 1].overlay
	if not stack.is_empty():
		stack.back().focus_first()


# Game sessions

func continue_slot(slot: int) -> bool:
	if not SaveStore.load_slot(slot):
		Events.toast.emit(Data.text("load_failed"))
		return false
	enter_world()
	_after_load()
	return true


func open_voyage(slot: int, difficulty: String = "") -> void:
	## What the menus use: the envelope closes, the islands unfold behind it, and it opens on the voyage.
	## With a difficulty it is a new voyage, without one the saved voyage of that slot.
	if loading:
		return
	if difficulty != "":
		SaveStore.new_game(slot, difficulty)
	elif not SaveStore.load_slot(slot):
		Events.toast.emit(Data.text("load_failed"))
		return
	loading = true
	await _cover.run(true, "unfolding")
	_make_world(true)
	world.progress.connect(_cover.show_progress)
	await world.built
	_add_hud()
	loading = false
	if difficulty == "":
		_after_load()
	await _cover.run(false)


func _after_load() -> void:
	if SaveStore.recovered_from != "":
		Events.toast.emit(Data.text("recovered"))
	if SaveStore.state["last_event"] != "new_voyage":
		push_screen("recap")


func enter_world() -> void:
	_make_world(false)
	_add_hud()


func _make_world(in_steps: bool) -> void:
	leave_world()
	pop_all()
	Dialogue.reset()
	world = load(WORLD).new()
	world.name = "World"
	world.in_steps = in_steps
	Dialogue.held = in_steps
	var parent: Node = root_scene if root_scene != null else get_tree().root
	parent.add_child(world)


func _add_hud() -> void:
	hud = load("res://scripts/ui/hud.gd").new()
	add_child(hud)


func leave_world() -> void:
	InputActions.release_all()
	Audio.stop_layers()
	if hud != null:
		hud.queue_free()
		hud = null
	if world != null:
		world.get_parent().remove_child(world)
		world.queue_free()
		world = null
		Travel.world = null
	Dialogue.reset()


func to_title() -> void:
	leave_world()
	SaveStore.close()
	pop_all()
	push_screen("title")


func travel_cover(on: bool) -> void:
	await _cover.run(on)


# Window and lifecycle

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			quit_game()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			lose_focus()


func lose_focus() -> void:
	InputActions.release_all()
	if world == null or loading or not is_inside_tree():
		return
	world.safe_autosave()
	if not has_screen("pause") and not has_screen("resume"):
		push_screen("resume")


func quit_game() -> void:
	if world != null and not loading:
		world.safe_autosave()
	get_tree().quit()


func _on_setting(key: String) -> void:
	if key == "fps60":
		Engine.max_fps = 60 if Settings.get_value("fps60") else 30
		if not OS.has_feature("mobile"):
			Engine.max_fps = 60
	if key == "rich_detail":
		_fit_window()


func _fit_window() -> void:
	## One interface unit is one dp on a phone. On a desktop the window acts as a 400 dp tall screen.
	var w: Window = get_window()
	if DisplayServer.get_name() == "headless":
		return
	var factor: float = maxf(w.size.y / 400.0, 0.5)
	if OS.has_feature("mobile"):
		factor = clampf(DisplayServer.screen_get_dpi() / 160.0, 0.75, w.size.y / 320.0)
		w.scaling_3d_scale = world_scale(w.size.y, Settings.get_value("rich_detail"))
	w.content_scale_factor = factor


static func world_scale(lines: int, rich: bool) -> float:
	## The world is drawn with a limited number of lines and stretched. Words and buttons keep every pixel of the screen.
	return clampf((900.0 if rich else 600.0) / maxf(lines, 1.0), 0.4, 1.0)


func safe_rect() -> Rect2:
	## Usable area in interface units, after cutouts.
	var w: Window = get_window()
	var full: Vector2 = w.get_visible_rect().size
	var pad: Vector2 = Vector2(24, 0)
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var f: float = maxf(w.content_scale_factor, 0.01)
		var left: float = maxf(safe.position.x / f, 16.0)
		var right: float = maxf((w.size.x - safe.end.x) / f, 16.0)
		return Rect2(left, 0.0, maxf(full.x - left - right, 100.0), full.y)
	return Rect2(pad, full - pad * 2.0)
