# TEST BASE (shared by every test)
# Loads a map or an empty world, moves the player around, and watches every tick for the body passing through something solid.
# Tests always use the default tuning, so your saved F1 settings can't change the result.

@abstract
class_name TestBase
extends SceneTree

var ok := true
var world: Node
var p: Player
var game: Game
var tunnels: Array[String] = []  # places the player's body crossed a solid surface
var _last := Vector3.INF


func _init() -> void:
	_start.call_deferred()


func _start() -> void:
	root.size = Vector2i(1600, 900)  # headless starts tiny, which would skew anything placed on screen
	await run()
	var file: String = get_script().resource_path.get_file().get_basename()
	print("%s:%s" % [file, "PASS" if ok else "FAIL"])
	quit(0 if ok else 1)


@abstract func run() -> void


func check(what: String, passed: bool) -> void:
	print("%s %s" % ["ok  " if passed else "FAIL", what])
	ok = ok and passed


func load_map(file: String) -> void:
	await _enter(load("res://maps/" + file).instantiate())


## Bare floor with the player and game rules. Add pieces with put().
func load_empty() -> void:
	var w := Node3D.new()
	box(w, Vector3(0, -0.5, 0), Vector3(400, 1, 400))
	w.add_child(load("res://player/player.tscn").instantiate())
	w.add_child(load("res://game/game.tscn").instantiate())
	await _enter(w)


func _enter(w: Node) -> void:
	if world:
		world.free()
	world = w
	root.add_child(w)
	p = w.get_node("Player")
	game = w.get_node("Game")
	game.get_node("TuningPanel").reset()
	await ticks(3)


func put(scene: String, pos := Vector3.ZERO, turn := Vector3.ZERO) -> Node3D:
	var n: Node3D = load("res://" + scene).instantiate()
	n.position = pos
	n.rotation_degrees = turn
	world.add_child(n)
	for prop: Breakable in n.find_children("*", "Breakable", true, false) + ([n] if n is Breakable else []):
		prop.broken.connect(game._on_broken)
	await ticks(2)
	return n


func box(parent: Node, pos: Vector3, size: Vector3, turn := Vector3.ZERO) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.position = pos
	b.rotation_degrees = turn
	parent.add_child(b)
	return b


func place(pos: Vector3, look := Vector3.INF, vel := Vector3.ZERO) -> void:
	p.teleport(pos)
	p.velocity = vel
	if look != Vector3.INF:
		var d := look - (pos + Vector3.UP * 1.6)
		p.rotation.y = atan2(-d.x, -d.z)
		p.camera.rotation.x = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.55, 1.55)
	_last = Vector3.INF


## Steps physics and records every time the player's center passes through a surface.
func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		if not is_instance_valid(p):
			continue
		var at := p.global_position + Vector3.UP * 0.9
		if not at.is_finite() or not p.velocity.is_finite():
			tunnels.append("position or velocity is not a number")
			p.teleport(Vector3.UP)
			at = p.global_position
		elif _last != Vector3.INF and at.distance_to(_last) > 0.0001 and at.distance_to(_last) < 5.0:
			var q := PhysicsRayQueryParameters3D.create(_last, at, 3)
			q.exclude = [p.get_rid()]
			var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				tunnels.append("%s at %s" % [hit.collider.name, hit.position.snappedf(0.1)])
		_last = at


func tunnelled() -> bool:
	var any := not tunnels.is_empty()
	if any:
		print("     went through: ", tunnels.slice(0, 3))
	tunnels.clear()
	return any


func hold(action: String, n: int) -> void:
	Input.action_press(action)
	await ticks(n)
	Input.action_release(action)


func broken_near(at: Vector3, r: float) -> int:
	return get_nodes_in_group("breakable").filter(func(b: Breakable) -> bool:
		return not b.intact and b.center().distance_to(at) < r).size()


## Points down the middle of a street, 20 per piece.
func center_line(street: Chain) -> PackedVector3Array:
	var line := PackedVector3Array()
	for piece: Node3D in street.get_children():
		for i in 20:
			var t := i / 20.0
			line.append(piece.global_transform * (piece.along(t).origin if piece is RoadCurve else Vector3(0, 0, -20 * t)))
	line.append(street.get_child(-1).get_node("End").global_position)
	return line
