extends SceneTree
## Surf self-check in the real level. Drops the player onto the first ramp and holds strafe into it. Run:
## godot --headless --path . --fixed-fps 120 -s res://tests/surf_test.gd

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://maps/movement_gym.tscn").instantiate()
	root.add_child(main)
	await physics_frame
	var p: CharacterBody3D = main.get_node("Player")
	var top_y: float = main.get_node("Game").surf_start.global_position.y - 0.1  # ridge height at the start of the first ramp
	var ok := true
	for side in [1.0, -1.0]:
		var key := "left" if side > 0.0 else "right"  # towards the ridge
		p.global_position = Vector3(60.0 + side * 3.0, top_y - 3.5, -24.0)
		p.velocity = Vector3(0, 0, -14.0)
		p.rotation = Vector3.ZERO
		Input.action_press(key)
		var touching := 0
		var ticks := 0
		var worst_drop := 0.0  # largest one-tick speed loss after settling on the face
		var prev := 0.0
		while p.global_position.z > -64.0 and ticks < 600:
			await physics_frame
			ticks += 1
			var on_face: bool = p.get_slide_collision_count() > 0 if not "surfing" in p else p.surfing
			touching += int(on_face)
			if ticks > 60:
				worst_drop = maxf(worst_drop, prev - p.velocity.length())
			prev = p.velocity.length()
			if ticks % 40 == 0:
				print("  t=%.2f pos=%s vel=%s speed=%.1f" % [ticks / 120.0, p.global_position.snappedf(0.1), p.velocity.snappedf(0.1), p.velocity.length()])
		Input.action_release(key)
		var ridge_y: float = top_y - (absf(p.global_position.z) - 20.0) * tan(deg_to_rad(7.0))
		var below: float = ridge_y - p.global_position.y
		print("side %+d: %.2f s, contact %d%%, exit speed %.1f, %.1f m below ridge, worst tick loss %.2f" % [side, ticks / 120.0, 100 * touching / ticks, p.velocity.length(), below, worst_drop])
		ok = ok and p.global_position.z <= -64.0 and below < 10.0 and p.velocity.length() > 15.0 and worst_drop < 0.5 and absf(p.velocity.y) < 12.0
	# Whole course from the platform: sprint off the front, then only hold strafe towards the ridge when on the outside of it.
	p.global_position = main.get_node("Game").surf_start.global_position
	p.velocity = Vector3.ZERO
	Input.action_press("forward")
	Input.action_press("sprint")
	var n := 0
	var top := 0.0
	while p.global_position.z > -260.0 and p.global_position.y > 0.5 and n < 2400:
		await physics_frame
		n += 1
		top = maxf(top, p.velocity.length())
		if p.global_position.z < -20.0:
			Input.action_release("forward")
			if p.global_position.x > 61.5:
				Input.action_press("left")
			else:
				Input.action_release("left")
		if n % 60 == 0:
			print("  t=%.1f pos=%s speed=%.1f surfing=%s" % [n / 120.0, p.global_position.snappedf(0.1), p.velocity.length(), p.surfing])
	Input.action_release("left")
	Input.action_release("sprint")
	print("full course: ended at z=%.0f after %.1f s, top speed %.1f m/s" % [p.global_position.z, n / 120.0, top])
	ok = ok and p.global_position.z < -230.0  # off the end of the last ramp

	print("surf_test:%s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
