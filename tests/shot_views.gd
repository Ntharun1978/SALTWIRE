extends Node3D
## Set-ups for tests/shots.gd.

func _ready() -> void:
	App.root_scene = self


func title() -> void:
	TestKit.fresh(get_tree(), "shots")
	App.push_screen("title")


func setup() -> void:
	App.push_screen("setup")


func settings() -> void:
	App.push_screen("settings")


func voyage() -> void:
	App.push_screen("voyage")
