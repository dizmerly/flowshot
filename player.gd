extends CharacterBody3D
## Quake-style first-person movement. Every tuning value is a plain var so the F1 panel can edit it live.

const CS_YAW := 0.022  # degrees per mouse count at sens 1, same as CS m_yaw

var sensitivity := 1.0
var fov := 100.0  # horizontal
var fov_stretch := 15.0  # extra FOV at high speed
var run_speed := 8.0
var sprint_speed := 11.0
var ground_accel := 10.0
var ground_friction := 6.0
var stop_speed := 3.0
var air_accel := 12.0
var air_cap := 1.0
var jump_height := 1.3
var double_jump_height := 1.0
var gravity := 20.0
var slide_boost := 3.0
var slide_friction := 1.0
var wall_jump_push := 6.0
var mantle_max_height := 1.5
var grapple_range := 30.0
var grapple_pull := 60.0
var bob_amount := 0.05
var bob_freq := 1.6  # stride cycles per second at 10 m/s
var land_shake := 1.0
var auto_hop := true

var spawn := Vector3.ZERO
var camera: Camera3D
var air_jumps := 1
var sliding := false
var wall_normal := Vector3.ZERO
var wall_timer := 0.0
var grapple_point = null  # Vector3 while hooked
var rope_mesh := ImmediateMesh.new()
var rope_len := 0.0
var cam_height := 1.6
var bob_phase := 0.0
var bob_w := 0.0  # 0..1, how much ground-running bob is active
var trauma := 0.0
var was_floor := false
var legs: Array[Node3D] = []


static func accelerate(vel: Vector3, wishdir: Vector3, wishspeed: float, accel: float, delta: float, cap := INF) -> Vector3:
	# Quake PM_Accelerate: the cap limits only the added speed, so strafing at an angle keeps gaining.
	var add := minf(wishspeed, cap) - vel.dot(wishdir)
	if add <= 0.0:
		return vel
	return vel + wishdir * minf(accel * wishspeed * delta, add)


static func apply_friction(vel: Vector3, friction: float, stop: float, delta: float) -> Vector3:
	var speed := vel.length()
	if speed < 0.01:
		return Vector3.ZERO
	var drop := maxf(speed, stop) * friction * delta
	return vel * (maxf(speed - drop, 0.0) / speed)


static func rope_constrain(vel: Vector3, pos: Vector3, anchor: Vector3, length: float) -> Vector3:
	# Beyond the rope length, drop the outward radial velocity so the player swings instead of stretching it.
	var d := pos - anchor
	if d.length() <= length:
		return vel
	var n := d.normalized()
	return vel - n * maxf(vel.dot(n), 0.0)


func jump_velocity(height: float) -> float:
	return sqrt(2.0 * gravity * height)


func _ready() -> void:
	_bind_inputs()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	camera = Camera3D.new()
	camera.position.y = 1.6
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = fov
	camera.near = 0.05
	add_child(camera)

	var leg_mat := StandardMaterial3D.new()
	leg_mat.albedo_color = Color(0.5, 0.5, 0.5)
	for side in [-1, 1]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.15, 0.9, -0.12)
		var leg := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.09
		cap.height = 0.8
		leg.mesh = cap
		leg.material_override = leg_mat
		leg.position.y = -0.4
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		hip.add_child(leg)
		add_child(hip)
		legs.append(hip)

	var rope := MeshInstance3D.new()
	rope.mesh = rope_mesh
	rope.top_level = true
	var rope_mat := StandardMaterial3D.new()
	rope_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rope_mat.albedo_color = Color(1, 0.3, 0.6)
	rope.material_override = rope_mat
	add_child(rope)

	floor_snap_length = 0.3
	spawn = global_position
	Input.use_accumulated_input = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _bind_inputs() -> void:
	var keys := {
		"forward": [KEY_W], "back": [KEY_S], "left": [KEY_A], "right": [KEY_D],
		"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "slide": [KEY_CTRL, KEY_C],
		"grapple": [KEY_E], "respawn": [KEY_R],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var rmb := InputEventMouseButton.new()
	rmb.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("grapple", rmb)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(deg_to_rad(-event.relative.x * CS_YAW * sensitivity))
		camera.rotation.x = clampf(camera.rotation.x - deg_to_rad(event.relative.y * CS_YAW * sensitivity), -1.55, 1.55)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("respawn") or global_position.y < -30.0:
		global_position = spawn
		velocity = Vector3.ZERO
		grapple_point = null

	var input := Input.get_vector("left", "right", "forward", "back")
	var wishdir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var wishspeed := sprint_speed if Input.is_action_pressed("sprint") else run_speed
	var hvel := Vector3(velocity.x, 0, velocity.z)
	var on_floor := is_on_floor()
	var jump_pressed := Input.is_action_just_pressed("jump")
	var wants_jump := jump_pressed or (auto_hop and Input.is_action_pressed("jump"))

	if on_floor:
		air_jumps = 1
	if is_on_wall_only() and get_wall_normal().y <= 0.2:  # steep slopes are surf ramps, not wall-jump walls
		wall_normal = get_wall_normal()
		wall_timer = 0.2  # short grace window so wall jumps don't need frame-perfect timing
	wall_timer -= delta

	# Slide: boost on entry, low friction after. Boost is capped so spamming it can't stack speed.
	var slide_held := Input.is_action_pressed("slide")
	if on_floor and slide_held and not sliding and hvel.length() > run_speed * 0.5:
		sliding = true
		var s := hvel.length()
		hvel = hvel.normalized() * maxf(s, minf(s + slide_boost, sprint_speed + slide_boost))
	if sliding and (not slide_held or hvel.length() < run_speed * 0.5):
		sliding = false
	floor_stop_on_slope = not sliding

	if on_floor and wants_jump:
		velocity.y = jump_velocity(jump_height)
		sliding = false
		on_floor = false  # skip friction on the jump tick, which is what keeps bunny-hop speed
	elif not on_floor and jump_pressed:
		if wall_timer > 0.0:
			hvel += wall_normal * wall_jump_push
			velocity.y = jump_velocity(jump_height)
			air_jumps = 1
			wall_timer = 0.0
		elif air_jumps > 0:
			velocity.y = jump_velocity(double_jump_height)
			air_jumps -= 1

	if on_floor:
		hvel = apply_friction(hvel, slide_friction if sliding else ground_friction, stop_speed, delta)
		if not sliding:
			hvel = accelerate(hvel, wishdir, wishspeed, ground_accel, delta)
	else:
		hvel = accelerate(hvel, wishdir, wishspeed, air_accel, delta, air_cap)
	velocity = Vector3(hvel.x, velocity.y - gravity * delta, hvel.z)

	if wishdir != Vector3.ZERO and is_on_wall() and get_wall_normal().y <= 0.2:
		_try_mantle(wishdir)
	_update_grapple(delta, jump_pressed)

	var pre_vy := velocity.y
	move_and_slide()
	var fall := -pre_vy - 6.0  # hops under 6 m/s (incl. bhop landings, ~7) give next to nothing
	if is_on_floor() and not was_floor and fall > 0.0:
		trauma = minf(trauma + clampf(fall / 15.0, 0.0, 1.0) * land_shake, 1.0)
	was_floor = is_on_floor()
	_update_camera(delta)


func _try_mantle(wishdir: Vector3) -> void:
	# Auto-vault: if a ledge sits within reach in front, pop up just enough to land on it, keeping forward speed.
	var into := -get_wall_normal()
	into.y = 0
	if into.length() < 0.5 or wishdir.dot(into.normalized()) < 0.5:
		return
	var from := global_position + Vector3.UP * (mantle_max_height + 0.1) + into.normalized() * 0.6
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * mantle_max_height)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.7:
		return
	var h: float = hit.position.y - global_position.y
	if h > 0.3:
		velocity.y = maxf(velocity.y, jump_velocity(h + 0.2))


func _update_grapple(delta: float, jump_pressed: bool) -> void:
	if Input.is_action_just_pressed("grapple"):
		var from := camera.global_position
		var q := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * grapple_range)
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			grapple_point = hit.position
			rope_len = from.distance_to(grapple_point)
			air_jumps = 1
	if Input.is_action_just_released("grapple") or jump_pressed:
		grapple_point = null

	rope_mesh.clear_surfaces()
	if grapple_point == null:
		return
	var cam_pos := camera.global_position
	velocity += (grapple_point - cam_pos).normalized() * grapple_pull * delta
	rope_len = maxf(minf(rope_len, cam_pos.distance_to(grapple_point)) - grapple_pull * 0.15 * delta, 2.0)  # reel in
	velocity = rope_constrain(velocity, cam_pos, grapple_point, rope_len)
	rope_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	rope_mesh.surface_add_vertex(camera.global_position + Vector3.DOWN * 0.3)
	rope_mesh.surface_add_vertex(grapple_point)
	rope_mesh.surface_end()


func _update_camera(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var target_fov := fov + clampf((hspeed - sprint_speed) / 15.0, 0.0, 1.0) * fov_stretch
	camera.fov = lerpf(camera.fov, target_fov, 8.0 * delta)
	cam_height = lerpf(cam_height, 1.0 if sliding else 1.6, 12.0 * delta)

	bob_phase += TAU * bob_freq * hspeed / 10.0 * delta
	var running := is_on_floor() and not sliding and hspeed > 1.0
	bob_w = lerpf(bob_w, 1.0 if running else 0.0, 8.0 * delta)
	var bob := bob_amount * bob_w
	camera.position = Vector3(cos(bob_phase) * 0.5 * bob, cam_height + sin(bob_phase * 2.0) * bob, 0)

	trauma = maxf(trauma - delta / 0.25, 0.0)
	var s := trauma * trauma
	camera.h_offset = randf_range(-1, 1) * s * 0.15
	camera.v_offset = randf_range(-1, 1) * s * 0.15
	camera.rotation.z = randf_range(-1, 1) * s * 0.06

	for i in legs.size():
		var side := 1.0 if i == 0 else -1.0
		var target := sin(bob_phase + (PI if i == 0 else 0.0)) * 0.7 * bob_w
		if sliding:
			target = 1.35
		elif not is_on_floor():
			target = 0.35 + 0.15 * side
		legs[i].rotation.x = lerpf(legs[i].rotation.x, target, 15.0 * delta)
