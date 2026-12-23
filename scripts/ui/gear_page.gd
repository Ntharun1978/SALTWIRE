class_name GearPage
## The Gear tab: weapons with their attack patterns, techniques, the routing card, upgrades and souvenirs.

const TECHS: Dictionary = {"tech_rootline": "vine", "tech_heatstep": "heat", "tech_sailskin": "sail", "tech_shade": "shade"}
const SLIPS: Dictionary = {"slip_name": "A", "slip_memory": "B", "slip_voice": "C", "slip_choice": "D"}
const UPGRADE_ICONS: Dictionary = {"sail": "sail", "flask": "heal", "dodge": "dodge", "tuck": "travel"}


static func make(single: bool, changed: Callable) -> Control:
	var v: VBoxContainer = Ui.column(10)
	var facts: BoxContainer = Ui.column(4) if single else Ui.row(18)
	facts.add_child(_fact("health", Data.text("gear_health", [int(QuestBook.max_health())])))
	facts.add_child(_fact("heal", Data.text("gear_flask", [int(Data.tune("player", "flask_charges")), int(QuestBook.fitting_value("flask_heal_add", 0) + Data.tune("player", "flask_heal"))])))
	facts.add_child(_fact("seal", Data.text("seals_free", [QuestBook.seals_free()])))
	v.add_child(facts)
	v.add_child(LettersPage.heading(Data.text("gear_weapons"), "strike"))
	var arms: BoxContainer = Ui.column(10) if single else Ui.row(12)
	for id: String in Data.file("weapons_r1")["order"]:
		arms.add_child(Ui.grow(_weapon(id, changed)))
	v.add_child(arms)
	v.add_child(Ui.note(Data.text("weapon_moves"), 15))
	v.add_child(LettersPage.heading(Data.text("gear_techs"), "thread"))
	var techs: GridContainer = LettersPage._grid(single)
	for id: String in TECHS:
		techs.add_child(Ui.grow(_line(TECHS[id], Data.text("gear_" + id) if QuestBook.has_grant(id) else Data.text("tech_unknown"), QuestBook.has_grant(id))))
	v.add_child(techs)
	v.add_child(LettersPage.heading(Data.text("gear_card"), "slip"))
	v.add_child(_routing_card())
	_add_upgrades(v, single)
	_add_souvenirs(v, single)
	v.add_child(Ui.button(Data.text("photo"), func() -> void:
		App.pop_screen()
		App.world.enter_photo_mode(), 16, "paper", "photo"))
	return v


static func _fact(icon_id: String, text: String) -> Control:
	var h: HBoxContainer = Ui.row(6)
	h.add_child(Ui.glyph(icon_id, 22))
	h.add_child(Ui.grow(Ui.label(text, 15, true)))
	return Ui.grow(h)


static func _line(icon_id: String, text: String, known: bool) -> Control:
	## "Name. What it does." becomes a bold name over a plain sentence.
	var h: HBoxContainer = Ui.row(10)
	h.add_child(Ui.glyph(icon_id if known else "lock", 26 if known else 18, Ui.region_ink("H") if known else Ui.pen_soft()))
	var words: VBoxContainer = Ui.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var parts: PackedStringArray = text.split(". ", true, 1)
	if parts.size() > 1:
		words.add_child(Ui.label(parts[0], 16, true))
	words.add_child(Ui.soft(parts[-1], 14))
	h.add_child(Ui.grow(words))
	return Ui.card(h, 10)


static func _weapon(id: String, changed: Callable) -> Control:
	var w: Dictionary = Data.file("weapons_r1")[id]
	var owned: bool = w["from"] == "" or QuestBook.is_done(w["from"])
	var worn: bool = owned and QuestBook.puzzle("weapon", "shuttle") == id
	var v: VBoxContainer = Ui.column(3)
	var top: HBoxContainer = Ui.row(8)
	top.add_child(Ui.grow(Ui.title(w["name"] if owned else Data.text("weapon_unknown"), 18)))
	if worn:
		top.add_child(Ui.glyph("check", 20))
	v.add_child(top)
	var pic: TextureRect = TextureRect.new()
	pic.texture = Ui.art("arm_" + id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(90, 74)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.modulate = Color(Ui.pen(), 1.0 if owned else 0.22)
	v.add_child(pic)
	if owned:
		v.add_child(PatternView.make(w))
		v.add_child(Ui.soft(w["about"], 14))
		v.add_child(Ui.label(Data.text("weapon_worn" if worn else "weapon_take"), 14, true))
	else:
		v.add_child(Ui.soft(Data.text("weapon_locked"), 14))
	var b: CardButton = CardButton.make(v, func() -> void:
		QuestBook.set_puzzle("weapon", id)
		changed.call_deferred(), 12)
	b.disabled = not owned or worn
	if worn:
		var box: InkBox = InkBox.card(12)
		box.edge = Ui.pen() if Ui.strong() else Ui.col("plate")
		box.lift = 4.0
		b.add_theme_stylebox_override("disabled", box)
	return b


static func _routing_card() -> Control:
	var h: HBoxContainer = Ui.row(14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for slip: String in SLIPS:
		var region: String = SLIPS[slip]
		var got: bool = slip in SaveStore.state["slips"]
		var s: StampView = StampView.make("stamp_" + region if got else "", Ui.region_ink(region) if got else Ui.pen_soft(), 82, Data.text(slip) if got else "?", Data.text("region_" + region) if got else "")
		s.empty = not got
		h.add_child(s)
	return Ui.card(h, 12)


static func _add_upgrades(v: VBoxContainer, single: bool) -> void:
	var have: Dictionary = SaveStore.state["upgrades"]
	if have.is_empty():
		return
	v.add_child(LettersPage.heading(Data.text("gear_upgrades"), "bench"))
	var g: GridContainer = LettersPage._grid(single)
	for id: String in have:
		g.add_child(Ui.grow(_line(UPGRADE_ICONS[id], Data.text("fit_" + have[id]), true)))
	v.add_child(g)


static func _add_souvenirs(v: VBoxContainer, single: bool) -> void:
	var g: GridContainer = LettersPage._grid(single)
	for id: String in SaveStore.state["claimed"]:
		for grant: String in Data.quest(id)["grants"]:
			var key: String = "gear_" + grant
			if not TECHS.has(grant) and not SLIPS.has(grant) and Data.file("strings").has(key):
				var icon_id: String = "skiff" if grant in ["skiff", "hull_decal", "sail_square"] else "travel" if grant == "tuck" else "thread" if grant == "spool" else "people" if grant.begins_with("volunteer") else "credits"
				g.add_child(Ui.grow(_line(icon_id, Data.text(key), true)))
	if g.get_child_count() == 0:
		g.free()
		return
	v.add_child(LettersPage.heading(Data.text("gear_keepsakes"), "gear"))
	v.add_child(g)
