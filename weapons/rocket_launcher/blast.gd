extends MeshInstance3D
## Explosion flash: grows to the blast radius and fades out.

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
