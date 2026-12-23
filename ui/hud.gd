# HUD
# What's on screen: speed, lap time, total score, and the "+points" popups by the crosshair. Attached to hud.tscn.
#
# To move or restyle text: edit hud.tscn. To change popup style: Popup Settings in the Inspector.
# The points formula is the value() function. Speed Bonus in the Inspector sets how much going fast pays.

class_name Hud
extends CanvasLayer

const ROW := 38.0
const COLUMN := 110.0  # wide enough for a four-digit popup at its pop-in scale

@export_range(0, 5, 0.1) var speed_bonus := 1.0  ## Extra score multiplier per 10 m/s.
@export var popup_settings: LabelSettings

var hint := "F1 tuning   F2 hide text   R reset   Esc mouse"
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
	var center := get_viewport().get_visible_rect().size / 2
	var per_column := maxi(1, int((center.y - 20) / ROW))  # leaves the top one room to float up as it fades
	l.position = center + Vector2(50 + row / per_column * COLUMN, -20 - row % per_column * ROW)
	l.pivot_offset = l.size / 2
	l.scale = Vector2.ONE * 1.5
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.12)
	t.tween_interval(0.35)
	t.tween_callback(func() -> void: rows[row] = null)
	t.tween_property(l, "position:y", l.position.y - ROW, 0.35)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.35)
	t.tween_callback(l.queue_free)
