class_name Ui
## Shared look for menus and HUD. Colours come from data/colours_r1.json.

const TEXT_FONT: String = "res://assets/fonts/AlegreyaSans-Medium.ttf"
const BOLD_FONT: String = "res://assets/fonts/AlegreyaSans-Bold.ttf"


static func col(id: String) -> Color:
	return Color(Data.file("colours_r1")["ui"][id])


static func font(bold: bool = false) -> Font:
	return load(BOLD_FONT if bold else TEXT_FONT)


static func px(base: float) -> int:
	return roundi(base * float(Settings.get_value("text_size")))


static func ink() -> Color:
	return Color.WHITE if Settings.get_value("high_contrast") else col("text")


static func back() -> Color:
	return Color(0, 0, 0, 0.94) if Settings.get_value("high_contrast") else col("panel")


static func box(fill: Color, radius: float = 10.0, pad: float = 12.0, edge: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = fill
	b.set_corner_radius_all(int(radius))
	b.set_content_margin_all(pad)
	if edge.a > 0.0:
		b.border_color = edge
		b.set_border_width_all(2)
	return b


static func label(text: String, base: float = 15.0, bold: bool = false, wrap: bool = true) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", font(bold))
	l.add_theme_font_size_override("font_size", px(base))
	l.add_theme_color_override("font_color", ink())
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func outline(l: Label) -> Label:
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.12, 0.85))
	return l


static func button(text: String, action: Callable, base: float = 16.0) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(48, 48)
	b.add_theme_font_override("font", font(true))
	b.add_theme_font_size_override("font_size", px(base))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, ink())
	b.add_theme_color_override("font_disabled_color", Color(ink(), 0.4))
	b.add_theme_stylebox_override("normal", box(col("button"), 8, 10))
	b.add_theme_stylebox_override("hover", box(col("button").lightened(0.1), 8, 10))
	b.add_theme_stylebox_override("pressed", box(col("button").lightened(0.22), 8, 10))
	b.add_theme_stylebox_override("disabled", box(Color(col("button"), 0.35), 8, 10))
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 8, 10, col("focus")))
	b.pressed.connect(func() -> void:
		Audio.play("ui_tap")
		action.call())
	return b


static func column(gap: int = 8) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func row(gap: int = 8) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func scroll(child: Control) -> ScrollContainer:
	var s: ScrollContainer = ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.follow_focus = true
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


static func panel(child: Control, fill: Variant = null) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(back() if fill == null else fill, 14, 16))
	p.add_child(child)
	return p
