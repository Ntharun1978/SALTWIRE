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
