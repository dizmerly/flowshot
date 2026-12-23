# LOW POLY BOXES
# Several plain boxes in one mesh, which draws much faster than separate ones. Used for building floors, bridges and
# fire escapes. Each box in the list is a corner position and a size.

@tool
class_name LowPolyBoxes
extends LowPolyMesh

@export var boxes: Array[AABB]:
	set(v):
		boxes = v
		request_update()


func _build() -> void:
	for b in boxes:
		var lo := PackedVector3Array()
		for c: Vector2 in [Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)]:
			lo.append(b.position + Vector3(c.x * b.size.x, 0, c.y * b.size.z))
		var hi := PackedVector3Array()
		for v in lo:
			hi.append(v + Vector3.UP * b.size.y)
		_skin([lo, hi], true)
