class_name Launcher
extends Node3D
## Rocket launcher held in view. Hold left mouse to keep firing. Tuning values live on the player for the F1 panel.

const REST := Vector3(0.28, -0.24, -0.45)
const MUZZLE := Vector3(0, 0, -0.5)

var player: CharacterBody3D
var cooldown := 0.0
var kick := 0.0


func _ready() -> void:
	position = REST
	add_child(build_model())


## Built from the director's sketch: wide muzzle collar, three capped vents on top, ribbed rail underneath, raised rear
## housing, and wires and a tube on the left side only, which is the side the player sees. Barrel points along -Z.
static func build_model() -> Node3D:
	var root := Node3D.new()
	var light := Color(0.62, 0.62, 0.64)
	var mid := Color(0.42, 0.42, 0.44)
	var dark := Color(0.2, 0.2, 0.22)
	var black := Color(0.05, 0.05, 0.05)
	var along := Vector3(-PI / 2, 0, 0)  # stands a Y-up shape on its side, top facing forward

	# Barrel, rear housing and rounded back end. Lathe y is forward.
	_part(root, LowPoly.lathe([Vector2(0, -0.35), Vector2(0.05, -0.35), Vector2(0.082, -0.3), Vector2(0.088, -0.24),
			Vector2(0.088, 0.11), Vector2(0.075, 0.17), Vector2(0.075, 0.43)]), Vector3.ZERO, light, along)
	# Muzzle collar with an open bore.
	_part(root, LowPoly.lathe([Vector2(0.075, 0.41), Vector2(0.108, 0.41), Vector2(0.112, 0.425), Vector2(0.112, 0.485),
			Vector2(0.105, 0.5), Vector2(0.08, 0.5)]), Vector3.ZERO, mid, along)
	_part(root, LowPoly.lathe([Vector2(0.08, 0.5), Vector2(0.068, 0.45), Vector2(0.068, 0.36), Vector2(0, 0.36)]), Vector3.ZERO, black, along)

	# Vents: wide stacks with overhanging caps, the front ones leaning forward.
	for v in [[-0.325, 0.38], [-0.262, 0.2], [-0.195, 0.0]]:
		var stack := Node3D.new()
		stack.position = Vector3(0, 0.06, v[0])
		stack.rotation.x = -v[1]
		root.add_child(stack)
		_part(stack, LowPoly.taper(Vector2(0.1, 0.044), Vector2(0.075, 0.04), 0.085), Vector3(0, 0.048, 0), mid)
		_part(stack, LowPoly.taper(Vector2(0.092, 0.056), Vector2(0.07, 0.034), 0.018), Vector3(0, 0.099, 0), dark)

	# Ribbed rail under the barrel.
	_part(root, LowPoly.taper(Vector2(0.03, 0.225), Vector2(0.036, 0.235), 0.03), Vector3(0, -0.085, -0.208), dark)
	for i in 7:
		_part(root, LowPoly.taper(Vector2(0.044, 0.014), Vector2(0.044, 0.014), 0.034), Vector3(0, -0.088, -0.3 + i * 0.03), black)

	# Trigger guard, trigger and raked grip.
	_part(root, LowPoly.pipe([Vector3(0, -0.08, 0.04), Vector3(0, -0.13, 0.043), Vector3(0, -0.145, 0.06),
			Vector3(0, -0.145, 0.11), Vector3(0, -0.13, 0.17)], 0.007, 4), Vector3.ZERO, dark)
	_part(root, LowPoly.pipe([Vector3(0, -0.08, 0.095), Vector3(0, -0.108, 0.1), Vector3(0, -0.125, 0.088)], 0.006, 4), Vector3.ZERO, black)
	_part(root, LowPoly.taper(Vector2(0.044, 0.075), Vector2(0.05, 0.085), 0.15, -0.045), Vector3(0, -0.145, 0.215), dark)

	# Left side: a pair of wires looping off the housing, and one fat tube from the trigger guard up over the back.
	for w in 2:
		var o := w * 0.013
		_part(root, LowPoly.pipe(_hug([Vector2(-0.1 - o * 0.3, 0.085), Vector2(-0.125 - o, 0.06), Vector2(-0.12 - o, 0.03 - o * 0.5),
				Vector2(-0.085, 0.014 - o), Vector2(-0.02, 0.018 - o), Vector2(0.07, 0.03 - o), Vector2(0.13 - o, 0.026 - o),
				Vector2(0.16 - o, 0.0), Vector2(0.165 - o, -0.03)], 0.004), 0.0045), Vector3.ZERO, [dark, black][w])
	_part(root, LowPoly.pipe(_hug([Vector2(0.045, -0.084), Vector2(0.065, -0.06), Vector2(0.11, -0.046), Vector2(0.17, -0.036),
			Vector2(0.23, -0.016), Vector2(0.265, 0.02), Vector2(0.29, 0.055), Vector2(0.32, 0.066)], 0.009), 0.011, 6), Vector3.ZERO, mid)
	for c in [Vector2(0.11, -0.046), Vector2(0.23, -0.016)]:  # clamps
		_part(root, LowPoly.taper(Vector2(0.03, 0.012), Vector2(0.03, 0.012), 0.032), _hug([c], 0.006)[0], dark)
	return root


## Side-view points (z, y) pushed out onto the left of the housing, so lines drawn in the sketch lie on its surface.
static func _hug(points: Array[Vector2], lift: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in points:
		var r := 0.086 if p.x < 0.24 else lerpf(0.086, 0.068, (p.x - 0.24) / 0.08)
		var around := Vector2(-sqrt(maxf(r * r - p.y * p.y, 0.0)), p.y).normalized() * (r + lift)
		out.append(Vector3(around.x, around.y, p.x))
	return out


static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.rotation = rot
	m.material_override = Breakable.material(color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)


func _physics_process(delta: float) -> void:
	cooldown -= delta
	if cooldown <= 0.0 and Input.is_action_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		fire()


func _process(delta: float) -> void:
	kick = lerpf(kick, 0.0, 1.0 - exp(-10.0 * delta))
	position = REST + Vector3(0, 0, kick * 0.15)
	rotation.x = kick * 0.12


func fire() -> void:
	cooldown = player.fire_interval
	kick = 1.0
	var cam: Camera3D = player.camera
	var rocket := Rocket.new()
	rocket.radius = player.blast_radius
	rocket.knockback = player.rocket_knockback
	player.get_parent().add_child(rocket)
	rocket.launch(player, cam.global_position, -cam.global_basis.z, to_global(MUZZLE), player.rocket_speed)
