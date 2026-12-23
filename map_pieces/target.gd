# TARGET
# Marks one window (or car, or anything breakable) as a target. Attached to target.tscn. Needs a TargetRun in the map.
#
# Drag target.tscn into the map and move it onto a window. The nearest breakable thing becomes the target when you play.
# Put it inside the piece of road it stands next to, and it moves with the street.
# The pink ball is only there in the editor, so you can find it.

@tool
class_name Target
extends Marker3D


func _ready() -> void:
	$Ball.visible = Engine.is_editor_hint()
