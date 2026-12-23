# LOW POLY MESH (base for all the shapes)
# Shared code behind the other files in this folder. It gives every triangle its own flat shading, which is the game's look.
# You won't use this one directly. Pick LowPolyBox, LowPolyPrism and so on as a MeshInstance3D's mesh.

@tool
@abstract
class_name LowPolyMesh
extends PrimitiveMesh

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()


## Subclasses add their triangles here.
@abstract func _build() -> void


func _create_mesh_array() -> Array:
	_verts.clear()
	_normals.clear()
	_build()
	if _verts.is_empty():
		_verts = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		_normals = [Vector3.UP, Vector3.UP, Vector3.UP]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	return arrays


## Counter-clockwise from outside.
func _tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-14:
		return  # collapsed, such as the tip of a cone
	normal = normal.normalized()
	_verts.append_array([a, c, b])  # Godot's front faces are clockwise
	_normals.append_array([normal, normal, normal])


## Joins rings of points into a skin, with optional flat ends.
func _skin(rings: Array[PackedVector3Array], caps: bool) -> void:
	if rings.size() < 2:
		return
	var n := rings[0].size()
	for r in rings.size() - 1:
		for i in n:
			var j := (i + 1) % n
			_tri(rings[r][i], rings[r + 1][i], rings[r + 1][j])
			_tri(rings[r][i], rings[r + 1][j], rings[r][j])
	if caps:
		var first := rings[0]
		var last := rings[rings.size() - 1]
		for i in range(1, n - 1):
			_tri(last[0], last[i + 1], last[i])
			_tri(first[0], first[i], first[i + 1])


static func _ring(radius: float, y: float, sides: int) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		ring.append(Vector3(cos(a) * radius, y, sin(a) * radius))
	return ring
