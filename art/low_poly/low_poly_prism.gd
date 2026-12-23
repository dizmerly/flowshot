# LOW POLY PRISM
# A cylinder with few sides. Different top and bottom radii taper it, and a top radius of 0 makes a cone.
# Used for trash cans, wheels, legs. Edit its numbers in the Inspector and the shape updates live.

@tool
class_name LowPolyPrism
extends LowPolyMesh

@export var bottom_radius := 0.5:
	set(v):
		bottom_radius = v
		request_update()
@export var top_radius := 0.5:
	set(v):
		top_radius = v
		request_update()
@export var height := 1.0:
	set(v):
		height = v
		request_update()
@export_range(3, 24) var sides := 6:
	set(v):
		sides = v
		request_update()


func _build() -> void:
	_skin([_ring(bottom_radius, -height / 2, sides), _ring(top_radius, height / 2, sides)], true)
