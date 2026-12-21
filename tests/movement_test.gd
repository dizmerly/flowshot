extends SceneTree
## Self-check for the movement math. Run:
## godot --headless --path . -s res://tests/movement_test.gd

func _init() -> void:
	var P = load("res://player.gd")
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

	# Rope: outward velocity beyond the length is removed, tangential kept; inside the length nothing changes.
	var pulled: Vector3 = P.rope_constrain(Vector3(10, 5, 0), Vector3(5, 0, 0), Vector3.ZERO, 4.0)
	ok = ok and pulled.is_equal_approx(Vector3(0, 5, 0))
	ok = ok and P.rope_constrain(Vector3(10, 0, 0), Vector3(3, 0, 0), Vector3.ZERO, 4.0) == Vector3(10, 0, 0)

	print("movement_test:%s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
