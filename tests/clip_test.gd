# TEST: CLIPPING
# Tries hard to get the player through or stuck in things, at up to 200 m/s: thin walls, corners, floors, ceilings, ramps,
# every house and staircase, the grapple, and rocket blasts.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/clip_test.gd

extends TestBase

const SPEEDS := [15.0, 40.0, 90.0, 200.0]


func run() -> void:
	await load_empty()
	await _thin_walls()
	await _corners()
	await _floors_and_ceilings()
	await _ramps()
	await _house()
	await _grapple()
	await _blasts()


func _thin_walls() -> void:
	await put("props/solid/fence.tscn", Vector3(0, 0, -10))
	await put("props/breakable/car.tscn", Vector3(20, 0, -10), Vector3(0, 90, 0))
	var wall := CSGBox3D.new()
	wall.use_collision = true
	wall.size = Vector3(12, 8, 0.1)
	wall.position = Vector3(40, 4, -10)
	world.add_child(wall)
	await ticks(3)
	for target in [["fence", 0.0, 0.1], ["car", 20.0, 0.4], ["10 cm wall", 40.0, 0.0], ["10 cm wall", 40.0, 5.0]]:
		for speed: float in SPEEDS:
			for angle: float in [0.0, 60.0]:
				var dir := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(angle))
				var from := Vector3(target[1], target[2], -10) - dir * 4.0
				place(from, Vector3.INF, dir * speed)
				await ticks(30)
				if tunnelled():
					check("%s at %.0f m/s, %.0f deg, height %.0f" % [target[0], speed, angle, target[2]], false)
	check("no thin wall lets the player through at up to 200 m/s", ok)


func _corners() -> void:
	box(world, Vector3(80, 5, -10), Vector3(10, 10, 0.3))
	box(world, Vector3(85, 5, -5), Vector3(0.3, 10, 10))
	box(world, Vector3(100, 5, -10), Vector3(10, 10, 0.3), Vector3(0, 20, 0))  # 40 degree wedge
	box(world, Vector3(100, 5, -10), Vector3(10, 10, 0.3), Vector3(0, -20, 0))
	await ticks(3)
	var through := 0
	for speed: float in SPEEDS:
		place(Vector3(82, 1, -7), Vector3.INF, Vector3(1, 0.1, -1).normalized() * speed)
		await ticks(40)
		through += int(tunnelled() or p.global_position.x > 85 or p.global_position.z < -10)
		place(Vector3(107, 1, -10), Vector3.INF, Vector3.LEFT * speed)
		await ticks(40)
		through += int(tunnelled())
	check("corners and wedges hold at every speed", through == 0)

	# Holding into a corner must not jitter, climb or trap you.
	place(Vector3(84, 0.02, -9), Vector3(90, 1.6, -15))
	Input.action_press("forward")
	await ticks(120)
	var rest := p.global_position
	await ticks(60)
	check("pushing into a corner stays still, moved %.3f m" % rest.distance_to(p.global_position), rest.distance_to(p.global_position) < 0.05)
	Input.action_release("forward")
	await hold("back", 60)
	check("can walk back out of a corner", rest.distance_to(p.global_position) > 2.0)


func _floors_and_ceilings() -> void:
	box(world, Vector3(-40, 6, 0), Vector3(10, 0.2, 10))
	await ticks(3)
	var bad := 0
	for speed: float in SPEEDS:
		place(Vector3(-40, 12, 0), Vector3.INF, Vector3.DOWN * speed)
		await ticks(60)
		bad += int(tunnelled() or absf(p.global_position.y - 6.1) > 0.05 or not p.grounded)
		place(Vector3(-40, 1, 0), Vector3.INF, Vector3.UP * speed)
		await ticks(20)
		bad += int(tunnelled() or p.global_position.y > 4.5)
	check("20 cm floor holds from above and below", bad == 0)
	place(Vector3(-40, 6.2, 0), Vector3.INF, Vector3(3, -5, 0))
	await ticks(60)
	place(Vector3(-40, 0.1, 0), Vector3.INF, Vector3(12, 40, 0))
	var stuck := 0
	for i in 60:
		await ticks(1)
		stuck += int(p.global_position.y > 3.9)
	check("hitting a ceiling drops you, not sticks (%d ticks up there)" % stuck, stuck < 20)


func _ramps() -> void:
	var ramp := await put("map_pieces/surf_ramp.tscn", Vector3(0, 20, 60))
	var bad := 0
	for speed: float in SPEEDS:
		place(Vector3(3, 18, 66), Vector3.INF, Vector3(0, 0, -speed))  # into the blunt front end
		await ticks(60)
		bad += int(tunnelled())
		place(Vector3(12, 10, 40), Vector3.INF, Vector3(-speed, 0, -5))  # straight at the face
		await ticks(60)
		bad += int(tunnelled())
		place(Vector3(0, 30, 40), Vector3.INF, Vector3(0, -speed, 0))  # onto the ridge
		await ticks(60)
		bad += int(tunnelled())
	check("surf ramp is solid from the end, the side and the ridge", bad == 0)
	# Where a ramp meets the ground at speed is a classic trap.
	ramp.position.y = 8.0
	await ticks(3)
	place(Vector3(4, 4, 50), Vector3.INF, Vector3(0, -20, -30))
	await hold("left", 60)
	var from := p.global_position
	await hold("right", 60)
	check("not trapped where a ramp meets the ground", not tunnelled() and p.global_position.distance_to(from) > 2.0)


func _house() -> void:
	for kind in ["cottage", "two_storey", "townhouse", "ranch"]:
		var at := Vector3(0, 0, -60)
		var house := await put("buildings/houses/house_%s.tscn" % kind, at)
		var door: Node3D = house.get_node("Shell/FrontDoor")
		var x := door.global_position.x
		place(Vector3(x, 0.02, -50), Vector3(x, 1.6, -60))
		await hold("forward", 120)
		check("%s: closed door blocks" % kind, not tunnelled() and p.global_position.z > door.global_position.z)
		for speed: float in SPEEDS:
			for off: float in [-3.0, 0.0, 2.0]:
				place(Vector3(x + off, 1.0, -50), Vector3.INF, Vector3(0, 0, -speed))
				await ticks(40)
				if tunnelled():
					check("%s: wall holds at %.0f m/s" % [kind, speed], false)
		(door.get_node("Pane") as Breakable).shatter(p.global_position)
		await ticks(2)
		place(Vector3(x, 0.02, -50), Vector3(x, 1.6, -60))
		await hold("forward", 160)
		check("%s: broken door lets you in" % kind, p.global_position.z < door.global_position.z - 0.5)
		for i in 8:  # bounce around the inside with everything turned up
			place(at + Vector3(0, 0.1, 1), Vector3.INF, Vector3(cos(i), 0.6, sin(i)).normalized() * 60.0)
			await ticks(60)
		check("%s: can't be thrown out through the walls or roof" % kind, not tunnelled())
		house.free()
		await ticks(2)

	# Every flight, up and back down, at both speeds.
	for home in [["two_storey", 1], ["townhouse", 2]]:
		var house := await put("buildings/houses/house_%s.tscn" % home[0], Vector3(0, 0, -60))
		for flight: int in home[1]:
			var foot: Vector3 = house.get_node("Shell/Stairs%d" % (flight + 2)).global_position + Vector3(-2.7, -2.8, 0)
			for sprint: bool in [false, true]:
				if sprint:
					Input.action_press("sprint")
				place(foot, foot + Vector3(10, 1.6, 0))
				await hold("forward", 150)
				var top := p.global_position.y - foot.y
				await hold("back", 150)
				Input.action_release("sprint")
				var down := p.global_position.y - foot.y
				check("%s flight %d%s: up %.1f m, back down to %.1f" % [home[0], flight + 1, " sprinting" if sprint else "", top, down], top > 2.7 and down < 0.3 and not tunnelled())
		house.free()
		await ticks(2)


func _grapple() -> void:
	# Hook the top of a wall, then let the rope drag you into it from both sides.
	var bad := 0
	box(world, Vector3(-80, 5, -10), Vector3(20, 10, 0.2))
	box(world, Vector3(-80, 12, -14), Vector3(20, 0.2, 20))
	await ticks(3)
	for tune in [[6.0, 25.0], [30.0, 150.0]]:
		p.grapple_reel = tune[0]
		p.grapple_pull = tune[1]
		for look: Vector3 in [Vector3(-80, 9.5, -10), Vector3(-80, 12, -8), Vector3(-75, 0.2, -10)]:
			place(Vector3(-82, 0.02, 2), look)
			await ticks(2)
			await hold("grapple", 240)
			bad += int(tunnelled())
	check("grapple never drags the player through a wall or ceiling", bad == 0)
	# Rope around a corner: hook, then the hook's own wall is in the way.
	place(Vector3(-82, 11, 2), Vector3(-80, 9.9, -10), Vector3(0, 10, 0))
	p.grapple_point = Vector3(-80, 2, -14)
	p.grapple_target = world
	Input.action_press("grapple")
	await ticks(240)
	Input.action_release("grapple")
	check("rope pulling through a wall is stopped by it", not tunnelled())
	game.get_node("TuningPanel").reset()
	# Hooked prop gets destroyed.
	var car := await put("props/breakable/car.tscn", Vector3(-120, 6, 0)) as Breakable
	place(Vector3(-120, 0.02, 10), car.center())
	await ticks(2)
	Input.action_press("grapple")
	await ticks(5)
	var hooked := p.grapple_point != null
	car.shatter(car.center())
	await ticks(3)
	Input.action_release("grapple")
	check("rope lets go when the prop it's on is destroyed", hooked and p.grapple_point == null)


func _blasts() -> void:
	box(world, Vector3(-150, 5, -10), Vector3(20, 10, 0.2))
	await ticks(3)
	var bad := 0
	for i in 12:
		place(Vector3(-150, 0.02, -9.45), Vector3(-150, [0.0, 1.6, 5.0][i % 3], -10 if i % 2 else -9.0))
		await ticks(1)
		p.blast(p.global_position + Vector3(0, 0.9, 0.5), 4.5, 40.0)  # shoved into the wall as hard as F1 allows
		p.launcher.fire()
		await ticks(60)
		bad += int(tunnelled())
	check("blasts can't push you through the wall at your back", bad == 0)
	place(Vector3(-150, 0.02, 20))
	await ticks(2)
	p.blast(p.global_position + Vector3.UP * 0.9, 4.5, 14.0)
	await ticks(5)
	check("blast exactly at the player's center stays sane", not tunnelled())
