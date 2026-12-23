extends SceneTree
## Rockets, breakables, scoring and grapple in the real level. Run:
## godot --headless --path . --fixed-fps 120 -s res://tests/weapon_test.gd

var ok := true
var main: Node
var p: CharacterBody3D


func _init() -> void:
	_run.call_deferred()


func check(what: String, passed: bool) -> void:
	print("%s %s" % ["ok  " if passed else "FAIL", what])
	ok = ok and passed


func place(pos: Vector3, look: Vector3) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.grapple_point = null
	var d := look - (pos + Vector3.UP * 1.6)
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation.x = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.55, 1.55)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func broken_near(at: Vector3, r: float) -> int:
	var n := 0
	for b in get_nodes_in_group("breakable"):
		n += int(not b.intact and b.center().distance_to(at) < r)
	return n


func _run() -> void:
	main = load("res://maps/movement_gym.tscn").instantiate()
	root.add_child(main)
	await ticks(60)
	p = main.get_node("Player")
	check("player stands on the street", p.grounded and absf(p.global_position.y) < 0.05)

	# Front door, standing still: breaks, and pays base value per object broken.
	var door := Vector3(10.15, 1.35, -12)
	place(Vector3(3, 0.02, -12), door)
	await ticks(2)
	p.launcher.fire()
	await ticks(60)
	var n := broken_near(door, 6.0)
	check("rocket breaks the front door (%d objects), score %d" % [n, main.get_node("Game").hud.total], n >= 1 and main.get_node("Game").hud.total == n * 100)
	# Blast must not leak through the shell to the far wall.
	check("back windows survive", broken_near(Vector3(17.85, 1.6, -12), 3.5) == 0)

	# Walk through the broken door.
	Input.action_press("forward")
	await ticks(150)
	Input.action_release("forward")
	check("door leaves an opening you can walk through, x=%.1f" % p.global_position.x, p.global_position.x > 11.0)

	# Same shot at speed pays more.
	var before: int = main.get_node("Game").hud.total
	place(Vector3(0, 0.02, -8), Vector3(5.6, 0.5, -19.0))
	p.velocity = Vector3(0, 3, -20)
	await ticks(1)
	p.launcher.fire()
	await ticks(50)
	var gained: int = main.get_node("Game").hud.total - before
	check("moving shot pays more than base: +%d" % gained, gained > 200)

	# Rocket jump.
	for jump in [false, true]:
		place(Vector3(0, 0.02, 6), Vector3(0, -5, 6))
		p.rotation.y = 0.0
		await ticks(10)
		if jump:
			Input.action_press("jump")
			await ticks(2)
			Input.action_release("jump")
		p.launcher.fire()
		var top := 0.0
		for i in 240:
			await physics_frame
			top = maxf(top, p.global_position.y)
		check("rocket jump%s reaches %.1f m" % [" with Space" if jump else "", top], top > 3.0)

	# Grapple a light pole arm from the street: always climbs, even at a slow reel with no extra pull, then lets go.
	for tune in [[p.grapple_reel, p.grapple_pull], [2.0, 0.0]]:
		p.grapple_reel = tune[0]
		p.grapple_pull = tune[1]
		var hook := Vector3(4.5, 8.8, -36)
		place(Vector3(4.5, 0.02, -28), hook)
		await ticks(3)
		Input.action_press("grapple")
		await ticks(2)
		var hooked: bool = p.grapple_point != null
		var t := 0
		var worst := INF
		var last: float = INF
		while p.grapple_point != null and t < 1200:
			var d: float = p.camera.global_position.distance_to(p.grapple_point)
			if last < INF:
				worst = minf(worst, last - d)
			last = d
			await physics_frame
			t += 1
		Input.action_release("grapple")
		check("grapple reel %.0f pull %.0f: hooked %s, let go after %.1f s at %.1f m, height %.1f, slowest closing %.2f m/s" % [tune[0], tune[1], hooked, t / 120.0, last, p.global_position.y, worst * 120.0], hooked and t < 1200 and last < 3.6 and p.global_position.y > 3.0)

	# R resets props and score.
	p.run_reset.emit()
	await ticks(2)
	check("reset restores everything", broken_near(Vector3.ZERO, 1000.0) == 0 and main.get_node("Game").hud.total == 0)

	print("weapon_test:%s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
