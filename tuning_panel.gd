extends CanvasLayer
## F1 tuning panel: one slider per player value. Save writes user://tuning.cfg, which loads on start.

const PATH := "user://tuning.cfg"
const VALUES := [
	["sensitivity", 0.05, 5.0, 0.01],
	["fov", 70.0, 130.0, 1.0],
	["fov_stretch", 0.0, 40.0, 1.0],
	["run_speed", 2.0, 20.0, 0.1],
	["sprint_speed", 2.0, 30.0, 0.1],
	["ground_accel", 1.0, 30.0, 0.5],
	["ground_friction", 0.0, 15.0, 0.1],
	["stop_speed", 0.0, 10.0, 0.1],
	["air_accel", 0.0, 50.0, 0.5],
	["air_cap", 0.1, 5.0, 0.05],
	["jump_height", 0.2, 4.0, 0.05],
	["double_jump_height", 0.0, 4.0, 0.05],
	["gravity", 5.0, 50.0, 0.5],
	["slide_boost", 0.0, 10.0, 0.1],
	["slide_friction", 0.0, 10.0, 0.1],
	["wall_jump_push", 0.0, 20.0, 0.1],
	["mantle_max_height", 0.0, 3.0, 0.05],
	["grapple_range", 5.0, 80.0, 1.0],
	["grapple_reel", 0.0, 30.0, 0.5],
	["grapple_pull", 0.0, 150.0, 0.5],
	["grapple_break_dist", 0.5, 10.0, 0.1],
	["rocket_speed", 10.0, 150.0, 1.0],
	["fire_interval", 0.1, 2.0, 0.05],
	["blast_radius", 1.0, 12.0, 0.1],
	["rocket_knockback", 0.0, 40.0, 0.5],
	["speed_bonus", 0.0, 5.0, 0.1],
	["bob_amount", 0.0, 0.2, 0.005],
	["bob_freq", 0.0, 5.0, 0.05],
	["land_shake", 0.0, 3.0, 0.05],
]

var player: Node
var defaults := {}
var sliders := {}
var hop_box: CheckBox


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 100)
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, 680)
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	for v in VALUES:
		var prop: String = v[0]
		defaults[prop] = player.get(prop)
		var label := Label.new()
		box.add_child(label)
		var s := HSlider.new()
		s.min_value = v[1]
		s.max_value = v[2]
		s.step = v[3]
		s.value_changed.connect(func(x: float) -> void:
			player.set(prop, x)
			label.text = "%s: %s" % [prop, snappedf(x, v[3])])
		s.value = player.get(prop)
		label.text = "%s: %s" % [prop, s.value]
		box.add_child(s)
		sliders[prop] = s

	hop_box = CheckBox.new()
	hop_box.text = "auto_hop (hold Space to bunny hop)"
	hop_box.button_pressed = player.auto_hop
	hop_box.toggled.connect(func(on: bool) -> void: player.auto_hop = on)
	box.add_child(hop_box)

	var row := HBoxContainer.new()
	box.add_child(row)
	for b in [["Save", save_preset], ["Load", load_preset], ["Defaults", reset]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		row.add_child(btn)

	load_preset()
	visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		visible = not visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		visible = false  # clicked back into the game


func save_preset() -> void:
	var cfg := ConfigFile.new()
	for prop in sliders:
		cfg.set_value("tuning", prop, player.get(prop))
	cfg.set_value("tuning", "auto_hop", player.auto_hop)
	cfg.save(PATH)


func load_preset() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for prop in sliders:
		sliders[prop].value = cfg.get_value("tuning", prop, player.get(prop))
	hop_box.button_pressed = cfg.get_value("tuning", "auto_hop", player.auto_hop)


func reset() -> void:
	for prop in sliders:
		sliders[prop].value = defaults[prop]
	hop_box.button_pressed = true
