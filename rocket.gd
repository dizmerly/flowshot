class_name Rocket
extends Node3D
## Straight-flying projectile. Swept by raycast each tick, so it can't tunnel through thin walls at any speed.

const LIFE := 5.0

var player: CharacterBody3D
var velocity := Vector3.ZERO
var radius := 4.5
var knockback := 14.0
var age := 0.0
var model: Node3D  # starts at the muzzle and eases onto the true path, which runs from the eye through the crosshair


## Swap the placeholder mesh here once the director's rocket model arrives. It should point along -Z.
static func build_model() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = LowPoly.prism(0.07, 0.02, 0.45)
	body.material_override = Breakable.material(Color(0.75, 0.75, 0.75))
	body.rotation.x = -PI / 2
	root.add_child(body)
	return root


func launch(owner_player: CharacterBody3D, from: Vector3, dir: Vector3, muzzle: Vector3, speed: float) -> void:
	player = owner_player
	global_position = from
	velocity = dir * speed
	look_at(from + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	model = build_model()
	add_child(model)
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
	if direct:
		direct.shatter(at)
	for prop: Breakable in get_tree().get_nodes_in_group("breakable"):
		if prop.intact and prop.closest_point(at).distance_to(at) <= radius and _reaches(eye, prop):
			prop.shatter(at)
	player.blast(at, radius, knockback)
	var fx := Blast.new()
	fx.radius = radius
	get_parent().add_child(fx)
	fx.global_position = at
	queue_free()


func _reaches(at: Vector3, prop: Breakable) -> bool:
	# Walls stop the blast; other props don't.
	for target: Vector3 in [prop.closest_point(at), prop.center()]:
		var q := PhysicsRayQueryParameters3D.create(at, target, 1)
		q.exclude = [player.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return true
	return false


class Blast extends MeshInstance3D:
	const LIFE := 0.25

	var radius := 1.0
	var age := 0.0
	var mat := StandardMaterial3D.new()

	func _ready() -> void:
		var ball := SphereMesh.new()
		ball.radial_segments = 8
		ball.rings = 3
		mesh = ball
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material_override = mat
		_process(0.0)

	func _process(delta: float) -> void:
		age += delta
		var t := age / LIFE
		if t >= 1.0:
			queue_free()
			return
		scale = Vector3.ONE * radius * 2.0 * (0.25 + 0.75 * sqrt(t))  # SphereMesh is 1 m across
		mat.albedo_color = Color(1, 1, 1, 0.55 * (1.0 - t))
