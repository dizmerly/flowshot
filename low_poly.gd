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


## Shape spun around the Y axis, for barrels and rings. Profile points are (radius, y), walked with the outside on the left
## when going up, so start at the bottom. A profile that turns back down inside makes a bore.
static func lathe(profile: PackedVector2Array, sides := 10) -> ArrayMesh:
	var rings: Array[PackedVector3Array] = []
	for p in profile:
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			ring.append(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
		rings.append(ring)
	return _skin(rings, false)


## Pipe or wire following a path.
static func pipe(path: PackedVector3Array, radius: float, sides := 5) -> ArrayMesh:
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
	return _skin(rings, true)


## Adds a mesh to a hand-built model.
static func part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.rotation = rot
	m.material_override = Breakable.material(color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)


## Flat plate: a convex outline in the XZ plane, given thickness along Y. For fins.
static func plate(outline: PackedVector2Array, thickness: float) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for p in outline:
		lo.append(Vector3(p.x, -thickness / 2, p.y))
		hi.append(Vector3(p.x, thickness / 2, p.y))
	return _loft(lo, hi)


## Thin decal from rows of points, first row on top, each row running left to right as seen from the front.
static func sheet(rows: Array[PackedVector3Array]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows.size() - 1:
		for i in rows[r].size() - 1:
			_tri(st, rows[r][i], rows[r + 1][i], rows[r + 1][i + 1])
			_tri(st, rows[r][i], rows[r + 1][i + 1], rows[r][i + 1])
	return st.commit()


static func _skin(rings: Array[PackedVector3Array], caps: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rings[0].size()
	for r in rings.size() - 1:
		for i in n:
			var j := (i + 1) % n
			_tri(st, rings[r][i], rings[r + 1][i], rings[r + 1][j])
			_tri(st, rings[r][i], rings[r + 1][j], rings[r][j])
	if caps:
		var last := rings[rings.size() - 1]
		for i in range(1, n - 1):
			_tri(st, last[0], last[i + 1], last[i])
			_tri(st, rings[0][0], rings[0][i], rings[0][i + 1])
	return st.commit()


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
