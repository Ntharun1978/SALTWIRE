extends GameScreen
## A question with one confirm button. Back cancels.

func _init() -> void:
	overlay = true


func build() -> void:
	dim = 0.6
	var v: VBoxContainer = Ui.column(12)
	v.add_child(Ui.centre(Ui.title(args["text"], 19)))
	v.add_child(ThreadRule.make())
	var h: BoxContainer = Ui.column(8) if narrow(330.0) else Ui.row(12)
	h.add_child(Ui.grow(Ui.button(Data.text("back"), on_back)))
	h.add_child(Ui.grow(Ui.button(args["yes"], _confirm, 16, "main")))
	v.add_child(h)
	centred(v, 440, 220)


func _confirm() -> void:
	var action: Callable = args["action"]
	if App.top_name() == "confirm":
		App.pop_screen()
	action.call()
