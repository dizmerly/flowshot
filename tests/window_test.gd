# TEST: RUNNING THROUGH WINDOWS
# Runs, jumps, falls and flies into windows from awkward angles and heights. You should come out the other side at speed.
# Also checks what must NOT happen: doors, slow bumps, and squeezing through a window that is too small.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/window_test.gd

extends TestBase

const WINDOW := Vector3(0, 1.6, 0)


func run() -> void:
	await load_empty()
	var tries := [
		# what, feet position, velocity
		["running, centered", Vector3(0, 0.02, 4), Vector3(0, 0, -8)],
		["sprinting, off to one side", Vector3(0.6, 0.02, 4), Vector3(0, 0, -11)],
		["running at 45 degrees", Vector3(-4, 0.02, 4), Vector3(8, 0, -8)],
		["jumping in", Vector3(0, 0.02, 4), Vector3(0, 7, -9)],
		["falling past it", Vector3(0, 2.6, 2), Vector3(0, -8, -11)],
		["200 m/s", Vector3(0.2, 0.3, 6), Vector3(0, 0, -200)],
		["from inside out", Vector3(0, 0.02, -4), Vector3(0, 0, 9)],
	]
	for t in tries:
		var wall := await _wall("window")
		place(t[1], Vector3.INF, t[2])
		var side := signf(p.global_position.z)
		# Keep the run key held in the direction of travel, like a player would.
		p.rotation.y = atan2(-t[2].x, -t[2].z)
		Input.action_press("forward")
		Input.action_press("sprint")
		var after := 0.0
		var n := 0
		while n < 240 and after == 0.0:
			await ticks(1)
			n += 1
			if p.global_position.z * side < -0.8:
				after = Vector2(p.velocity.x, p.velocity.z).length()
		Input.action_release("forward")
		Input.action_release("sprint")
		var into := absf(t[2].z)
		check("%s: through at %.1f m/s, hit it at %.1f" % [t[0], after, into], after > into * 0.7 and not tunnelled())
		await _clear(wall)

	# Must not break or let you through.
	for t in [["door at a sprint", "door", 11.0, 0, false], ["slow bump", "window", 3.0, 0, false], ["small window", "window_small", 11.0, 1, false]]:
		var wall := await _wall(t[1])
		place(Vector3(0, 0.02, 2), Vector3.INF, Vector3(0, 0, -t[2]))
		if t[1] == "window_small":
			p.global_position.y = 0.7
		await ticks(60)
		check("%s: stays outside, broke %d" % [t[0], broken_near(WINDOW, 2.0)], p.global_position.z > 0.3 and broken_near(WINDOW, 2.0) == t[3] and not tunnelled())
		await _clear(wall)

	# In a real house: in the front, out the back, and it pays.
	await put("buildings/houses/house_two_storey.tscn", Vector3(0, 0, -20))
	game.hud.reset()
	place(Vector3(3.2, 0.02, -10), Vector3(3.2, 1.6, -30))
	await ticks(2)
	Input.action_press("sprint")
	await hold("forward", 240)
	Input.action_release("sprint")
	check("runs in the front window, score %d" % game.hud.total, p.global_position.z < -16.5 and game.hud.total >= 100 and not tunnelled())

	# Street lamp: the light breaks, the pole stays and can still be grappled.
	var lamp := await put("props/solid/street_lamp.tscn", Vector3(40, 0, 0))
	var light: Breakable = lamp.get_node("Light")
	place(Vector3(40, 0.02, 14), light.center())
	await ticks(2)
	p.launcher.fire()
	await ticks(60)
	check("rocket breaks a lamp's light and leaves the pole", not light.intact and lamp.get_node("Pole").use_collision)
	place(Vector3(40, 0.02, 14), Vector3(40, 8.8, 2.9))
	await ticks(2)
	Input.action_press("grapple")
	await ticks(3)
	check("lamp can still be grappled", p.grapple_point != null)
	Input.action_release("grapple")


## A solid wall with one opening in it, facing +Z.
func _wall(part: String) -> Node3D:
	var shell := CSGCombiner3D.new()
	shell.use_collision = true
	var slab := CSGBox3D.new()
	slab.size = Vector3(12, 6, 0.3)
	slab.position.y = 3
	shell.add_child(slab)
	var opening: Node3D = load("res://buildings/parts/%s.tscn" % part).instantiate()
	opening.position = WINDOW if part != "door" else Vector3(0, 1.15, 0)
	shell.add_child(opening)
	world.add_child(shell)
	await ticks(3)
	return shell


func _clear(wall: Node3D) -> void:
	wall.free()
	place(Vector3(0, 0.1, 30))
	await ticks(2)
