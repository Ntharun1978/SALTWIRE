extends GameScreen
## The wheel at the Quay remembers the last fight. Practice gives nothing and changes nothing.
## args: go, called when the player wants to fight.

func _init() -> void:
	overlay = true


func build() -> void:
	var v: VBoxContainer = Ui.column(12)
	v.add_child(Ui.label(Data.text("practice_title"), 20, true))
	v.add_child(Ui.label(Data.text("practice_note"), 15))
	var h: HBoxContainer = Ui.row(12)
	h.add_child(Ui.button(Data.text("back"), on_back))
	var b: Button = Ui.button(Data.text("practice_go"), _go)
	b.name = "Go"
	h.add_child(b)
	v.add_child(h)
	centred(v, 440, 240)


func _go() -> void:
	App.pop_screen()
	(args["go"] as Callable).call()
