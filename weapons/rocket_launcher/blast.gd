# EXPLOSION FLASH
# The white ball you see when a rocket goes off. Visual only: it grows to the blast radius, fades and deletes itself.
# Attached to blast.tscn. The damage and push happen in rocket.gd.

extends MeshInstance3D

const LIFE := 0.25

var radius := 1.0
var age := 0.0


func _ready() -> void:
	_process(0.0)


func _process(delta: float) -> void:
	age += delta
	var t := age / LIFE
	if t >= 1.0:
		queue_free()
		return
	scale = Vector3.ONE * radius * 2.0 * (0.25 + 0.75 * sqrt(t))  # the sphere mesh is 1 m across
	transparency = 0.45 + 0.55 * t
