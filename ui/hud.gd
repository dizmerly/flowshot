class_name Hud
extends CanvasLayer
## Speed, lap and score readouts, plus the "+points" popups by the crosshair. Move or restyle the labels in hud.tscn.

const ROW := 38.0

@export_range(0, 5, 0.1) var speed_bonus := 1.0  ## Extra score multiplier per 10 m/s.
@export var popup_settings: LabelSettings

var hint := "F1 tuning   R reset   Esc mouse"
var total := 0
var rows: Array[Label] = []  # popups on screen, by row, so several breaks at once stack instead of overlapping

@onready var info: Label = $Info
@onready var total_label: Label = $Score


static func value(base: int, speed: float, bonus: float) -> int:
	# bonus is the extra multiplier earned per 10 m/s, so the default 1.0 pays x1 standing still and x2 at 10 m/s.
	return roundi(base * (1.0 + bonus * speed / 10.0))


func show_run(speed: float, lap: String) -> void:
	info.text = "%.1f m/s\n%s\n%s" % [speed, lap, hint]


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
	l.label_settings = popup_settings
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
