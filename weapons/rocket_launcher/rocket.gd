# ROCKET
# One rocket in flight. Flies straight, explodes on the first thing it touches, breaks props in range and pushes the player.
# Attached to rocket.tscn. The launcher creates these and sets their speed and blast size.
#
# Each tick it checks the whole path it is about to cover, so even a very fast rocket can't skip through a thin wall.
# To change how it looks: edit the parts under Model in rocket.tscn.

class_name Rocket
extends Node3D

const LIFE := 5.0
const QUERY_PAD := 0.5  # a prop's meshes can stick out past its collision shape, so look a bit wider than the blast
const QUERY_MAX := 1024  # shapes, not props; the default of 32 would leave windows standing on a busy facade

@export var blast_scene: PackedScene

var player: CharacterBody3D
var velocity := Vector3.ZERO
var radius := 4.5
var knockback := 14.0
var age := 0.0

@onready var model: Node3D = $Model  # starts at the muzzle and eases onto the true path, eye through crosshair


func launch(from: Vector3, dir: Vector3, muzzle: Vector3, speed: float) -> void:
	add_to_group("rocket")  # so a run reset can clear rockets still in flight
	global_position = from
	velocity = dir * speed
	look_at(from + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	model.global_position = muzzle


func _physics_process(delta: float) -> void:
	age += delta
	if age > LIFE:
		queue_free()
		return
	model.position = model.position.lerp(Vector3.ZERO, 1.0 - exp(-12.0 * delta))
	var to := global_position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, to)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		global_position = to
		return
	explode(hit.position + hit.normal * 0.05, hit.normal, hit.collider as Breakable)


func explode(at: Vector3, normal: Vector3, direct: Breakable) -> void:
	var eye := at + normal * 0.5  # look from just off the surface, so panes recessed in the same wall are still in view
	if direct and not direct.plain:
		direct.shatter(at)
	# Ask physics for what's close: the demo map has thousands of props, too many to check one by one.
	var ball := SphereShape3D.new()
	ball.radius = radius + QUERY_PAD
	var near := PhysicsShapeQueryParameters3D.new()
	near.shape = ball
	near.transform.origin = at
	near.collision_mask = Breakable.LAYER
	for found: Dictionary in get_world_3d().direct_space_state.intersect_shape(near, QUERY_MAX):
		var prop := found.collider as Breakable
		# A prop with several shapes is listed more than once; intact stops it scoring twice.
		if prop and prop.intact and not prop.plain and prop.closest_point(at).distance_to(at) <= radius and _reaches(eye, prop):
			prop.shatter(at)
	player.blast(at, radius, knockback)
	var fx: Node3D = blast_scene.instantiate()
	fx.radius = radius
	fx.position = at
	get_parent().add_child(fx)
	queue_free()


func _reaches(at: Vector3, prop: Breakable) -> bool:
	# Walls stop the blast; other props don't.
	for target: Vector3 in [prop.closest_point(at), prop.center()]:
		var q := PhysicsRayQueryParameters3D.create(at, target, 1)
		q.exclude = [player.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return true
	return false
