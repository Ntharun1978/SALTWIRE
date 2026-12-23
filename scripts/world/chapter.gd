class_name Chapter
extends Node
## Base for one region's story script. Props and people belong under the region, so they rest with it.

var world: Node


func goal(_id: String) -> Variant:
	## Where the marker for this quest stands, or null.
	return null


func goal_line(_id: String) -> String:
	## The next step in words, or "" to use the one from quests.json.
	return ""
