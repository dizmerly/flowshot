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


## Swap the placeholder tube here once the director's launcher model arrives. The barrel points along -Z.
static func build_model() -> Node3D:
	var root := Node3D.new()
	var tube := MeshInstance3D.new()
	tube.mesh = LowPoly.prism(0.07, 0.07, 0.8, 8)
	tube.rotation.x = -PI / 2
	var grip := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.18, 0.07)
	grip.mesh = box
	grip.position = Vector3(0, -0.14, 0.08)
	for m: MeshInstance3D in [tube, grip]:
		m.material_override = Breakable.material(Color(0.35, 0.35, 0.35))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	return root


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
