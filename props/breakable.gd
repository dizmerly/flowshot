# BREAKABLE PROP
# Makes any object destructible. Used by cars, trash cans, mailboxes, and every window and door.
#
# To make a new one: duplicate a scene in props/breakable, swap its meshes and collision shape, and set Points.
# Color it with art/materials/breakable.tres, because orange is how players know it breaks.
# It scores by itself: game.gd finds everything in the "breakable" group.

class_name Breakable
extends StaticBody3D

signal broken(prop: Breakable)

const ORANGE := preload("res://art/materials/breakable.tres")
const LAYER := 2  # own physics layer, so blast line-of-sight checks can look past other props

@export var points := 100
@export var smashable := false  ## The player can break it by running into it, and gets helped through the hole.

var intact := true
var plain := false  # set by a target run on everything that isn't a target
var _paint: Material = ORANGE
var bounds: AABB:  # local box around all meshes, measured on first use
	get:
		if bounds.size == Vector3.ZERO:
			for m: MeshInstance3D in find_children("*", "MeshInstance3D"):
				var box := m.transform * m.get_aabb()
				bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
		return bounds


func _init() -> void:
	add_to_group("breakable")


func center() -> Vector3:
	return global_transform * bounds.get_center()


func closest_point(to: Vector3) -> Vector3:
	return global_transform * (global_transform.affine_inverse() * to).clamp(bounds.position, bounds.end)


func shatter(from: Vector3) -> void:
	if not intact:
		return
	_set_intact(false)
	var debris := Debris.new()
	debris.setup(global_transform, bounds, from, _paint)
	get_tree().root.add_child(debris)
	broken.emit(self)


func restore() -> void:
	if not intact:
		_set_intact(true)


## Stops it being something to shoot: no longer orange, no points, and rockets don't break it. Windows can still be run through.
func make_plain(material: Material) -> void:
	plain = true
	remove_from_group("breakable")
	paint(material)


## Swaps the orange for another material, on the prop and on the chunks it breaks into.
func paint(material: Material) -> void:
	_paint = material
	for m: MeshInstance3D in find_children("*", "MeshInstance3D"):
		if m.get_active_material(0) == ORANGE:
			m.material_override = material


func _set_intact(on: bool) -> void:
	intact = on
	visible = on
	collision_layer = LAYER if on else 0
