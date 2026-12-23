# F1 TUNING PANEL
# The in-game sliders. Save writes them to user://tuning.cfg, which loads next time you play.
#
# You never edit this to add a slider. Write "@export_range(min, max, step) var name := value" in player.gd, launcher.gd
# or hud.gd, and it appears here.

extends CanvasLayer

var path := "user://tuning.cfg"

var defaults := {}
var controls := {}  # property name -> slider or check box


func setup(targets: Array[Node]) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 100)
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, 680)
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	var row := HBoxContainer.new()
	box.add_child(row)
	for b in [["Save", save_preset], ["Load", load_preset], ["Defaults", reset]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		row.add_child(btn)

	for target in targets:
		for prop in target.get_property_list():
			if not prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or not prop.usage & PROPERTY_USAGE_EDITOR:
				continue
			if prop.type == TYPE_BOOL:
				_add_check(box, target, prop.name)
			elif prop.type == TYPE_FLOAT and prop.hint == PROPERTY_HINT_RANGE:
				_add_slider(box, target, prop.name, prop.hint_string.split_floats(","))

	load_preset()
	visible = false


func _add_slider(box: Control, target: Node, prop: String, limits: PackedFloat64Array) -> void:
	defaults[prop] = target.get(prop)
	var label := Label.new()
	box.add_child(label)
	var s := HSlider.new()
	s.min_value = limits[0]
	s.max_value = limits[1]
	s.step = limits[2]
	s.value = target.get(prop)
	label.text = "%s: %s" % [prop, s.value]
	s.value_changed.connect(func(x: float) -> void:
		target.set(prop, x)
		label.text = "%s: %s" % [prop, snappedf(x, s.step)])
	box.add_child(s)
	controls[prop] = s


func _add_check(box: Control, target: Node, prop: String) -> void:
	defaults[prop] = target.get(prop)
	var c := CheckBox.new()
	c.text = prop
	c.button_pressed = target.get(prop)
	c.toggled.connect(func(on: bool) -> void: target.set(prop, on))
	box.add_child(c)
	controls[prop] = c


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
	for prop in controls:
		cfg.set_value("tuning", prop, _read(prop))
	cfg.save(path)


func load_preset() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for prop in controls:
		_write(prop, cfg.get_value("tuning", prop, _read(prop)))


func reset() -> void:
	for prop in controls:
		_write(prop, defaults[prop])


func _read(prop: String) -> Variant:
	var c: Control = controls[prop]
	return c.button_pressed if c is CheckBox else c.value


func _write(prop: String, value: Variant) -> void:
	var c: Control = controls[prop]
	if c is CheckBox:
		c.button_pressed = value
	else:
		c.value = value
