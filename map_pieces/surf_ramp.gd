# SURF RAMP
# A ridge-shaped ramp to surf on. Attached to surf_ramp.tscn.
#
# To place one: drag it into a map. The node sits at the start of the ridge and the ramp runs along -Z.
# Rotate it on X to tilt it downhill. Length, width and steepness are in the Inspector.
# Faces must be steeper than 45 degrees, otherwise the player stands on them.

@tool
class_name SurfRamp
extends StaticBody3D

@export_range(5, 200, 1) var length := 48.0:
	set(v):
		length = v
		_rebuild()
@export_range(2, 30, 0.5) var half_width := 8.0:
	set(v):
		half_width = v
		_rebuild()
@export_range(46, 80, 1) var face_angle := 60.0:
	set(v):
		face_angle = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready():
		return
	var h := half_width * tan(deg_to_rad(face_angle))
	var mesh := PrismMesh.new()  # triangular prism, centered
	mesh.size = Vector3(half_width * 2, h, length)
	$Mesh.mesh = mesh
	$Mesh.position = Vector3(0, -h / 2, -length / 2)
	# One convex solid, so there are no inner edges to catch on at speed.
	var hull := ConvexPolygonShape3D.new()
	hull.points = mesh.get_faces()
	$Shape.shape = hull
	$Shape.position = $Mesh.position
