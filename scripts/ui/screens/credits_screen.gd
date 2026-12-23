extends GameScreen
## The credits drift past by themselves. A finger or a key takes over, and Back leaves at any moment.

const SPEED: float = 22.0

var _list: ScrollContainer
var _at: float = 0.0
var _wait: float = 1.6
var _tail: Control


func build() -> void:
	dim = 0.72
	var v: VBoxContainer = Ui.column(16)
	_tail = null
	v.add_child(Ui.gap(frame().size.y * 0.10))
	var mark: Logo = Logo.make(300, 58)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mark.custom_minimum_size.x = Ui.serif(800).get_string_size(Data.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x + 4
	v.add_child(mark)
	v.add_child(Ui.gap(8))
	var brass: Color = Color.WHITE if Ui.strong() else Ui.col("brass_light")
	var first: bool = true
	for line: String in Data.file("strings")["credits_lines"]:
		if not first:
			var r: ThreadRule = ThreadRule.make(0.5, Color(brass, 0.7))
			r.custom_minimum_size.x = 150
			r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(r)
		first = false
		v.add_child(Ui.centre(Ui.light(Ui._label(line, Ui.serif(500), 18, Ui.ink(), true))))
	_tail = Ui.gap(frame().size.y * 0.45)
	v.add_child(_tail)
	var f: Rect2 = frame(0)
	var w: float = minf(520.0 * lerpf(1.0, float(Settings.get_value("text_size")), 0.6), f.size.x - 120.0)
	_list = Ui.scroll(v)
	_list.get_v_scroll_bar().modulate.a = 0.0
	place(_list, Rect2(f.position.x + (f.size.x - w) / 2.0, 0, w, f.size.y))
	var b: Button = Ui.button(Data.text("back"), on_back, 15, "glass", "back")
	add_child(b)
	b.position = Vector2(f.position.x, 12)


func on_back() -> void:
	## After an ending the voyage goes on from here. args: done, optional.
	super()
	if args.has("done"):
		(args["done"] as Callable).call()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
		_wait = 3.0


func _process(delta: float) -> void:
	if _list == null or Ui.calm():
		return
	_wait -= delta
	if _wait > 0.0:
		_at = _list.scroll_vertical
		return
	_at = minf(_at + SPEED * delta, _list.get_v_scroll_bar().max_value)
	_list.scroll_vertical = int(_at)
