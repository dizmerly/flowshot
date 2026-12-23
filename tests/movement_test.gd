# TEST: MOVEMENT MATHS
# Checks the physics formulas on their own: air strafing gains speed, friction stops you, and 20,000 random collisions never
# push into a wall or create speed from nothing.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/movement_test.gd

extends TestBase


func run() -> void:
	var dt := 1.0 / 120.0

	# 3 s of ideal air strafing (wish direction kept perpendicular to velocity) must beat sprint speed.
	var vel := Vector3(0, 0, -8.0)
	for i in 360:
		vel = Player.accelerate(vel, vel.normalized().cross(Vector3.UP), 11.0, 12.0, dt, 1.0)
	print("air strafe speed after 3 s: %.1f m/s" % vel.length())
	ok = ok and vel.length() > 11.0

	# Holding straight forward in the air must not gain speed past the cap.
	var straight: Vector3 = Player.accelerate(Vector3(0, 0, -8.0), Vector3(0, 0, -1), 11.0, 12.0, dt, 1.0)
	ok = ok and is_equal_approx(straight.length(), 8.0)

	# Ground friction brings a running player to a stop within 1 s.
	var g := Vector3(8, 0, 0)
	for i in 120:
		g = Player.apply_friction(g, 6.0, 3.0, dt)
	ok = ok and g.length() < 0.01

	# Rope: closing speed is raised to the reel speed, sideways speed kept; closing faster than that is untouched.
	var reeled: Vector3 = Player.rope_reel(Vector3(5, -10, 0), Vector3.ZERO, Vector3(0, 10, 0), 6.0)
	ok = ok and reeled.is_equal_approx(Vector3(5, 6, 0))
	ok = ok and Player.rope_reel(Vector3(0, 9, 0), Vector3.ZERO, Vector3(0, 10, 0), 6.0) == Vector3(0, 9, 0)

	# Clipping: falling onto a 60 deg face turns into sliding down it, and motion along the face is untouched.
	var face := Vector3(sin(deg_to_rad(60.0)), cos(deg_to_rad(60.0)), 0)
	var one: Array[Vector3] = [face]
	var clipped: Vector3 = Player.clip_planes(Vector3(0, -10, -20), one)
	ok = ok and absf(clipped.dot(face)) < 0.001 and is_equal_approx(clipped.z, -20.0) and clipped.x > 0.0

	# Score: base value standing still, double at 10 m/s.
	ok = ok and Hud.value(100, 0.0, 1.0) == 100 and Hud.value(100, 10.0, 1.0) == 200

	# Fuzz the clipping: whatever planes are touched, the result never pushes into one and never gains speed.
	var into := 0
	var gained := 0
	var bad := 0
	seed(1)
	for i in 20000:
		var planes: Array[Vector3] = []
		for k in randi_range(1, 4):
			planes.append(_dir())
			if randf() < 0.1:
				planes.append(-planes[0])  # squeezed between two parallel walls
			if randf() < 0.1:
				planes.append((planes[0] + _dir() * 0.001).normalized())  # nearly the same plane twice
		var v := _dir() * randf_range(0.0, 200.0)
		var out := Player.clip_planes(v, planes)
		bad += int(not out.is_finite())
		gained += int(out.length() > v.length() + 0.01)
		into += int(planes.any(func(n: Vector3) -> bool: return out.dot(n) < -0.05))
	check("clip_planes never pushes into a plane (%d of 20000)" % into, into == 0)
	check("clip_planes never adds speed (%d)" % gained, gained == 0)
	check("clip_planes is always a number (%d)" % bad, bad == 0)

	# Degenerate input that would divide by zero.
	check("friction at a standstill", Player.apply_friction(Vector3.ZERO, 6.0, 3.0, dt) == Vector3.ZERO)
	check("friction over a huge step stops, never reverses", Player.apply_friction(Vector3(5, 0, 0), 15.0, 10.0, 1.0) == Vector3.ZERO)
	check("no input adds no speed", Player.accelerate(Vector3(3, 0, 0), Vector3.ZERO, 8.0, 12.0, dt, 1.0) == Vector3(3, 0, 0))
	check("rope with the player on the hook", Player.rope_reel(Vector3(1, 2, 3), Vector3.ZERO, Vector3.ZERO, 6.0).is_finite())
	check("air strafing at 200 m/s never slows down", Player.accelerate(Vector3(0, 0, -200), Vector3.RIGHT, 11.0, 12.0, dt, 1.0).length() >= 200.0)


static func _dir() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
