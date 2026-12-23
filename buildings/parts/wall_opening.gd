# WALL OPENING (windows and doors)
# Cuts a hole in a wall and fills it with a breakable pane. window, window_small, door and garage_door are all this one
# scene with a different size.
#
# To add one to a house: drag it onto the house's Shell node and slide it into a wall.
# To change its size: set Opening in the Inspector. Tick Smashable to let the player break it by running into it.

@tool
class_name WallOpening
extends CSGBox3D

@export var opening := Vector2(1.4, 2.0):
	set(v):
		opening = v
		_resize()
@export var smashable := false  ## Can be broken by running into it. On for windows, off for doors.


func _ready() -> void:
	_resize()
	$Pane.smashable = smashable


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
