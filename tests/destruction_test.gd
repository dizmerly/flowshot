# TEST: DESTRUCTION AND SCORING
# Rockets, splash damage, popups, resets, laps and saved F1 settings, each pushed to its limits.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/destruction_test.gd

extends TestBase


func run() -> void:
	await load_empty()
	await _rockets()
	await _splash()
	await _reset()
	await _laps()
	_score()
	_tuning()


func rockets() -> int:
	return world.get_children().filter(func(n: Node) -> bool: return n is Rocket).size()


func _rockets() -> void:
	var fence := await put("props/solid/fence.tscn", Vector3(0, 0, -10))
	var can := await put("props/breakable/trash_can.tscn", Vector3(0, 0, -16)) as Breakable
	p.launcher.rocket_speed = 150.0
	p.launcher.blast_radius = 1.0
	place(Vector3(0, 0.02, 0), Vector3(0, 0.6, -10))
	await ticks(2)
	p.launcher.fire()
	await ticks(40)
	check("fastest rocket can't skip through a fence", can.intact and rockets() == 0)
	fence.free()
	await ticks(2)
	place(Vector3(0, 0.02, 0), Vector3(0, 0.6, -16))
	await ticks(2)
	p.launcher.fire()
	await ticks(40)
	check("fastest rocket hits the trash can behind it", not can.intact)

	# Nose against a wall: the rocket has to blow up on this side.
	box(world, Vector3(20, 5, -10), Vector3(10, 10, 0.2))
	var behind := await put("props/breakable/trash_can.tscn", Vector3(20, 0, -10.7)) as Breakable
	game.get_node("TuningPanel").reset()
	place(Vector3(20, 0.02, -9.49), Vector3(20, 1.0, -10))
	await ticks(2)
	p.launcher.fire()
	await ticks(20)
	check("point-blank rocket doesn't reach through the wall", behind.intact and rockets() == 0)

	# Shooting straight up and down must not break the aiming maths.
	for pitch: float in [1.55, -1.55]:
		place(Vector3(0, 0.02, 30))
		p.camera.rotation.x = pitch
		p.launcher.fire()
		await ticks(3)
	check("shooting straight up and down", not tunnelled())
	await ticks(5 * 120 + 10)
	check("a rocket that hits nothing cleans itself up", rockets() == 0)

	# Two rockets into one prop on the same tick pay once.
	var car := await put("props/breakable/car.tscn", Vector3(0, 0, -30)) as Breakable
	game.hud.reset()
	place(Vector3(0, 0.02, -10), car.center())
	await ticks(2)
	p.launcher.fire()
	p.launcher.fire()
	await ticks(90)
	check("one car hit by two rockets pays once, score %d" % game.hud.total, not car.intact and game.hud.total == car.points)


func _splash() -> void:
	game.hud.reset()
	var group: Array[Breakable] = []
	for i in 30:
		group.append(await put("props/breakable/trash_can.tscn", Vector3(60 + i % 6, 0, -30 - i / 6)))
	place(Vector3(62.5, 0.02, -15), Vector3(62.5, 0.5, -30))
	await ticks(2)
	p.launcher.blast_radius = 12.0
	p.launcher.fire()
	await ticks(60)
	check("30 props in one blast all break and pay, score %d" % game.hud.total, group.all(func(b: Breakable) -> bool: return not b.intact) and game.hud.total == 3000)
	var screen := game.hud.get_viewport().get_visible_rect()
	var off := game.hud.rows.filter(func(l: Label) -> bool: return is_instance_valid(l) and not screen.has_point(l.position)).size()
	check("popups stay on screen when many props break at once (%d off screen)" % off, off == 0)
	await ticks(200)
	check("popups clean up", game.hud.get_children().filter(func(n: Node) -> bool: return n is Label).size() == 2)
	game.get_node("TuningPanel").reset()


func _reset() -> void:
	# Reset with the player standing where a broken prop used to be, and with a rocket still in the air.
	var car := await put("props/breakable/car.tscn", p.spawn + Vector3(0, -p.spawn.y, 0)) as Breakable
	car.shatter(car.center())
	await ticks(2)
	place(p.spawn, p.spawn + Vector3(0, 1.6, -300))
	p.launcher.fire()
	await ticks(2)
	Input.action_press("respawn")
	await ticks(2)
	Input.action_release("respawn")
	await ticks(60)
	var from := p.global_position
	await hold("forward", 60)
	check("reset on top of a restored prop doesn't trap the player, moved %.1f m" % from.distance_to(p.global_position), from.distance_to(p.global_position) > 1.5)
	check("reset clears the score", game.hud.total == 0)
	check("reset removes rockets in flight", rockets() == 0)
	car.free()
	place(Vector3(0, -50, 0))
	await ticks(3)
	check("falling out of the world respawns", p.global_position.distance_to(p.spawn) < 1.0)


func _laps() -> void:
	var start := await put("map_pieces/lap_gate.tscn", Vector3(-60, 0, 0)) as LapGate
	var finish := await put("map_pieces/lap_gate.tscn", Vector3(-60, 0, -40)) as LapGate
	finish.is_finish = true
	start.body_entered.connect(game._on_gate.bind(false))
	finish.body_entered.connect(game._on_gate.bind(true))
	place(Vector3(-60, 1, -20), Vector3.INF, Vector3(0, 0, -30))
	await ticks(60)
	check("finish without a start doesn't record a lap", game.last_lap == 0.0)
	place(Vector3(-60, 3, 4), Vector3.INF, Vector3(0, 5, -200))  # over 1.6 m a tick through a 1 m gate
	await ticks(40)
	check("gates catch a player at 200 m/s, and 40 m takes 0.2 s of game time (%.3f)" % game.last_lap, absf(game.last_lap - 0.2) < 0.03 and game.lap_start < 0.0)


func _score() -> void:
	check("score at 0, 10 and 30 m/s", [Hud.value(100, 0, 1), Hud.value(100, 10, 1), Hud.value(100, 30, 1)] == [100, 200, 400])
	check("speed bonus off", Hud.value(100, 200, 0) == 100)
	check("score never drops with speed", range(300).all(func(v: int) -> bool: return Hud.value(100, v + 1, 1) >= Hud.value(100, v, 1)))


func _tuning() -> void:
	var panel := game.get_node("TuningPanel")
	panel.path = "user://tuning_test.cfg"  # never touch the player's own preset
	panel.controls["run_speed"].value = 15.0
	panel.controls["auto_hop"].button_pressed = false
	panel.save_preset()
	panel.reset()
	check("defaults button restores", is_equal_approx(p.run_speed, 8.0) and p.auto_hop)
	panel.load_preset()
	check("saved tuning loads back", is_equal_approx(p.run_speed, 15.0) and not p.auto_hop)
	var cfg := ConfigFile.new()
	cfg.set_value("tuning", "a_value_we_deleted", 3.0)
	cfg.set_value("tuning", "gravity", 9999.0)
	cfg.save(panel.path)
	panel.load_preset()
	check("old or out-of-range presets are survivable, gravity %.0f" % p.gravity, p.gravity <= 50.0)
	panel.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(panel.path))
