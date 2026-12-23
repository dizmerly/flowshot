# LOW POLY BOX
# A box whose top can be a different size, or slid forwards or back. Used for car bodies, the grip, the vents.
# Edit its numbers in the Inspector and the shape updates live.

@tool
class_name LowPolyBox
extends LowPolyMesh

@export var bottom := Vector2(1, 1):
	set(v):
		bottom = v
		request_update()
@export var top := Vector2(1, 1):
	set(v):
		top = v
		request_update()
@export var height := 1.0:
	set(v):
		height = v
		request_update()
@export var top_offset_z := 0.0:
	set(v):
		top_offset_z = v
		request_update()


func _build() -> void:
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		lo.append(Vector3(c.x * bottom.x / 2, -height / 2, c.y * bottom.y / 2))
		hi.append(Vector3(c.x * top.x / 2, height / 2, c.y * top.y / 2 + top_offset_z))
	_skin([lo, hi], true)
