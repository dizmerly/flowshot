extends SceneTree
## Self-check for the movement math. Run:
## godot --headless --path . -s res://tests/movement_test.gd

func _init() -> void:
	var P = load("res://player/player.gd")
	var dt := 1.0 / 120.0
	var ok := true

	# 3 s of ideal air strafing (wish direction kept perpendicular to velocity) must beat sprint speed.
	var vel := Vector3(0, 0, -8.0)
	for i in 360:
		vel = P.accelerate(vel, vel.normalized().cross(Vector3.UP), 11.0, 12.0, dt, 1.0)
	print("air strafe speed after 3 s: %.1f m/s" % vel.length())
	ok = ok and vel.length() > 11.0

	# Holding straight forward in the air must not gain speed past the cap.
	var straight: Vector3 = P.accelerate(Vector3(0, 0, -8.0), Vector3(0, 0, -1), 11.0, 12.0, dt, 1.0)
	ok = ok and is_equal_approx(straight.length(), 8.0)

	# Ground friction brings a running player to a stop within 1 s.
	var g := Vector3(8, 0, 0)
	for i in 120:
		g = P.apply_friction(g, 6.0, 3.0, dt)
	ok = ok and g.length() < 0.01

	# Rope: closing speed is raised to the reel speed, sideways speed kept; closing faster than that is untouched.
	var reeled: Vector3 = P.rope_reel(Vector3(5, -10, 0), Vector3.ZERO, Vector3(0, 10, 0), 6.0)
	ok = ok and reeled.is_equal_approx(Vector3(5, 6, 0))
	ok = ok and P.rope_reel(Vector3(0, 9, 0), Vector3.ZERO, Vector3(0, 10, 0), 6.0) == Vector3(0, 9, 0)

	# Clipping: falling onto a 60 deg face turns into sliding down it, and motion along the face is untouched.
	var face := Vector3(sin(deg_to_rad(60.0)), cos(deg_to_rad(60.0)), 0)
	var one: Array[Vector3] = [face]
	var clipped: Vector3 = P.clip_planes(Vector3(0, -10, -20), one)
	ok = ok and absf(clipped.dot(face)) < 0.001 and is_equal_approx(clipped.z, -20.0) and clipped.x > 0.0

	# Score: base value standing still, double at 10 m/s.
	ok = ok and Hud.value(100, 0.0, 1.0) == 100 and Hud.value(100, 10.0, 1.0) == 200

	print("movement_test:%s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
