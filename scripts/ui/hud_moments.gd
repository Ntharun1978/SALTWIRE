extends Control
## Big moments, one at a time: a new place, a guardian's name, a delivered letter, a stamped post.
## They wait while a menu or a conversation is open.

const STAY_S: float = 3.2

var _queue: Array[Callable] = []
var _card: Control = null
var _left: float = 0.0
var _region: String = ""
## The place to name next. Only the newest counts, so a quick traveller never sees an old name.
var _place: String = ""
var _names_place: bool = false
var _boss_first: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.quest_completed.connect(_on_quest)
	Events.post_stamped.connect(func(id: String) -> void: _queue.append(_post_card.bind(id)))
	Events.boss_changed.connect(func(boss: Node) -> void:
		_boss_first = boss != null
		if boss != null:
			_queue.push_front(_boss_card.bind(boss.display_name())))


func clear() -> void:
	_queue.clear()
	_place = ""
	_boss_first = false
	if _card != null:
		_card.queue_free()
		_card = null
	_left = 0.0


func is_showing() -> bool:
	return _card != null


func place(region: String) -> void:
	_place = region
	if _names_place:
		_left = minf(_left, 0.45)


func _on_quest(id: String) -> void:
	_queue.append((_free_card if id.begins_with("B_") else _quest_card).bind(id))


func _process(delta: float) -> void:
	if App.world == null or not is_visible_in_tree():
		return
	if App.world.region_now != _region:
		_region = App.world.region_now
		_place = ""
		if _region != "SEA" and Data.file("strings").has("region_" + _region):
			place(_region)
	if _card != null:
		_left -= delta
		if _left < 0.45:
			_card.modulate.a = clampf(_left / 0.45, 0.0, 1.0)
		if _left <= 0.0:
			_card.queue_free()
			_card = null
	elif (not _queue.is_empty() or _place != "") and (_boss_first or App.world.active_encounter() == ""):
		# Only a guardian's name may appear in a fight. The rest waits until it is over.
		_names_place = _place != "" and not _boss_first
		_boss_first = false
		_show(_place_card(_place) if _names_place else _queue.pop_front().call())
		if _names_place:
			_place = ""


func _show(card: Control) -> void:
	_card = card
	_left = STAY_S if _queue.is_empty() else STAY_S * 0.7
	_hush(card)
	add_child(card)
	card.size = card.get_combined_minimum_size()
	card.position = Vector2(roundf((size.x - card.size.x) / 2.0), _top())
	Motion.enter(card, 0, Vector2(0, -14))


func _top() -> float:
	## Under the compass and its words.
	return 44.0 + Ui.px(13) + (Ui.px(16) + 24.0 if App.world.boss != null else 0.0)


func _hush(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: Node in c.get_children():
		if k is Control:
			_hush(k)


func _dark(over: String, big: String, stamp: StampView, size_px: float = 28.0) -> Control:
	## A soft dark band with a stamp, a small line and a large name.
	var h: HBoxContainer = Ui.row(16)
	if stamp != null:
		h.add_child(stamp)
		Motion.thump(stamp, 0.18)
	var v: VBoxContainer = Ui.column(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	# Between the outer buttons, which stay in reach while the card shows.
	var room: float = App.safe_rect().size.x - 176.0 - (74.0 if stamp != null else 0.0)
	var name_label: Label = Ui.light(Ui._label(big, Ui.capitals(800), size_px, Ui.ink(), false))
	while name_label.get_theme_font("font").get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, name_label.get_theme_font_size("font_size")).x > room and Ui.px(size_px) > 16:
		size_px -= 1.0
		name_label.add_theme_font_size_override("font_size", Ui.px(size_px))
	if over != "":
		v.add_child(Ui.light(Ui._label(over, Ui.italic(600), 16, Ui.ink(), false), Ui.ink() if Ui.strong() else Ui.col("brass_light")))
	v.add_child(name_label)
	v.add_child(ThreadRule.make(0.3, Color.WHITE if Ui.strong() else Ui.col("brass_light")))
	h.add_child(v)
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", BandBox.make())
	p.add_child(h)
	return p


func _place_card(region: String) -> Control:
	return _dark("", Data.text("region_" + region), StampView.make("stamp_" + region, Ui.region_ink(region), 58, "", Data.text("region_" + region)), 32.0)


func _boss_card(boss_name: String) -> Control:
	return _dark(Data.text("boss_intro"), boss_name, null, 32.0)


func _free_card(id: String) -> Control:
	return _dark(Data.text("boss_freed"), LetterText.title(id), null, 30.0)


func _post_card(id: String) -> Control:
	var post: Dictionary = Travel.posts()[id]
	var stamp: StampView = StampView.make("stamp_" + str(post["region"]), Ui.region_ink(post["region"]), 58, "", post["name"])
	return _dark(Data.text("post_done"), post["name"], stamp, 26.0)


func _quest_card(id: String) -> Control:
	## A letter with its postmark. What it brought is listed under the title.
	var region: String = SeaChart.quest_region(id)
	var h: HBoxContainer = Ui.row(14)
	var stamp: StampView = StampView.make("stamp_" + region, Ui.region_ink(region), 56, "", Data.text("region_" + region))
	h.add_child(stamp)
	Motion.thump(stamp, 0.22)
	var v: VBoxContainer = Ui.column(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Ui._label(Data.text("letters_done"), Ui.italic(600), 15, Ui.pen_soft(), false))
	v.add_child(Ui.title(LetterText.title(id), 22, false))
	var gifts: HBoxContainer = Ui.row(6)
	for grant: String in Data.quest(id)["grants"]:
		var icon_id: String = {"seal": "seal", "skiff": "skiff", "tuck": "travel", "spool": "thread", "flask": "heal"}.get(grant, "slip" if grant.begins_with("slip") else "people" if grant.begins_with("volunteer") else "")
		if icon_id != "":
			gifts.add_child(Ui.glyph(icon_id, 20, Ui.pen_soft()))
	if gifts.get_child_count() > 0:
		v.add_child(gifts)
	else:
		gifts.free()
	h.add_child(v)
	h.add_child(Ui.gap(1))
	var p: PanelContainer = PanelContainer.new()
	var box: InkBox = InkBox.sheet(14)
	p.add_theme_stylebox_override("panel", box)
	p.add_child(h)
	return p
