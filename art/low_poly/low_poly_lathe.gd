@tool
class_name LowPolyLathe
extends LowPolyMesh
## Outline spun around the Y axis: barrels, collars, nose cones. Each profile point is (radius, y). List them from the
## bottom up. A profile that turns back down inside makes a hollow bore.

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
