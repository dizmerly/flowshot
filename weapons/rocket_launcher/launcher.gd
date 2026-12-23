class_name Launcher
extends Node3D
## Rocket launcher held in view. Hold left mouse to keep firing. The barrel points along -Z.

@export var rocket_scene: PackedScene
@export_range(10, 150, 1) var rocket_speed := 45.0
@export_range(0.1, 2, 0.05) var fire_interval := 0.7
@export_range(1, 12, 0.1) var blast_radius := 4.5
@export_range(0, 40, 0.5) var rocket_knockback := 14.0  ## Rocket jump strength.

var player: CharacterBody3D  # set by the player
var cooldown := 0.0
var kick := 0.0

@onready var rest := position  # wherever the launcher is placed in player.tscn


func _physics_process(delta: float) -> void:
	cooldown -= delta
	if cooldown <= 0.0 and Input.is_action_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		fire()


func _process(delta: float) -> void:
	kick = lerpf(kick, 0.0, 1.0 - exp(-10.0 * delta))
	position = rest + Vector3(0, 0, kick * 0.15)
	rotation.x = kick * 0.12


func fire() -> void:
	cooldown = fire_interval
	kick = 1.0
	var rocket: Rocket = rocket_scene.instantiate()
	rocket.player = player
	rocket.radius = blast_radius
	rocket.knockback = rocket_knockback
	player.get_parent().add_child(rocket)
	var cam := player.get_node("Camera") as Camera3D
	rocket.launch(cam.global_position, -cam.global_basis.z, $Muzzle.global_position, rocket_speed)
