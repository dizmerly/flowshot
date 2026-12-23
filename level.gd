extends Node3D
## Grey-box neighborhood street, built in code so it's easy to tweak. Road runs from z=0 toward -Z.

const STREET_LENGTH := 200.0
const HOUSES_PER_SIDE := 12
const HOUSE_SPACING := 16.0
const SURF_TOP := 33.0

var player: CharacterBody3D
var hud: Label
var score := Score.new()
var lap_start := -1.0
var last_lap := 0.0
var best_lap := INF


func _ready() -> void:
	_environment()
	_box(Vector3(0, -0.5, -STREET_LENGTH / 2), Vector3(140, 1, STREET_LENGTH + 60), Color(0.55, 0.7, 0.45))  # grass
	_box(Vector3(0, 0.01, -STREET_LENGTH / 2), Vector3(10, 0.02, STREET_LENGTH + 40), Color(0.3, 0.3, 0.33), false)  # road

	var heights := [4.0, 6.0, 5.0, 7.0]
	for side in [-1, 1]:
		for i in HOUSES_PER_SIDE:
			var z := -12.0 - i * HOUSE_SPACING
			if side == 1 and i == 0:
				_breakable_house(Vector3(14, 0, z))
				continue
			var h: float = heights[(i + (side + 1) / 2) % heights.size()]
			_box(Vector3(side * 14, h / 2, z), Vector3(8, h, 10), Color(0.9, 0.82, 0.7))  # house, flat roof to run on
			_box(Vector3(side * 14, h + 0.15, z), Vector3(8.6, 0.3, 10.6), Color(0.7, 0.35, 0.3))  # roof trim
			_box(Vector3(side * 10, 0.6, z - 8), Vector3(0.2, 1.2, 6), Color(0.95, 0.95, 0.95))  # fence across the alley: vault it
			if i % 2 == 0:
				_box(Vector3(side * 7.5, 1.1, z + 2), Vector3(3, 2.2, 3), Color(0.6, 0.5, 0.75))  # shed: step up to roofs
			if i % 3 == 1:
				_box(Vector3(side * 6, 4.5, z - 8), Vector3(0.3, 9, 0.3), Color(0.25, 0.25, 0.25))  # light pole: grapple it
				_box(Vector3(side * 4.5, 8.8, z - 8), Vector3(3, 0.25, 0.25), Color(0.25, 0.25, 0.25))

	for z in [-40.0, -100.0, -160.0]:
		_ramp(Vector3(0, 0, z), 12.0)  # hump: slide down the far side
	for z in [-25.0, -70.0, -130.0, -185.0]:
		_car(Vector3(-2.5 if int(z) % 2 == 0 else 2.5, 0, z))

	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -5.0 - i * 14.0
		_trash_can(Vector3(side * 5.6, 0, z))
		if i % 3 == 0:
			_trash_can(Vector3(side * 5.6, 0, z - 1.0))
		_mailbox(Vector3(-side * 5.6, 0, z - 3.0))

	_gate(0.0, Color(0.2, 1, 0.4))
	_gate(-STREET_LENGTH, Color(1, 0.3, 0.3))

	_surf_course()

	player = preload("res://player.gd").new()
	player.position = Vector3(0, 0.1, 6)
	add_child(player)
	add_child(score)
	player.run_reset.connect(_on_run_reset)

	var ui := CanvasLayer.new()
	add_child(ui)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(center)
	var dot := ColorRect.new()
	dot.custom_minimum_size = Vector2(4, 4)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(dot)
	hud = Label.new()
	hud.position = Vector2(12, 8)
	hud.add_theme_font_size_override("font_size", 22)
	ui.add_child(hud)
	var panel := preload("res://tuning_panel.gd").new()
	panel.player = player
	add_child(panel)


func _process(_delta: float) -> void:
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var lap := "Lap: --"
	if lap_start >= 0.0:
		lap = "Lap: %.2f s" % (_now() - lap_start)
	elif last_lap > 0.0:
		lap = "Last: %.2f s   Best: %.2f s" % [last_lap, best_lap]
	hud.text = "%.1f m/s\n%s\nF1 tuning   R reset   T surf course   Esc mouse" % [speed, lap]


func _on_broken(prop: Breakable) -> void:
	var speed := Vector2(player.velocity.x, player.velocity.z).length()  # same number the speedometer shows
	score.add(Score.value(prop.points, speed, player.speed_bonus))


func _on_run_reset() -> void:
	score.reset()
	lap_start = -1.0
	get_tree().call_group("breakable", "restore")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_T:
		player.teleport(Vector3(63, SURF_TOP + 0.1, -4))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _box(pos: Vector3, size: Vector3, color: Color, solid := true) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.position = pos
	b.size = size
	b.use_collision = solid
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.from_hsv(0, 0, color.get_luminance()) if solid else color  # grey-box: solids grey, markings keep color
	b.material = m
	add_child(b)
	return b


func _ramp(pos: Vector3, angle_deg: float) -> void:
	var length := 8.0
	var rise := sin(deg_to_rad(angle_deg)) * length / 4  # center height of each half
	for dir in [1, -1]:
		var r := _box(pos + Vector3(0, rise - 0.2, dir * length / 2 * cos(deg_to_rad(angle_deg)) / 2), Vector3(6, 0.4, length / 2 + 0.3), Color(0.85, 0.6, 0.3))
		r.rotation_degrees.x = angle_deg * dir


func _prop(pos: Vector3) -> Breakable:
	var b := Breakable.new()
	b.position = pos
	b.broken.connect(_on_broken)
	add_child(b)
	return b


func _box_mesh(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _car(pos: Vector3) -> void:
	var b := _prop(pos)
	b.add_part(LowPoly.taper(Vector2(1.9, 4.4), Vector2(1.7, 4.1), 0.7), Vector3(0, 0.65, 0))
	b.add_part(LowPoly.taper(Vector2(1.6, 2.6), Vector2(1.2, 1.4), 0.6, 0.15), Vector3(0, 1.3, 0.3))
	for x in [-0.85, 0.85]:
		for z in [-1.4, 1.4]:
			b.add_part(LowPoly.prism(0.36, 0.36, 0.25, 8), Vector3(x, 0.36, z), Color(0.2, 0.2, 0.2), false, Vector3(0, 0, PI / 2))


func _trash_can(pos: Vector3) -> void:
	var b := _prop(pos)
	b.add_part(LowPoly.prism(0.26, 0.34, 0.9), Vector3(0, 0.45, 0))
	b.add_part(LowPoly.prism(0.38, 0.2, 0.14), Vector3(0, 0.97, 0), Color(0.4, 0.4, 0.4), false)


func _mailbox(pos: Vector3) -> void:
	var b := _prop(pos)
	b.add_part(LowPoly.prism(0.07, 0.05, 1.0, 4), Vector3(0, 0.5, 0), Color(0.4, 0.4, 0.4), false)
	b.add_part(LowPoly.taper(Vector2(0.5, 0.32), Vector2(0.5, 0.14), 0.36), Vector3(0, 1.16, 0))


func _breakable_house(pos: Vector3) -> void:
	# Hollow two-storey house. Grey shell stays; the orange door and windows break and leave openings you can go through.
	var size := Vector3(8, 6, 10)
	var wall := 0.3
	var shell := CSGCombiner3D.new()
	shell.position = pos
	shell.use_collision = true
	add_child(shell)
	var grey := Breakable.material(Color(0.5, 0.5, 0.5))
	_csg(shell, Vector3(0, size.y / 2, 0), size, grey)
	_csg(shell, Vector3(0, size.y / 2 - wall, 0), size - Vector3(wall * 2, 0, wall * 2), grey, true)  # open to the ground, so no door sill
	_csg(shell, Vector3(0, 3, 0), Vector3(size.x - 0.2, 0.2, size.z - 0.2), grey)  # upper floor
	_csg(shell, Vector3(2.8, 3, 0), Vector3(1.6, 0.4, 5), grey, true)  # stairwell

	var window := Vector3(1.4, 2.0, wall)  # tall enough to fly through
	var openings := []  # [position, size, turned to face along x]
	for y in [1.6, 4.6]:
		for z in [-3.2, 3.2]:
			openings.append([Vector3(-1, y, z), window, true])
			openings.append([Vector3(1, y, z), window, true])
		for x in [-1.8, 1.0]:
			openings.append([Vector3(x, y, -1), window, false])
			openings.append([Vector3(x, y, 1), window, false])
	openings.append([Vector3(-1, 4.6, 0), window, true])
	openings.append([Vector3(-1, 1.15, 0), Vector3(1.4, 2.3, wall), true])  # front door, faces the road
	for o in openings:
		var c: Vector3 = o[0]
		var s: Vector3 = o[1]
		if o[2]:
			c.x *= (size.x - wall) / 2
			s = Vector3(s.z, s.y, s.x)
		else:
			c.z *= (size.z - wall) / 2
		var thick := Vector3(0.2, 0, 0) if o[2] else Vector3(0, 0, 0.2)
		_csg(shell, c, s + thick, grey, true)
		_prop(pos + c).add_part(_box_mesh(s - thick), Vector3.ZERO)

	var ramp := _box(pos + Vector3(2.8, 1.62, 0), Vector3(1.5, 0.15, 5.6), Color(0.8, 0.8, 0.8))  # up the stairwell
	ramp.rotation_degrees.x = 31.0
	_box(pos + Vector3(0, size.y + 0.15, 0), Vector3(8.6, 0.3, 10.6), Color(0.7, 0.35, 0.3))  # roof trim


func _csg(parent: Node, pos: Vector3, size: Vector3, mat: Material, cut := false) -> void:
	var b := CSGBox3D.new()
	b.position = pos
	b.size = size
	b.material = mat
	if cut:
		b.operation = CSGShape3D.OPERATION_SUBTRACTION
	parent.add_child(b)


func _surf_course() -> void:
	# Beside the street at x=60: stairs up to a platform, then four descending ridge-shaped surf ramps (60 deg faces).
	# Gaps are short enough to clear at the speed the previous ramp gives you.
	var x := 60.0
	for k in range(1, 28):
		_box(Vector3(x, 0.6 * k, 2.0 * (27 - k) + 1.0), Vector3(6, 1.2 * k, 2), Color(0.5, 0.5, 0.5))
	_box(Vector3(x, SURF_TOP - 0.5, -10), Vector3(16, 1, 20), Color(0.5, 0.5, 0.5))  # start platform
	var length := 48.0
	var pitch := 7.0
	var half_w := 8.0
	var h := half_w * tan(deg_to_rad(60.0))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.5, 0.5)
	for i in 4:
		var r := CSGPolygon3D.new()
		r.polygon = PackedVector2Array([Vector2(-half_w, -h), Vector2(0, 0), Vector2(half_w, -h)])
		r.depth = length
		r.material = m
		r.position = Vector3(x, SURF_TOP - 8.0 * i, -20.0 - 54.0 * i)  # apex line starts here, extrudes toward -Z
		r.rotation_degrees.x = -pitch
		add_child(r)
		# One convex solid instead of CSG's triangle mesh, so there are no inner edges to catch on at speed.
		var hull := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for v in r.polygon:
			pts.append(Vector3(v.x, v.y, 0))
			pts.append(Vector3(v.x, v.y, -length))
		hull.points = pts
		var shape := CollisionShape3D.new()
		shape.shape = hull
		var body := StaticBody3D.new()
		body.add_child(shape)
		r.add_child(body)
	_box(Vector3(x, -0.5, -260), Vector3(40, 1, 100), Color(0.5, 0.5, 0.5))  # landing area
	_box(Vector3(85, -0.5, -130), Vector3(30, 1, 380), Color(0.5, 0.5, 0.5))  # ground beside the ramps
	_box(Vector3(x, -0.5, 45), Vector3(20, 1, 30), Color(0.5, 0.5, 0.5))  # ground at the foot of the stairs


func _gate(z: float, color: Color) -> void:
	_box(Vector3(0, 0.03, z), Vector3(10, 0.02, 0.5), color, false)
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 30, 1)
	shape.shape = box
	area.add_child(shape)
	area.position = Vector3(0, 10, z)
	add_child(area)
	area.body_entered.connect(_on_gate.bind(z == 0.0))


func _on_gate(body: Node3D, is_start: bool) -> void:
	if body != player:
		return
	if is_start:
		lap_start = _now()
	elif lap_start >= 0.0:
		last_lap = _now() - lap_start
		best_lap = minf(best_lap, last_lap)
		lap_start = -1.0


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)
