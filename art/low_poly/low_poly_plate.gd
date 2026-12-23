# LOW POLY PLATE
# A flat shape with some thickness. Used for the rocket's fins.
# Outline is the shape seen from above, and has to be convex (no dents).

@tool
class_name LowPolyPlate
extends LowPolyMesh

@export var outline: PackedVector2Array:
	set(v):
		outline = v
		request_update()
@export var thickness := 0.01:
	set(v):
		thickness = v
		request_update()


func _build() -> void:
	if outline.size() < 3:
		return
	var points := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(points):
		points.reverse()
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for p in points:
		lo.append(Vector3(p.x, -thickness / 2, p.y))
		hi.append(Vector3(p.x, thickness / 2, p.y))
	_skin([lo, hi], true)
