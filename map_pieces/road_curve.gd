# ROAD CURVE
# A bent piece of road. Attached to road_curve.tscn.
#
# Set Radius (bigger is gentler) and Angle (positive turns right, negative turns left) in the Inspector. The road redraws
# itself and moves its End marker, which is where the next piece joins. See chain.gd.

@tool
class_name RoadCurve
extends Node3D

# Loaded by path, not by class name: if Godot is open while files update, it can load a map before it has learned new class
# names, and the curves would come out blank with the road after them out of place.
const Bend := preload("res://art/low_poly/low_poly_bend.gd")

@export_range(20, 200, 5) var radius := 60.0:
	set(v):
		radius = v
		_rebuild()
@export_range(-180, 180, 5) var angle := 45.0:
	set(v):
		angle = v if v != 0.0 else 5.0  # a curve has to turn
		_rebuild()


func _ready() -> void:
	_rebuild()


## The road's center and direction part of the way along: 0 is the start, 1 is the end.
func along(t: float) -> Transform3D:
	var turned := deg_to_rad(absf(angle)) * t
	var side := signf(angle)
	return Transform3D(Basis(Vector3.UP, -turned * side), Vector3(radius * (1.0 - cos(turned)) * side, 0, -radius * sin(turned)))


func _rebuild() -> void:
	if not is_node_ready():
		return
	_bend($Asphalt, 0.0, 10.0)
	_bend($SidewalkInside, -6.0, 2.0)
	_bend($SidewalkOutside, 6.0, 2.0)
	_bend($Dashes, 0.0, 0.2, 5.0)
	$End.transform = along(1.0)


func _bend(strip: MeshInstance3D, offset: float, width: float, dash_spacing := 0.0) -> void:
	var mesh := Bend.new()
	mesh.radius = radius + offset
	mesh.angle = angle
	mesh.width = width
	mesh.dash_spacing = dash_spacing
	strip.mesh = mesh
	strip.position.x = radius * signf(angle)
