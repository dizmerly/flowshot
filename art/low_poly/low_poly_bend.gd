# LOW POLY BEND
# A flat strip bent around a corner. Used for the asphalt, sidewalks and center line of road_curve.tscn.
# The middle of the turn is the mesh's origin. A positive angle bends right, a negative one left.

@tool
class_name LowPolyBend
extends LowPolyMesh

const FACET := 6.0  # degrees per flat piece. Strips with the same angle share edges, so they never leave gaps

@export var radius := 60.0:
	set(v):
		radius = v
		request_update()
@export var angle := 45.0:
	set(v):
		angle = v
		request_update()
@export var width := 10.0:
	set(v):
		width = v
		request_update()
@export var dash_spacing := 0.0:  ## Above 0, cuts the strip into dashes this many meters apart.
	set(v):
		dash_spacing = v
		request_update()


func _build() -> void:
	var dashed := dash_spacing > 0.0
	var pieces := ceili(absf(angle) / FACET)
	if dashed:
		pieces = maxi(roundi(radius * deg_to_rad(absf(angle)) / dash_spacing), 1)
	var step := deg_to_rad(absf(angle)) / pieces
	for i in pieces:
		var from := step * (i + (0.25 if dashed else 0.0))
		var to := step * (i + (0.75 if dashed else 1.0))
		var a := _at(radius - width / 2, from)
		var b := _at(radius - width / 2, to)
		var c := _at(radius + width / 2, to)
		var d := _at(radius + width / 2, from)
		if angle > 0.0:
			_tri(a, b, c)
			_tri(a, c, d)
		else:
			_tri(a, c, b)
			_tri(a, d, c)


func _at(r: float, turned: float) -> Vector3:
	return Vector3(-r * cos(turned) * signf(angle), 0, -r * sin(turned))
