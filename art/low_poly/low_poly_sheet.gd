# LOW POLY SHEET
# A thin one-sided surface made from a grid of points. Used for the rocket's teeth.
# Points run left to right, top row first, and Columns says how many are in each row.

@tool
class_name LowPolySheet
extends LowPolyMesh

@export var points: PackedVector3Array:
	set(v):
		points = v
		request_update()
@export_range(2, 32) var columns := 2:
	set(v):
		columns = v
		request_update()


func _build() -> void:
	for r in points.size() / columns - 1:
		for i in columns - 1:
			var a := r * columns + i
			_tri(points[a], points[a + columns], points[a + columns + 1])
			_tri(points[a], points[a + columns + 1], points[a + 1])
