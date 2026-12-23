class_name LowPoly
## Style rule: every object is low poly with hard, flat-shaded facets. Build props from these instead of Godot's smooth primitives.


## Upright n-sided prism, centered. Different radii taper it; a zero top radius makes a cone.
static func prism(bottom: float, top: float, height: float, sides := 6) -> ArrayMesh:
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		var dir := Vector3(cos(a), 0, sin(a))
		lo.append(dir * bottom + Vector3.DOWN * height / 2)
		hi.append(dir * top + Vector3.UP * height / 2)
	return _loft(lo, hi)


## Box whose top can be a different size and slid along z: car cabins, bins, wedges.
static func taper(bottom: Vector2, top: Vector2, height: float, top_z := 0.0) -> ArrayMesh:
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		lo.append(Vector3(c.x * bottom.x / 2, -height / 2, c.y * bottom.y / 2))
		hi.append(Vector3(c.x * top.x / 2, height / 2, c.y * top.y / 2 + top_z))
	return _loft(lo, hi)


static func _loft(lo: PackedVector3Array, hi: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := lo.size()
	for i in n:
		var j := (i + 1) % n
		_tri(st, lo[i], hi[i], hi[j])
		_tri(st, lo[i], hi[j], lo[j])
		if i > 0 and i < n - 1:
			_tri(st, hi[0], hi[j], hi[i])
			_tri(st, lo[0], lo[i], lo[j])
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# One normal per triangle, unshared vertices: that is what gives the hard facets.
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-12:
		return  # the tip of a cone
	for v in [a, c, b]:  # Godot fronts are clockwise
		st.set_normal(normal.normalized())
		st.add_vertex(v)
