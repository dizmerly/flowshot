# LOW POLY PIPE
# A pipe or wire that follows a list of points. Used for the launcher's wires and tube, and the rocket's eyes.
# Edit Path in the Inspector to bend it.

@tool
class_name LowPolyPipe
extends LowPolyMesh

@export var path: PackedVector3Array:
	set(v):
		path = v
		request_update()
@export var radius := 0.01:
	set(v):
		radius = v
		request_update()
@export_range(3, 12) var sides := 5:
	set(v):
		sides = v
		request_update()


func _build() -> void:
	var rings: Array[PackedVector3Array] = []
	var side := Vector3.ZERO
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		# Carry the previous ring's direction forward so the pipe doesn't twist between bends.
		var guide := side if side != Vector3.ZERO else (Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP)
		side = (guide - along * guide.dot(along)).normalized()
		var up := side.cross(along)
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			ring.append(path[i] + (side * cos(a) + up * sin(a)) * radius)
		rings.append(ring)
	_skin(rings, true)
