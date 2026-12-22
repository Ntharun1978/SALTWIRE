extends Node

func test_back_closes_one_layer_at_a_time() -> String:
	TestKit.fresh(get_tree(), "shell")
	App.push_screen("title")
	App.push_screen("settings")
	App.push_screen("layout")
	var depths: Array = [App.stack.size()]
	App.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	depths.append(App.stack.size())
	App.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	depths.append(App.stack.size())
	App.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	var asks: bool = App.top_name() == "confirm"
	App.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	var at_title: bool = App.top_name() == "title"
	App.pop_all()
	return "" if depths == [3, 2, 1] and asks and at_title else "layers closed wrongly: %s" % [depths]


func test_every_title_screen_builds() -> String:
	TestKit.fresh(get_tree(), "shell")
	for id: String in ["setup", "title", "voyage", "load", "settings", "layout", "credits", "resume", "log"]:
		var s: Control = App.push_screen(id)
		await get_tree().process_frame
		if s.get_child_count() == 0:
			return id + " is empty"
		App.pop_screen()
	return ""


func test_a_voyage_opens_in_steps_behind_the_cover() -> String:
	TestKit.fresh(get_tree(), "steps")
	Settings.set_value("reduced_motion", true)
	App.push_screen("title")
	App.open_voyage(2, "voyage")
	App.open_voyage(2, "voyage")
	var most: float = 0.0
	var frozen: bool = true
	var frames: int = 0
	while App.loading and frames < 600:
		frames += 1
		App.back()
		if App.world != null:
			most = maxf(most, App.world.regions.size())
			frozen = frozen and App.world.process_mode == Node.PROCESS_MODE_DISABLED
		await get_tree().process_frame
	var ok: bool = not App.loading and App.world != null and App.world.player != null and App.hud != null and App.stack.is_empty() and most >= 1.0
	for i: int in 60:
		await get_tree().process_frame
	ok = ok and App.world.can_process() and App.world.player.is_on_floor()
	var note: String = "loading %s frozen %s stack %d floor %s" % [App.loading, frozen, App.stack.size(), App.world.player.is_on_floor()]
	Settings.set_value("reduced_motion", false)
	App.leave_world()
	App.pop_all()
	return "" if ok and frozen else note
