class_name Score
extends CanvasLayer
## Running total plus the "+points" popups by the crosshair.

const ROW := 38.0

var total := 0
var total_label := Label.new()
var rows: Array[Label] = []  # popups on screen, by row, so several breaks at once stack instead of overlapping


static func value(base: int, speed: float, bonus: float) -> int:
	# bonus is the extra multiplier earned per 10 m/s, so the default 1.0 pays x1 standing still and x2 at 10 m/s.
	return roundi(base * (1.0 + bonus * speed / 10.0))


func _ready() -> void:
	total_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	total_label.offset_top = 8
	total_label.offset_right = -16
	total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total_label.add_theme_font_size_override("font_size", 36)
	add_child(total_label)
	reset()


func reset() -> void:
	total = 0
	total_label.text = "0"


func add(points: int) -> void:
	total += points
	total_label.text = str(total)

	var row := rows.find(null)
	if row < 0:
		row = rows.size()
		rows.append(null)
	var l := Label.new()
	l.text = "+%d" % points
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Breakable.ORANGE)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	rows[row] = l
	l.position = get_viewport().get_visible_rect().size / 2 + Vector2(50, -20 - row * ROW)
	l.pivot_offset = l.size / 2
	l.scale = Vector2.ONE * 1.5
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.12)
	t.tween_interval(0.35)
	t.tween_callback(func() -> void: rows[row] = null)
	t.tween_property(l, "position:y", l.position.y - ROW, 0.35)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.35)
	t.tween_callback(l.queue_free)
