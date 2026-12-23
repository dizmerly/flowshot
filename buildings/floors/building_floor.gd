# BUILDING FLOOR
# One hollow storey of a city building: four walls and a floor slab. Attached to every scene in buildings/floors.
#
# Windows: drag a pane (buildings/parts/pane...) onto a floor, or slide the ones that are there. The front and back walls
# leave a hole wherever a pane stands. The glass looks recessed but is solid right at the wall's surface, so you never catch
# on a window frame while sliding along a building. Size, height and setback are in the Inspector.
# Floors stack by themselves inside a building. See city_building.gd.
#
# The front of the floor is at the node's origin and the building goes back along -Z.

@tool
class_name BuildingFloor
extends StaticBody3D

const Boxes := preload("res://art/low_poly/low_poly_boxes.gd")
const WALL := 0.3
const SLAB := 0.2

@export_range(4, 40, 0.5) var width := 10.0
@export_range(4, 40, 0.5) var depth := 14.0
@export_range(0.5, 10, 0.1) var height := 3.5
@export var slab := true  ## A floor to stand on. Off for ground floors, so you can run straight in.
@export_range(0, 10, 0.5) var setback := 0.0  ## Above 0, the next floor stands on this one's slab, this far back. Makes a terrace.
@export_range(0, 1, 0.05) var ledge := 0.1  ## How far the trim along the top sticks out. Looks only, it can't trip you.

# Floors with the same layout share one mesh and one set of shapes, so a whole city stays cheap to draw.
static var _layouts := {}
static var _shapes := {}

var _built := ""


func _ready() -> void:
	set_process(Engine.is_editor_hint())
	rebuild()


func _process(_delta: float) -> void:
	rebuild()


func rebuild() -> void:
	var front: Array[Rect2] = []
	var back: Array[Rect2] = []
	for child in get_children():
		if child.is_in_group("pane"):
			var size: Vector3 = child.get_node("Shape").shape.size
			var hole := Rect2(child.position.x - size.x / 2, child.position.y - size.y / 2, size.x, size.y)
			(front if child.position.z > -depth / 2 else back).append(hole)
	var layout := str([width, depth, height, slab, setback, ledge, front, back])
	if layout == _built:
		return
	_built = layout
	if not _layouts.has(layout):
		_layouts[layout] = _plan(front, back)
	var solid: Array[AABB] = _layouts[layout].solid
	$Shell.mesh = _layouts[layout].mesh
	$End.position = Vector3(0, SLAB, -setback) if setback > 0.0 else Vector3(0, height, 0)
	for id in get_shape_owners():
		remove_shape_owner(id)
	for box in solid:
		var id := create_shape_owner(self)
		shape_owner_set_transform(id, Transform3D(Basis(), box.get_center()))
		shape_owner_add_shape(id, _shape(box.size))


func _plan(front: Array[Rect2], back: Array[Rect2]) -> Dictionary:
	var solid: Array[AABB] = []
	_wall(solid, front, -WALL)
	_wall(solid, back, -depth)
	for x: float in [-width / 2, width / 2 - WALL]:
		solid.append(AABB(Vector3(x, 0, WALL - depth), Vector3(WALL, height, depth - WALL * 2)))
	if slab:
		solid.append(AABB(Vector3(WALL - width / 2, 0, WALL - depth), Vector3(width - WALL * 2, SLAB, depth - WALL * 2)))
	var mesh := Boxes.new()
	var drawn := solid.duplicate()
	if ledge > 0.0:
		drawn.append(AABB(Vector3(-width / 2, height - 0.3, 0), Vector3(width, 0.3, ledge)))
	mesh.boxes = drawn
	return {mesh = mesh, solid = solid}


## A wall made of the pieces left over around its holes.
func _wall(solid: Array[AABB], holes: Array[Rect2], z: float) -> void:
	holes.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var x := -width / 2
	for hole in holes:
		_block(solid, x, hole.position.x, 0, height, z)
		_block(solid, hole.position.x, hole.end.x, 0, hole.position.y, z)
		_block(solid, hole.position.x, hole.end.x, hole.end.y, height, z)
		x = hole.end.x
	_block(solid, x, width / 2, 0, height, z)


func _block(solid: Array[AABB], left: float, right: float, bottom: float, top: float, z: float) -> void:
	if right - left > 0.05 and top - bottom > 0.05:
		solid.append(AABB(Vector3(left, bottom, z), Vector3(right - left, top - bottom, WALL)))


static func _shape(size: Vector3) -> BoxShape3D:
	if not _shapes.has(size):
		var box := BoxShape3D.new()
		box.size = size
		_shapes[size] = box
	return _shapes[size]
