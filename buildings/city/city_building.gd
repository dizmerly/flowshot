# CITY BUILDING
# A stack of floors. Attached to every scene in buildings/city.
#
# To make one taller: open it, click a floor in the Scene dock and duplicate it. The floors and roof above move up.
# To mix it up: drag any scene from buildings/floors in and move it up or down the list. The top one in the list is the
# ground floor. Wall sets the color of the whole building.
# To make a new building: duplicate the closest scene. Fronts face +Z, like houses.

@tool
class_name CityBuilding
extends "res://map_pieces/chain.gd"

@export var wall: Material


func join() -> void:
	super()
	for piece in get_children():
		var shell := piece.get_node_or_null("Shell") as MeshInstance3D
		if shell and shell.material_override != wall:
			shell.material_override = wall
