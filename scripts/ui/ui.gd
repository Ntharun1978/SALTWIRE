class_name Ui
## Shared look for menus and HUD: paper, ink, thread and brass. Colours come from data/colours_r1.json.
## Text on paper uses pen(). Text over the world or on dark plates uses ink().

const TEXT_FONT: String = "res://assets/fonts/AlegreyaSans-Medium.ttf"
const BOLD_FONT: String = "res://assets/fonts/AlegreyaSans-Bold.ttf"
const SERIF_FONT: String = "res://assets/fonts/Alegreya-Variable.ttf"
const ITALIC_FONT: String = "res://assets/fonts/Alegreya-Italic-Variable.ttf"

static var _fonts: Dictionary = {}
## Drawings refer to textures by RID only, so the textures are kept here.
static var _art: Dictionary = {}


static func col(id: String) -> Color:
	return Color(Data.file("colours_r1")["ui"].get(id, "#FFFFFF"))


static func strong() -> bool:
	return Settings.get_value("high_contrast")


static func calm() -> bool:
	return Settings.get_value("reduced_motion")


# Type

static func font(bold: bool = false) -> Font:
	return _font("bold" if bold else "text", BOLD_FONT if bold else TEXT_FONT, 0, {"lnum": 1})


static func serif(weight: int = 700) -> Font:
	return _font("serif%d" % weight, SERIF_FONT, weight, {"lnum": 1})


static func italic(weight: int = 500) -> Font:
	return _font("italic%d" % weight, ITALIC_FONT, weight, {"lnum": 1})


static func capitals(weight: int = 700) -> Font:
	## Small capitals, for names on stamps and signs.
	return _font("caps%d" % weight, SERIF_FONT, weight, {"smcp": 1, "lnum": 1}, 1)


static func _font(key: String, path: String, weight: int, features: Dictionary, spacing: int = 0) -> Font:
	if _fonts.has(key):
		return _fonts[key]
	var f: FontVariation = FontVariation.new()
	f.base_font = load(path)
	var ts: TextServer = TextServerManager.get_primary_interface()
	if weight > 0:
		f.variation_opentype = {ts.name_to_tag("wght"): weight}
	var on: Dictionary = {}
	for tag: String in features:
		on[ts.name_to_tag(tag)] = features[tag]
	f.opentype_features = on
	f.spacing_glyph = spacing
	_fonts[key] = f
	return f


static func px(base: float) -> int:
	return roundi(base * float(Settings.get_value("text_size")))


# Colours that follow the contrast setting

static func ink() -> Color:
	return Color.WHITE if strong() else col("text")


static func pen() -> Color:
	return Color.BLACK if strong() else col("pen")


static func pen_soft() -> Color:
	return Color.BLACK if strong() else col("pen_soft")


static func back() -> Color:
	return Color(0, 0, 0, 0.94) if strong() else col("panel")


static func glass() -> Color:
	return Color(0, 0, 0, 0.9) if strong() else col("glass")


static func region_ink(id: String) -> Color:
	return Color.BLACK if strong() else col("ink_" + id)


# Boxes

static func box(fill: Color, radius: float = 10.0, pad: float = 12.0, edge: Color = Color.TRANSPARENT, width: int = 2) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = fill
	b.set_corner_radius_all(int(radius))
	b.set_content_margin_all(pad)
	if edge.a > 0.0:
		b.border_color = edge
		b.set_border_width_all(width)
	return b


# Words

static func label(text: String, base: float = 15.0, bold: bool = false, wrap: bool = true) -> Label:
	return _label(text, font(bold), base, pen(), wrap)


static func soft(text: String, base: float = 14.0, wrap: bool = true) -> Label:
	return _label(text, font(), base, pen_soft(), wrap)


static func title(text: String, base: float = 24.0, wrap: bool = true) -> Label:
	return _label(text, serif(), base, pen(), wrap)


static func note(text: String, base: float = 16.0, wrap: bool = true) -> Label:
	## Italic serif, for anything written by hand.
	return _label(text, italic(), base, pen(), wrap)


static func _label(text: String, f: Font, base: float, tone: Color, wrap: bool) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", px(base))
	l.add_theme_color_override("font_color", tone)
	l.add_theme_constant_override("line_spacing", 1)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func light(l: Label, tone: Variant = null) -> Label:
	## For words over the world or on a dark plate.
	l.add_theme_color_override("font_color", ink() if tone == null else tone)
	return l


static func outline(l: Label) -> Label:
	light(l)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.12, 0.85))
	return l


static func centre(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# Pictures

static func icon(id: String) -> Texture2D:
	return _picture("res://assets/icons/%s.svg" % id)


static func art(id: String) -> Texture2D:
	return _picture("res://assets/ui/%s.png" % id)


static func _picture(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = load(path) if ResourceLoader.exists(path) else null
	return _art[path]


static func glyph(id: String, edge: float = 24.0, tone: Variant = null) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = icon(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(edge, edge)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.modulate = pen() if tone == null else tone
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


# Buttons. kind is "paper", "main", "quiet", "tab" or "glass".

static func button(text: String, action: Callable, base: float = 16.0, kind: String = "paper", icon_id: String = "") -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(48, 48)
	b.add_theme_font_override("font", serif(700) if kind == "main" else font(true))
	b.add_theme_font_size_override("font_size", px(base + (2.0 if kind == "main" else 0.0)))
	if icon_id != "":
		b.icon = icon(icon_id)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_theme_constant_override("icon_max_width", 48 if text == "" and base < 0.0 else roundi(20.0 * minf(1.25, float(Settings.get_value("text_size")))))
		b.add_theme_constant_override("h_separation", 8)
		if text == "":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dress(b, kind)
	b.pressed.connect(func() -> void:
		Audio.play("ui_tap")
		action.call())
	Motion.press(b)
	return b


static func icon_button(icon_id: String, action: Callable, kind: String = "quiet") -> Button:
	var b: Button = button("", action, 16.0, kind, icon_id)
	b.add_theme_constant_override("icon_max_width", 24)
	return b


static func tab(text: String, icon_id: String, on: bool, action: Callable) -> Button:
	## One of a row of pages. The open one is underlined.
	var h: HBoxContainer = row(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if icon_id != "":
		h.add_child(glyph(icon_id, 22))
	var l: Label = label(text, 16, true, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	var b: CardButton = CardButton.make(h, action, 6, "tab")
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


static func dress(b: Button, kind: String) -> void:
	var tone: Color = ink() if kind in ["main", "glass"] else pen()
	for state: String in ["color", "hover_color", "focus_color", "hover_pressed_color", "pressed_color"]:
		b.add_theme_color_override("font_" + state, tone)
	for state: String in ["normal", "hover", "focus", "hover_pressed", "pressed"]:
		b.add_theme_color_override("icon_%s_color" % state, tone)
	b.add_theme_color_override("font_disabled_color", Color(tone, 0.55))
	b.add_theme_color_override("icon_disabled_color", Color(tone, 0.45))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, InkBox.button(kind, state))
	b.add_theme_stylebox_override("focus", InkBox.focus())


# Layout

static func column(gap: int = 8) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func row(gap: int = 8) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func grow(c: Control, share: float = 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = share
	return c


static func gap(height: float = 8.0) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func pad(child: Control, sides: float, ends: float = -1.0) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, int(sides))
	for side: String in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, int(sides if ends < 0.0 else ends))
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(child)
	return m


static func scroll(child: Control) -> ScrollContainer:
	## The fade at the edge tells the player there is more below.
	var s: ScrollContainer = ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.follow_focus = true
	s.scroll_hint_mode = ScrollContainer.SCROLL_HINT_MODE_ALL
	s.add_theme_color_override("scroll_hint_vertical_color", Color(0.05, 0.10, 0.12, 0.55))
	var bar: VScrollBar = s.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", box(Color(pen(), 0.12), 2, 2))
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, box(pen() if strong() else col("brass"), 2, 2))
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Room for focus rings on every side, and for the bar on the right.
	var m: MarginContainer = pad(child, 4, 4)
	m.add_theme_constant_override("margin_right", 10)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(m)
	return s


static func panel(child: Control, fill: Variant = null) -> PanelContainer:
	## A sheet of letter paper, or a flat box when a fill is given.
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", InkBox.sheet() if fill == null else box(fill, 8, 14))
	p.add_child(child)
	return p


static func card(child: Control, pad_by: float = 12.0) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", InkBox.card(pad_by))
	p.add_child(child)
	return p
