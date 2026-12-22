class_name EncounterDirector
extends Node
var world: Node
func is_fighting() -> bool: return false
func is_hunted() -> bool: return false
func current_id() -> String: return ""
func retry() -> void: pass
func leave() -> void: pass
func on_player_down() -> void: pass
