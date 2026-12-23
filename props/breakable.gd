class_name Breakable
extends StaticBody3D
## A prop that shatters when a blast or direct hit reaches it. To make a new one, duplicate a prop scene, swap its
## meshes and collision shape, and set the points. Color it with art/materials/breakable.tres so players can read it.

signal broken(prop: Breakable)

const LAYER := 2  # own physics layer, so blast line-of-sight checks can look past other props

@export var points := 100

var intact := true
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
	debris.setup(global_transform, bounds, from)
	get_tree().root.add_child(debris)
	broken.emit(self)


func restore() -> void:
	_set_intact(true)


func _set_intact(on: bool) -> void:
	intact = on
	visible = on
	set_deferred("collision_layer", LAYER if on else 0)
