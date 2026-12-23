extends Node

func _logic(size: Vector2 = Vector2(800, 360)) -> TouchLogic:
	TestKit.fresh(get_tree(), "touch")
	var t: TouchLogic = TouchLogic.new()
	t.rebuild(size, Rect2(24, 0, size.x - 48, size.y))
	return t


func test_held_finger_and_second_action() -> String:
	var t: TouchLogic = _logic()
	var m: Vector2 = t.layout["move"]["centre"]
	t.press(0, m)
	t.drag(0, m + Vector2(0, -60))
	t.press(1, t.layout["strike"]["centre"])
	var both: bool = Input.is_action_pressed("move_up") and Input.is_action_pressed("strike")
	t.release(1, Vector2.ZERO)
	var still: bool = Input.is_action_pressed("move_up") and not Input.is_action_pressed("strike")
	t.cancel_all()
	return "" if both and still and not Input.is_action_pressed("move_up") else "move and strike do not combine"


func test_drag_across_strike_never_attacks() -> String:
	var t: TouchLogic = _logic()
	var s: Vector2 = t.layout["strike"]["centre"]
	t.press(3, s + Vector2(-140, -90))
	for i: int in 20:
		t.drag(3, s + Vector2(-140, -90).lerp(Vector2(20, 10), i / 19.0))
		if Input.is_action_pressed("strike"):
			return "a camera swipe attacked"
	var looked: bool = Look.take().length() > 5.0
	t.release(3, s)
	return "" if looked and Look.tap == null else "the swipe did not look, or counted as a tap"


func test_focus_loss_clears_everything() -> String:
	var t: TouchLogic = _logic()
	t.press(0, t.layout["move"]["centre"])
	t.drag(0, t.layout["move"]["centre"] + Vector2(50, 0))
	t.press(1, t.layout["dodge"]["centre"])
	t.cancel_all()
	return "" if t.fingers.is_empty() and not Input.is_action_pressed("move_right") and not Input.is_action_pressed("dodge") else "input stuck"


func test_mirroring() -> String:
	var t: TouchLogic = _logic()
	var before: float = t.layout["strike"]["centre"].x
	Settings.set_value("left_handed", true)
	t.rebuild(t.size, t.inset)
	var ok: bool = absf(t.layout["strike"]["centre"].x - (800.0 - before)) < 1.0 and t.role_at(Vector2(700, 280)) == "move"
	Settings.set_value("left_handed", false)
	return "" if ok else "layout did not mirror"


func test_all_screen_sizes_and_scales() -> String:
	for s: Array in Data.file("hud")["test_screens_dp"]:
		for scale: float in [0.8, 1.0, 1.4]:
			var t: TouchLogic = _logic(Vector2(s[0], s[1]))
			Settings.set_value("button_scale", scale)
			t.rebuild(t.size, t.inset)
			var ids: Array = t.layout.keys()
			for i: int in ids.size():
				var a: Dictionary = t.layout[ids[i]]
				var r: float = a["diameter"] / 2.0
				if a["diameter"] < 48.0 or a["centre"].x - r < 0 or a["centre"].x + r > s[0] or a["centre"].y + r > s[1] + 0.5 or a["centre"].y - r < -0.5:
					return "%s at %s x%.1f is off the edge or too small" % [ids[i], s, scale]
				for j: int in range(i + 1, ids.size()):
					var b: Dictionary = t.layout[ids[j]]
					if a["centre"].distance_to(b["centre"]) - (a["diameter"] + b["diameter"]) / 2.0 < 7.5:
						return "%s touches %s at %s x%.1f" % [ids[i], ids[j], s, scale]
	Settings.set_value("button_scale", 1.0)
	return ""


func test_short_tap_selects_a_target() -> String:
	var t: TouchLogic = _logic()
	t.press(2, Vector2(430, 120))
	t.release(2, Vector2(431, 121))
	var ok: bool = Look.tap is Vector2
	Look.clear()
	return "" if ok else "tap was not seen"
