extends Node3D
## The main scene. It only starts the app.


func _ready() -> void:
	App.boot(self)
