# TEST: RANDOM INPUT BOT
# Mashes every button on three maps for nine minutes of game time and fails if the player ever goes through something, falls out
# of the world or gets stuck. The random seeds are fixed, so a failure happens the same way every time.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/fuzz_test.gd

extends TestBase

const ACTIONS := ["forward", "forward", "back", "left", "right", "jump", "sprint", "slide", "grapple"]
const SECONDS := 60


func run() -> void:
	for file: String in ["demo.tscn", "sample_street.tscn", "movement_gym.tscn"]:
		for run_seed in [1, 2, 3]:
			seed(run_seed)
			await load_map(file)
			var top := 0.0
			var fell := 0
			var stuck := 0
			var anchor := p.global_position
			for step in SECONDS * 4:
				for a: String in ACTIONS:
					Input.action_release(a)
				for a: String in ACTIONS:
					if randf() < 0.45:
						Input.action_press(a)
				p.rotation.y += randf_range(-1.2, 1.2)
				p.camera.rotation.x = randf_range(-1.5, 1.0)
				if randf() < 0.3:
					p.launcher.fire()
				await ticks(30)
				top = maxf(top, p.velocity.length())
				if p.global_position.y < -1.0 and under_floor():
					fell += 1
					place(p.spawn)
				if step % 20 == 19:
					stuck += int(anchor.distance_to(p.global_position) < 0.05)
					anchor = p.global_position
			for a: String in ACTIONS:
				Input.action_release(a)
			check("%s seed %d: %d s of mashing, top speed %.0f m/s, fell through %d, stuck %d" % [file, run_seed, SECONDS, top, fell, stuck], not tunnelled() and fell == 0 and stuck == 0)


## Below the map with something solid overhead. Dropping off the edge of the map is fine, falling through it is not.
func under_floor() -> bool:
	var q := PhysicsRayQueryParameters3D.create(p.global_position, p.global_position + Vector3.UP * 40.0, 1)
	q.exclude = [p.get_rid()]
	return not p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
