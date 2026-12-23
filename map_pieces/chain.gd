# CHAIN
# Joins pieces end to end. Put it on a Node3D and add pieces as its children. Streets are chains of road, and city buildings
# are chains of floors.
#
# Each piece starts where the one above it in the Scene dock ends. Add, delete, reorder or bend a piece and everything after
# it follows, along with whatever is inside those pieces. So put houses, lamps and cars inside the piece they stand next to.
# Only the first piece can be moved by hand.
# Any scene with a Marker3D called End works as a piece.

@tool
class_name Chain
extends Node3D


func _ready() -> void:
	set_process(Engine.is_editor_hint())
	join()


func _process(_delta: float) -> void:
	join()


func join() -> void:
	var next := Transform3D.IDENTITY
	var first := true
	for piece in get_children():
		var end := piece.get_node_or_null("End") as Node3D
		if not end:
			continue
		if not first and not piece.transform.is_equal_approx(next):
			piece.transform = next
		first = false
		next = piece.transform * end.transform
