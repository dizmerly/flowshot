# TEST: TARGET LAP
# The demo's 20 targets: that nothing else is orange, that each one can be seen and hit from the road, and that laps count.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/target_test.gd

extends TestBase

const ORANGE := [preload("res://art/materials/breakable.tres"), preload("res://art/materials/target.tres")]

var run_node: TargetRun
var line: PackedVector3Array


func run() -> void:
	await load_map("demo.tscn")
	await ticks(30)
	run_node = game.targets
	line = center_line(world.get_node("Street"))
	setup_checks()
	await plain_checks()
	for ramp in world.find_children("*Ramp*", "Node3D"):
		if ramp is SurfRamp or ramp.name == "LaunchRamp":
			ramp.free()  # they stand on the center line, which the bot follows
	await lap(11.0, 20, true)
	await lap(22.0, 20, true)
	await lap(40.0, 0, false)
	await switched_off()


func setup_checks() -> void:
	var marks := get_nodes_in_group("target")
	var unique := {}
	for t in run_node.targets:
		unique[t] = true
	check("%d markers make %d different targets" % [marks.size(), unique.size()], marks.size() == 20 and unique.size() == 20)
	var far := 0
	for i in marks.size():
		far += int(run_node.targets[i].center().distance_to(marks[i].global_position) > 0.5)
	check("every marker picked the window it sits on", far == 0)
	check("every target is a window", run_node.targets.all(func(t: Breakable) -> bool: return t.is_in_group("pane") and t.smashable))
	var orange := 0
	for m: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.mesh.get_surface_count() > 0 and m.get_active_material(0) in ORANGE:
			orange += 1
	check("%d orange things in the whole map" % orange, orange == 20)
	check("no pink markers in the game", marks.all(func(m: Node) -> bool: return not m.get_node("Ball").visible))


func plain_checks() -> void:
	# A grey window: rockets leave it, running into it breaks it, neither pays.
	var pane: Breakable = world.get_node("Street/Straight03").find_children("*", "Breakable", true, false).filter(func(b: Breakable) -> bool: return b.plain and b.smashable and b.global_position.y < 2.0)[0]
	var out := pane.global_basis.z
	var before: int = game.hud.total
	place(pane.global_position * Vector3(1, 0, 1) + out * 5.0 + Vector3.UP * 0.02, pane.global_position)
	await ticks(3)
	p.launcher.fire()
	await ticks(60)
	check("a rocket doesn't break grey glass", pane.intact and game.hud.total == before)
	place(pane.global_position * Vector3(1, 0, 1) + out * 3.0 + Vector3.UP * 0.02, pane.global_position, -out * 11.0)
	Input.action_press("forward")
	await ticks(60)
	Input.action_release("forward")
	check("you can still run through it, for no points", not pane.intact and pane.to_local(p.global_position).z < -0.5 and game.hud.total == before)
	p.run_reset.emit()
	await ticks(2)
	check("R puts it back", pane.intact)
	tunnels.clear()


## Follows the road and shoots the next target as soon as it's in view, one rocket at a time.
func lap(speed: float, want: int, shoot: bool) -> void:
	var at := 10
	var best: float = game.best_lap
	game.last_lap = 0.0
	place(line[at] + Vector3.UP * 0.05)
	var time := 0
	var shots := 0
	var wait := 0
	while game.last_lap == 0.0 and time < 120 * 120:
		var to := (line[at % (line.size() - 1)] - p.global_position) * Vector3(1, 0, 1)
		if to.length() < speed / 60.0 + 0.5:
			at += 1
			continue
		wait -= 1
		if shoot and wait <= 0 and game.lap_start >= 0.0:
			for t in run_node.targets:
				if t.intact and in_view(t):
					var d := t.center() - p.camera.global_position
					p.rotation.y = atan2(-d.x, -d.z)
					p.camera.rotation = Vector3(atan2(d.y, Vector2(d.x, d.z).length()), 0, 0)
					p.launcher.fire()
					shots += 1
					wait = 120  # one a second, so a miss shows up as extra shots
					break
		p.velocity = to.normalized() * speed + Vector3.UP * minf(p.velocity.y, 0.0)
		await ticks(1)
		time += 1
	var hit := run_node.hit()
	check("lap at %.0f m/s: %d of 20 hit with %d rockets, %.1f s, score %d" % [speed, hit, shots, game.last_lap, game.hud.total], hit == want and game.last_lap > 0.0 and not tunnelled())
	if want == 20:
		check("  a full lap counts as best", game.best_lap <= game.last_lap and game.last_note == "")
	else:
		check("  a faster lap that misses targets doesn't", game.best_lap == best and game.last_lap < best and "missed 20" in game.last_note)
	await ticks(60)
	check("  crossing the start again brings the targets back", run_node.hit() == 0 or shoot)
	for i in 120:  # over the start line
		p.velocity = Vector3(0, 0, -11)
		await ticks(1)
	check("  next lap starts with all 20 up and the score at 0", run_node.hit() == 0 and game.hud.total == 0 and game.lap_start >= 0.0)
	p.run_reset.emit()


func in_view(t: Breakable) -> bool:
	var eye := p.camera.global_position
	if eye.distance_to(t.center()) > 40.0:
		return false
	var q := PhysicsRayQueryParameters3D.create(eye, t.center(), 3)
	q.exclude = [p.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_ray(q).get("collider") == t


func switched_off() -> void:
	var demo: Node = load("res://maps/demo.tscn").instantiate()
	demo.get_node("TargetRun").enabled = false
	await _enter(demo)
	check("Enabled off brings back all %d orange things" % get_nodes_in_group("breakable").size(), game.targets == null and get_nodes_in_group("breakable").size() > 4000)
