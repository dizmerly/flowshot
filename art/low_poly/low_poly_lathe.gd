# LOW POLY LATHE
# An outline spun around an axis, like a pot on a wheel. Used for the launcher barrel, its collar, the rocket body
# and the street lamp's light.
# Each Profile point is (distance from the center, height), listed from the bottom up. Turning back down inside makes a
# hollow bore.

@tool
class_name LowPolyLathe
extends LowPolyMesh

@export var profile: PackedVector2Array:
	set(v):
		profile = v
		request_update()
@export_range(3, 24) var sides := 10:
	set(v):
		sides = v
		request_update()


func _build() -> void:
	var rings: Array[PackedVector3Array] = []
	for p in profile:
		rings.append(_ring(p.x, p.y, sides))
	_skin(rings, false)
