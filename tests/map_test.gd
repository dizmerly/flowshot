extends SceneTree
## Loads every map in res://maps and checks it is playable: the player lands, props are breakable and score. Run:
## godot --headless --path . --fixed-fps 120 -s res://tests/map_test.gd

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var ok := true
	for file in ResourceLoader.list_directory("res://maps"):
		var map: Node = load("res://maps/" + file).instantiate()
		root.add_child(map)
		for i in 60:
			await physics_frame
		var player: Player = map.get_node("Player")
		var hud: Hud = map.get_node("Game").hud
		var props := get_nodes_in_group("breakable")
		var sized := props.all(func(b: Breakable) -> bool: return b.bounds.size.length() > 0.5)
		var last: Breakable = props[-1]
		last.shatter(last.center())
		var passed: bool = player.grounded and sized and hud.total == last.points \
				and map.get_node("Game/TuningPanel").controls.has("rocket_speed")
		print("%s %s: %d breakables" % ["ok  " if passed else "FAIL", file, props.size()])
		ok = ok and passed
		map.free()
		await physics_frame
	print("map_test:%s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
