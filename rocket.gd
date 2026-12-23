class_name Rocket
extends Node3D
## Straight-flying projectile. Swept by raycast each tick, so it can't tunnel through thin walls at any speed.

const LIFE := 5.0
const BODY := 0.07  # body radius
const ROLL := -0.7  # tips the face up towards the shooter in flight

var player: CharacterBody3D
var velocity := Vector3.ZERO
var radius := 4.5
var knockback := 14.0
var age := 0.0
var model: Node3D  # starts at the muzzle and eases onto the true path, which runs from the eye through the crosshair


## Built from the director's sketch: cone nose with a black tip, a gap-toothed grin on its left side, four swept fins
## and a nozzle. Points along -Z.
static func build_model() -> Node3D:
	var root := Node3D.new()
	var light := Color(0.75, 0.75, 0.77)
	var mid := Color(0.42, 0.42, 0.44)
	var white := Color(0.97, 0.97, 0.95)
	var black := Color(0.04, 0.04, 0.04)
	var along := Vector3(-PI / 2, 0, 0)  # lathe y is forward

	LowPoly.part(root, LowPoly.lathe([Vector2(0, -0.145), Vector2(BODY, -0.145), Vector2(BODY, 0.1)], 8), Vector3.ZERO, light, along)
	LowPoly.part(root, LowPoly.lathe([Vector2(BODY, 0.1), Vector2(0.012, 0.215)], 8), Vector3.ZERO, mid, along)
	LowPoly.part(root, LowPoly.lathe([Vector2(0.015, 0.208), Vector2(0.01, 0.24), Vector2(0, 0.25)], 8), Vector3.ZERO, black, along)
	LowPoly.part(root, LowPoly.lathe([Vector2(0, -0.17), Vector2(0.036, -0.17), Vector2(0.042, -0.24), Vector2(0.05, -0.24),
			Vector2(0.04, -0.14)], 8), Vector3.ZERO, black, along)
	for i in 4:
		LowPoly.part(root, LowPoly.plate([Vector2(0.05, 0.08), Vector2(0.15, 0.2), Vector2(0.045, 0.21)], 0.012),
				Vector3.ZERO, mid, Vector3(0, 0, i * PI / 2))

	# Face, as (z, y) points traced from the side view: a brow, two slanted eyes and a crooked grin missing a tooth.
	for stroke in [
		[0.007, Vector2(-0.081, 0.051), Vector2(-0.066, 0.042), Vector2(-0.048, 0.04)],
		[0.008, Vector2(-0.06, 0.028), Vector2(-0.048, -0.004)],
		[0.0065, Vector2(-0.026, 0.035), Vector2(-0.013, 0.006)],
	]:
		var path := PackedVector3Array()
		for p: Vector2 in stroke.slice(1):
			path.append(_on_side(p, 0.0))
		LowPoly.part(root, LowPoly.pipe(path, stroke[0]), Vector3.ZERO, black)
	var top := [Vector2(-0.066, -0.03), Vector2(-0.041, -0.021), Vector2(-0.018, -0.011), Vector2(0.0, -0.004), Vector2(0.017, 0.006), Vector2(0.036, 0.018)]
	var low := [Vector2(-0.065, -0.032), Vector2(-0.05, -0.04), Vector2(-0.018, -0.035), Vector2(0.003, -0.03), Vector2(0.017, -0.026), Vector2(0.027, -0.023)]
	for i in top.size() - 1:
		var rows: Array[PackedVector3Array] = []
		for k in 4:
			rows.append(PackedVector3Array([_on_side(top[i].lerp(low[i], k / 3.0), 0.003), _on_side(top[i + 1].lerp(low[i + 1], k / 3.0), 0.003)]))
		LowPoly.part(root, LowPoly.sheet(rows), Vector3.ZERO, black if i == 2 else white)
	var lips := PackedVector3Array()
	low.reverse()
	for p: Vector2 in top + low:
		lips.append(_on_side(p, 0.003))
	LowPoly.part(root, LowPoly.pipe(lips, 0.0025, 4), Vector3.ZERO, black)
	return root


## A (z, y) point laid onto the left of the eight-sided body.
static func _on_side(p: Vector2, lift: float) -> Vector3:
	var flat := BODY * cos(PI / 8)  # distance to the middle of a facet
	return Vector3(-flat + maxf(absf(p.y) - BODY * sin(PI / 8), 0.0) - lift, p.y, p.x)


func launch(owner_player: CharacterBody3D, from: Vector3, dir: Vector3, muzzle: Vector3, speed: float) -> void:
	player = owner_player
	global_position = from
	velocity = dir * speed
	look_at(from + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	model = build_model()
	model.rotation.z = ROLL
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
