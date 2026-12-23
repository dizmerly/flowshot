# LAP GATE
# The line across the road that starts or stops the lap timer. A timed map needs two: one normal, and one with
# Is Finish ticked. Attached to lap_gate.tscn. The timer itself is in game.gd.

@tool
class_name LapGate
extends Area3D

@export var is_finish := false:
	set(v):
		is_finish = v
		_recolor()


func _init() -> void:
	add_to_group("lap_gate")


func _ready() -> void:
	_recolor()


func _recolor() -> void:
	if is_node_ready():
		$Line.material_override = preload("res://art/materials/line_finish.tres") if is_finish \
				else preload("res://art/materials/line_start.tres")
