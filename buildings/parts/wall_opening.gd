@tool
class_name WallOpening
extends CSGBox3D
## A hole in a wall with a breakable pane in it. Put one under a house's Shell node and it cuts through the wall by
## itself. window.tscn, door.tscn and the others are this same scene with a different size.

@export var opening := Vector2(1.4, 2.0):
	set(v):
		opening = v
		_resize()


func _ready() -> void:
	_resize()


func _resize() -> void:
	if not is_node_ready():
		return
	size = Vector3(opening.x, opening.y, 0.6)
	var pane := BoxMesh.new()
	pane.size = Vector3(opening.x, opening.y, 0.1)
	$Pane/Mesh.mesh = pane
	var shape := BoxShape3D.new()
	shape.size = pane.size
	$Pane/Shape.shape = shape
