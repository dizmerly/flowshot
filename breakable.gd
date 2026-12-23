class_name Breakable
extends StaticBody3D
## A prop that shatters when a blast or direct hit reaches it. Orange means breakable.

signal broken(prop: Breakable)

const LAYER := 2  # own physics layer, so blast line-of-sight checks can look past other props
const ORANGE := Color(1.0, 0.45, 0.08)

var points := 100
var bounds := AABB()  # local box around all parts
var intact := true

static var _materials := {}


static func material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		_materials[color] = m
	return _materials[color]


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	add_to_group("breakable")


func add_part(mesh: Mesh, pos: Vector3, color := ORANGE, solid := true, rot := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.rotation = rot
	m.material_override = material(color)
	add_child(m)
	var box := m.transform * mesh.get_aabb()
	bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = mesh.get_aabb().size
		var c := CollisionShape3D.new()
		c.shape = shape
		c.position = pos
		add_child(c)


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
	get_parent().add_child(debris)
	broken.emit(self)


func restore() -> void:
	_set_intact(true)


func _set_intact(on: bool) -> void:
	intact = on
	visible = on
	set_deferred("collision_layer", LAYER if on else 0)


## Short-lived chunks. Visual only, so they never snag the player.
class Debris extends Node3D:
	const COUNT := 14
	const LIFE := 1.2

	var age := 0.0
	var vels: Array[Vector3] = []

	func setup(xform: Transform3D, box: AABB, from: Vector3) -> void:
		var chunk := clampf(box.size.length() * 0.08, 0.08, 0.35)
		var mesh := LowPoly.prism(chunk * 0.7, chunk * 0.3, chunk, 3)
		for i in COUNT:
			var m := MeshInstance3D.new()
			m.mesh = mesh
			m.material_override = Breakable.material(Breakable.ORANGE)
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
