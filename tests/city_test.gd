# TEST: CITY BUILDINGS
# Stackable floors: editing them, running and flying through them, hitting walls at silly speeds, roofs, bridges and fire escapes.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/city_test.gd

extends TestBase

const FLOORS := "res://buildings/floors/"


func run() -> void:
	await edits()
	await holes()
	await through()
	await walls()
	await climbing()
	await blast_cost()


func edits() -> void:
	await load_empty()
	var shop: CityBuilding = await put("buildings/city/shop.tscn")
	var roof: Node3D = shop.get_node("Roof")
	var extra: Node3D = load(FLOORS + "floor_apartment.tscn").instantiate()
	shop.add_child(extra)
	shop.move_child(extra, 1)
	shop.join()
	check("adding a floor lifts the roof one storey", is_equal_approx(roof.position.y, 14.0))
	check("a new floor gets the building's wall color", extra.get_node("Shell").material_override == shop.wall)

	var level: BuildingFloor = extra
	var pane: Node3D = level.get_node("Front2")
	pane.position.x = 1.0  # overlaps its neighbour's old gap, so the wall between them must shrink
	level.rebuild()
	level.get_node("Front1").free()
	level.rebuild()
	await ticks(2)
	check("moving a window moves its hole", open_at(level, 1.0, true) and not open_at(level, -0.3, true))
	check("deleting a window closes its hole", not open_at(level, -3.0, true))
	var twin: BuildingFloor = load(FLOORS + "floor_apartment.tscn").instantiate()
	world.add_child(twin)
	check("editing one floor leaves other copies alone", twin.get_node("Shell").mesh != level.get_node("Shell").mesh)


## Is the wall open at this spot along the front, ignoring panes?
func open_at(level: BuildingFloor, x: float, front: bool) -> bool:
	var z := 0.5 if front else -level.depth - 0.5
	var into := -1.0 if front else 1.0
	var q := PhysicsRayQueryParameters3D.create(level.to_global(Vector3(x, 1.75, z)), level.to_global(Vector3(x, 1.75, z + into)), 1)
	return p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Every pane in every building must have a hole behind it, big enough for its size and no bigger.
func holes() -> void:
	await load_empty()
	var bad: Array[String] = []
	var count := 0
	for file in ResourceLoader.list_directory("res://buildings/city"):
		if not file.ends_with(".tscn"):
			continue
		var b := await put("buildings/city/" + file)
		var space := p.get_world_3d().direct_space_state
		for pane: Breakable in b.find_children("*", "Breakable", true, false).filter(func(n: Node) -> bool: return n.is_in_group("pane")):
			count += 1
			var half := pane.bounds.size / 2
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				for grow: float in [-0.04, 0.06]:
					var at := Vector3(corner.x * (half.x + grow), corner.y * (half.y + grow), 0)
					if grow > 0 and pane.global_position.y - half.y < 0.1 and corner.y < 0:
						continue  # shop windows reach the ground
					var q := PhysicsRayQueryParameters3D.create(pane.to_global(at + Vector3(0, 0, 0.5)), pane.to_global(at - Vector3(0, 0, 0.5)), 1)
					if space.intersect_ray(q).is_empty() != (grow < 0):
						bad.append("%s %s" % [file, b.get_path_to(pane)])
		var floors := b.get_children()
		for i in range(1, floors.size()):
			if floors[i].position.y <= floors[i - 1].position.y:
				bad.append("%s floor %d isn't above the one below" % [file, i])
		b.free()
	check("all %d windows fit their holes" % count, count > 200 and bad.is_empty())
	if bad:
		print("     ", bad.slice(0, 4))


func through() -> void:
	await load_empty()
	await put("buildings/city/shop.tscn", Vector3(0, 0, 0))
	var office := await put("buildings/city/office.tscn", Vector3(40, 0, 0))
	place(Vector3(0.5, 0.02, 8), Vector3(0.5, 1.6, -30))
	Input.action_press("forward")
	Input.action_press("sprint")
	var slowest := INF
	for i in 330:
		await ticks(1)
		if i > 60:
			slowest = minf(slowest, Vector2(p.velocity.x, p.velocity.z).length())
	Input.action_release("forward")
	Input.action_release("sprint")
	check("sprint in the front of a shop and out the back, never under %.1f m/s" % slowest, p.global_position.z < -16.0 and slowest > 8.0 and not tunnelled())

	for speed: float in [12.0, 30.0, 120.0]:
		game._on_run_reset()
		place(Vector3(40 - 2.4, 11.4, 1.5), Vector3(40 - 2.4, 13, -30), Vector3(0, 0, -speed))
		Input.action_press("forward")
		Input.action_press("sprint")
		for i in 300:
			await ticks(1)
			if p.global_position.z < -17.0:
				break
		Input.action_release("forward")
		Input.action_release("sprint")
		check("fly through an office floor at %.0f m/s: in the front window, out the back" % speed, broken_near(office.to_global(Vector3(-2.4, 12.25, 0)), 1.0) == 1 and p.global_position.z < -17.0 and p.global_position.y > 9.0 and not tunnelled())

	await put("buildings/city/brownstone.tscn", Vector3(-40, 0, 0))
	place(Vector3(-43, 0.02, 5), Vector3(-43, 1.6, -30), Vector3(0, 0, -15))
	await hold("forward", 60)
	check("front doors still stop you", p.global_position.z > 0.0 and not tunnelled())


func walls() -> void:
	await load_empty()
	await put("buildings/city/loft.tscn", Vector3(-5, 0, 0))
	await put("buildings/city/walkup.tscn", Vector3(5, 0, 0))
	await put("buildings/city/office.tscn", Vector3(20, 0, 0))
	tunnels.clear()  # the player starts where the buildings just appeared
	var inside := 0
	seed(5)
	for i in 150:
		# Straight at solid wall between windows, at joints between floors and between buildings.
		var x: float = [-9.7, -6.5, 0.0, 10.0, 29.7][i % 5] + randf_range(-0.1, 0.1)
		var y: float = [0.02, 3.4, 6.9, 10.4, 20.9][randi_range(1 if i % 5 == 1 else 0, 4)]  # the shop window is at -6.5 on the ground
		var speed: float = [15.0, 60.0, 200.0][i % 3]
		place(Vector3(x, y, 4), Vector3.INF, Vector3(randf_range(-0.1, 0.1), 0, -1) * speed)
		await ticks(12)
		inside += int(p.global_position.z < -0.3 and p.global_position.x > -10.0 and p.global_position.x < 30.0)  # around the end is fine
	check("150 hits on walls and joints at up to 200 m/s, none get inside", inside == 0 and not tunnelled())

	place(Vector3(-9, 0.05, 0.42), Vector3(40, 1.6, -4), Vector3(12, 0, 0))
	var slowest := INF
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 240:
		await ticks(1)
		if i > 20 and p.global_position.x < 28:
			slowest = minf(slowest, p.velocity.x)
	Input.action_release("forward")
	Input.action_release("sprint")
	check("sliding along three buildings never catches on a joint (slowest %.1f m/s)" % slowest, slowest > 7.0 and not tunnelled())


func climbing() -> void:
	await load_empty()
	var x := 0.0
	var landed := 0
	var files := Array(ResourceLoader.list_directory("res://buildings/city")).filter(func(f: String) -> bool: return f.ends_with(".tscn"))
	for file: String in files:
		var b: CityBuilding = await put("buildings/city/" + file, Vector3(x, 0, 0))
		var roof: BuildingFloor = b.get_child(-1)
		var spot := roof.to_global(Vector3(-roof.width / 2 + 1.2, 0.2, -1.6))
		place(spot + Vector3.UP * 25.0)
		await ticks(300)
		landed += int(p.grounded and absf(p.global_position.y - spot.y) < 0.1)
		x += 40.0
	check("every roof holds you after a 25 m drop (%d of %d)" % [landed, files.size()], landed == files.size() and not tunnelled())

	# Grapple from the street, the way you'd climb in the demo.
	await load_empty()
	await put("buildings/city/walkup.tscn")
	await put("map_pieces/skybridge.tscn", Vector3(0, 10.5, 30))
	tunnels.clear()
	place(Vector3(0, 0.02, 7), Vector3(0, 7.2, 1.2))
	var top := await climb()
	check("grapple from the street to a fire escape (up to %.1f m)" % top, top > 3.0 and not tunnelled())
	place(Vector3(0, 0.02, 20), Vector3(0, 10.7, 28.1))
	top = await climb()
	check("grapple a skybridge (up to %.1f m)" % top, top > 5.0 and not tunnelled())


## Holds the grapple for two seconds and returns the highest point reached.
func climb() -> float:
	await ticks(3)
	Input.action_press("grapple")
	var top := 0.0
	for i in 240:
		await ticks(1)
		top = maxf(top, p.global_position.y)
	Input.action_release("grapple")
	return top


## A rocket in the middle of the demo, where there are thousands of windows, mustn't cause a hitch.
func blast_cost() -> void:
	var demo: Node = load("res://maps/demo.tscn").instantiate()
	demo.get_node("TargetRun").enabled = false  # so all the windows count
	await _enter(demo)
	await ticks(10)
	var ms := INF
	for i in 5:  # the best of five, so other programs running at the same time don't fail the test
		var rocket: Rocket = load("res://weapons/rocket_launcher/rocket.tscn").instantiate()
		rocket.player = p
		world.add_child(rocket)
		var start := Time.get_ticks_usec()
		rocket.explode(Vector3(6.9, 5, -50 - i * 12), Vector3.LEFT, null)
		ms = minf(ms, (Time.get_ticks_usec() - start) / 1000.0)
	check("one explosion among %d breakables takes %.1f ms" % [get_nodes_in_group("breakable").size(), ms], ms < 6.0 and game.hud.total > 0)
