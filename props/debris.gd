class_name Debris
extends Node3D
## Short-lived chunks from a broken prop. Visual only, so they never snag the player.

const MATERIAL := preload("res://art/materials/breakable.tres")
const COUNT := 14
const LIFE := 1.2

var age := 0.0
var vels: Array[Vector3] = []


func setup(xform: Transform3D, box: AABB, from: Vector3) -> void:
	var size := clampf(box.size.length() * 0.08, 0.08, 0.35)
	var mesh := LowPolyPrism.new()
	mesh.bottom_radius = size * 0.7
	mesh.top_radius = size * 0.3
	mesh.height = size
	mesh.sides = 3
	for i in COUNT:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = MATERIAL
		m.position = xform * (box.position + box.size * Vector3(randf(), randf(), randf()))
		m.rotation = Vector3(randf(), randf(), randf()) * TAU
		add_child(m)
		vels.append((m.position - from).normalized() * randf_range(4.0, 11.0) + Vector3.UP * randf_range(1.0, 5.0))


func _process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		queue_free()
		return
	for i in vels.size():
		var m: MeshInstance3D = get_child(i)
		vels[i].y -= 20.0 * delta
		m.position += vels[i] * delta
		m.rotation += vels[i] * delta
		m.scale = Vector3.ONE * maxf(1.0 - age / LIFE, 0.01)
