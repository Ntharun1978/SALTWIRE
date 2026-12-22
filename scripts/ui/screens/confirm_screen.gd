extends GameScreen
## A question with one confirm button. Back cancels.

func _init() -> void:
	overlay = true


func build() -> void:
	var v: VBoxContainer = Ui.column(14)
	v.add_child(Ui.label(args["text"], 17))
	var h: HBoxContainer = Ui.row(12)
	h.add_child(Ui.button(Data.text("back"), on_back))
	h.add_child(Ui.button(args["yes"], _confirm))
	v.add_child(h)
	centred(v, 420, 210)


func _confirm() -> void:
	var action: Callable = args["action"]
	if App.top_name() == "confirm":
		App.pop_screen()
	action.call()
