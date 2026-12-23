# TEST: STREETS
# Road pieces that snap together, curves of every shape, buildings that overlap, and both streets run at full speed.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/street_test.gd

extends TestBase


func run() -> void:
	await curves()
	await edits()
	for map: String in ["sample_street", "demo"]:
		await load_map(map + ".tscn")
		await ticks(30)
		var street: Chain = world.get_node("Street")
		var line := center_line(street)
		layout(map, street, line)
		if map == "demo":
			var first: Node3D = street.get_child(0)
			var end: Transform3D = street.get_child(-1).get_node("End").global_transform
			check("demo: the last piece meets the first, so the road is a closed loop", end.is_equal_approx(first.global_transform) or (end.origin.distance_to(first.global_position) < 0.01 and end.basis.z.distance_to(first.global_basis.z) < 0.001))
			await surf(street)
			for ramp in street.find_children("*Ramp*", "Node3D"):
				if ramp is SurfRamp or ramp.name == "LaunchRamp":
					ramp.free()  # they stand on the center line, which the laps below follow
		await lap(map, line, 11.0)
		await lap(map, line, 40.0)


## Every curve must leave the road square, end where along(1) says, and face up so it can be seen.
func curves() -> void:
	await load_empty()
	var bad: Array[String] = []
	for angle: float in [-180, -90, -45, -5, 5, 30, 45, 90, 180]:
		for radius: float in [20, 60, 200]:
			var c: RoadCurve = load("res://map_pieces/road_curve.tscn").instantiate()
			c.angle = angle
			c.radius = radius
			world.add_child(c)
			var edges := {}
			for strip: MeshInstance3D in c.find_children("*", "MeshInstance3D"):
				var normals: PackedVector3Array = strip.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
				var verts: PackedVector3Array = strip.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				if verts.is_empty() or Array(normals).any(func(n: Vector3) -> bool: return n.y < 0.99):
					bad.append("%s faces down at %d deg" % [strip.name, angle])
				for v in verts:
					edges[(strip.position + v).snappedf(0.01) * Vector3(1, 0, 1)] = true
			var end: Transform3D = c.get_node("End").transform
			for t: Transform3D in [Transform3D.IDENTITY, end]:
				for x: float in [-7, -5, 5, 7]:
					var corner := t * Vector3(x, 0, 0)
					if not edges.keys().any(func(e: Vector3) -> bool: return e.distance_to(corner) < 0.03):
						bad.append("no edge at %.0f, %d deg radius %d" % [x, angle, radius])
			if absf(angle_difference(end.basis.get_euler().y, deg_to_rad(-angle))) > 0.001:
				bad.append("wrong heading at %d deg" % angle)
			c.free()
	check("27 curves, 5 to 180 degrees both ways, line up with straight road at both ends", bad.is_empty())
	if bad:
		print("     ", bad.slice(0, 5))


## What you do in the editor: bend, insert, reorder and delete pieces. Everything after must follow, houses too.
func edits() -> void:
	await load_empty()
	var street := Chain.new()
	var parts: Array[Node3D] = []
	for s: String in ["road_segment", "road_curve", "road_segment", "road_segment"]:
		parts.append(load("res://map_pieces/%s.tscn" % s).instantiate())
		street.add_child(parts[-1])
	var house: Node3D = load("res://buildings/lots/lot_ranch.tscn").instantiate()
	house.position = Vector3(7, 0, -10)
	parts[3].add_child(house)
	parts[0].position = Vector3(5, 0, 9)
	parts[0].rotation.y = 0.7
	world.add_child(street)
	check("pieces join when the map loads, first one stays where it was put", joined(street) and parts[0].position == Vector3(5, 0, 9))
	var was := house.global_position
	(parts[1] as RoadCurve).angle = -120
	(parts[1] as RoadCurve).radius = 35
	street.join()
	check("bending a curve moves the road after it, with its house", joined(street) and house.global_position.distance_to(was) > 20.0 and house.position == Vector3(7, 0, -10))
	street.move_child(parts[1], 3)
	street.join()
	check("reordering pieces", joined(street))
	parts[2].free()
	street.add_child(Node3D.new())  # a plain node in the list must not break the chain
	street.join()
	check("deleting a piece, and a child that isn't road", joined(street))


func joined(street: Chain) -> bool:
	var pieces := street.get_children().filter(func(n: Node) -> bool: return n.has_node("End"))
	for i in range(1, pieces.size()):
		var end: Transform3D = pieces[i - 1].get_node("End").global_transform
		if end.origin.distance_to(pieces[i].global_position) > 0.01 or end.basis.z.distance_to(pieces[i].global_basis.z) > 0.001:
			return false
	return pieces.size() > 1


func center_line(street: Chain) -> PackedVector3Array:
	var line := PackedVector3Array()
	for piece: Node3D in street.get_children():
		for i in 20:
			var t := i / 20.0
			line.append(piece.global_transform * (piece.along(t).origin if piece is RoadCurve else Vector3(0, 0, -20 * t)))
	line.append(street.get_child(-1).get_node("End").global_position)
	return line


func layout(map: String, street: Chain, line: PackedVector3Array) -> void:
	check("%s: %d pieces joined up, %.0f m long" % [map, street.get_child_count(), distance(line, 0, line.size() - 1)], joined(street))

	var ground: CSGBox3D = world.get_node("Ground").get_child(0)
	var land := Rect2(ground.position.x - ground.size.x / 2, ground.position.z - ground.size.z / 2, ground.size.x, ground.size.z).grow(-40)
	check(map + ": ground reaches 40 m past the road everywhere", Array(line).all(func(v: Vector3) -> bool: return land.has_point(Vector2(v.x, v.z))))

	# Seen from above: no lot may sit on another lot or on any part of the road, including a bend further along.
	var road: Array[PackedVector2Array] = []
	for i in line.size() - 1:
		var side := (line[i + 1] - line[i]).normalized().cross(Vector3.UP) * 6.8
		road.append(flat([line[i] + side, line[i + 1] + side, line[i + 1] - side, line[i] - side]))
	var lots: Array[Node] = street.find_children("*", "Node3D").filter(func(n: Node) -> bool: return n.scene_file_path.begins_with("res://buildings/lots/") or n is CityBuilding)
	var areas: Array[PackedVector2Array] = []
	for lot: Node3D in lots:
		areas.append(area(lot, 0.2, -0.2))
	var clashes: Array[String] = []
	for i in lots.size():
		for j in i:
			if Geometry2D.intersect_polygons(areas[i], areas[j]):
				clashes.append("%s on %s" % [lots[i].get_path(), lots[j].get_path()])
		var used := area(lots[i], 1.0, -0.6)  # the empty front corners may touch the sidewalk on the inside of a bend
		for piece in road:
			if Geometry2D.intersect_polygons(used, piece):
				clashes.append("%s on the road" % lots[i].get_path())
				break
	check("%s: none of the %d lots and buildings overlap each other or the road" % [map, lots.size()], not lots.is_empty() and clashes.is_empty())
	if clashes:
		print("     ", clashes)


## A lot or building's footprint from above, made slightly smaller by `inset` at the sides.
func area(lot: Node3D, inset: float, front: float) -> PackedVector2Array:
	var size := Vector2(20, 18)
	if lot is CityBuilding:
		var floor_one: BuildingFloor = lot.get_child(0)
		size = Vector2(floor_one.width, floor_one.depth)
	var half := size.x / 2 - inset
	var back := 0.2 - size.y
	var corners := [Vector3(-half, 0, front), Vector3(half, 0, front), Vector3(half, 0, back), Vector3(-half, 0, back)]
	return flat(corners.map(func(v: Vector3) -> Vector3: return lot.global_transform * v))


func flat(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector3 in points:
		out.append(Vector2(v.x, v.z))
	return out


## Runs down the middle from start to finish. Any gap, bump or prop in the way shows up as lost time or a stop.
func lap(map: String, line: PackedVector3Array, speed: float) -> void:
	game.last_lap = 0.0
	var start := 0
	var finish := 0
	for gate: LapGate in get_nodes_in_group("lap_gate"):
		var spot := nearest(line, gate.global_position)
		if gate.is_finish:
			finish = spot
		else:
			start = spot
	var looped := line[0].distance_to(line[-1]) < 1.0
	var at := maxi(start - 10, 0)
	place(line[at] + Vector3.UP * 0.05)
	var time := 0
	while game.last_lap == 0.0 and at < line.size() + start and time < 120 * 120:
		var to := (line[at % (line.size() - 1) if looped else mini(at, line.size() - 1)] - p.global_position) * Vector3(1, 0, 1)
		if to.length() < speed / 60.0 + 0.5:
			at += 1
			continue
		p.velocity = to.normalized() * speed + Vector3.UP * minf(p.velocity.y, 0.0)
		await ticks(1)
		time += 1
	# Friction takes its share of the speed every tick, before the player moves.
	var length := distance(line, start, finish) if finish > start else distance(line, 0, line.size() - 1)
	var expected := length / (speed * (1.0 - p.ground_friction / 120.0))
	check("%s: full run at %.0f m/s: lap %.1f s, expected about %.1f" % [map, speed, game.last_lap, expected], absf(game.last_lap - expected) < expected * 0.01 and not tunnelled())


## The demo's surf line: up the launch ramp, off the end and down both surf ramps. Then the lane next to them on the ground.
func surf(street: Chain) -> void:
	var piece: Node3D = street.find_child("LaunchRamp").get_parent()
	var spot := func() -> Vector3: return piece.to_local(p.global_position)
	place(piece.to_global(Vector3(1.2, 0.05, -2)), piece.to_global(Vector3(1.2, 1.6, -40)))
	Input.action_press("forward")
	Input.action_press("sprint")
	var time := 0
	var surfed := 0
	var top := 0.0
	while spot.call().z > -120.0 and time < 120 * 20:
		await ticks(1)
		time += 1
		if spot.call().z < -40.0:
			Input.action_release("forward")
			for key: String in ["left", "right"]:
				if (spot.call().x > 0.5) == (key == "left") and absf(spot.call().x) > 0.5:
					Input.action_press(key)
				else:
					Input.action_release(key)
		surfed += int(p.surfing)
		top = maxf(top, p.velocity.length())
	for key: String in ["forward", "sprint", "left", "right"]:
		Input.action_release(key)
	check("demo: surf line takes %.1f s, %.1f s of it on the ramps, top speed %.0f m/s" % [time / 120.0, surfed / 120.0, top], spot.call().z <= -120.0 and surfed > 120 and top > 17.0 and not tunnelled())

	for x: float in [-5.6, 5.6]:
		place(piece.to_global(Vector3(x, 0.05, -20)))
		for i in 1200:
			if spot.call().z < -140.0:
				break
			p.velocity = piece.global_basis * Vector3((x - spot.call().x) * 5.0, 0, -20)
			await ticks(1)
		check("demo: you can run past the ramps on the %s" % ("left" if x < 0 else "right"), spot.call().z < -140.0 and not tunnelled())


func distance(line: PackedVector3Array, from: int, to: int) -> float:
	var total := 0.0
	for i in range(from, to):
		total += line[i].distance_to(line[i + 1])
	return total


func nearest(line: PackedVector3Array, to: Vector3) -> int:
	var best := 0
	for i in line.size():
		if line[i].distance_to(to) < line[best].distance_to(to):
			best = i
	return best
