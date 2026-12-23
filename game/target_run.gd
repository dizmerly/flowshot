# TARGET RUN
# Turns a map into a target lap: only the marked targets are orange, and the aim is to hit all of them before the finish.
# Attached to target_run.tscn. Drop one in a map that has lap gates, then place targets (map_pieces/target.tscn).
#
# Everything else that would break goes grey and shrugs off rockets. Grey windows still give way when you run into them, but
# pay nothing.
# Untick Enabled to play the map the normal way, with everything orange.

class_name TargetRun
extends Node

@export var enabled := true
@export var bright: Material  ## What targets are painted with. Ignores shadows, so you can spot them down a dark street.
@export var plain: Material  ## What everything that isn't a target is painted with.

var targets: Array[Breakable] = []
var others: Array[Breakable] = []


## Called by game.gd when the map starts.
func setup() -> void:
	for prop: Breakable in get_tree().get_nodes_in_group("breakable"):
		others.append(prop)
	for mark: Target in get_tree().get_nodes_in_group("target"):
		var prop := _nearest(mark.global_position)
		if prop:
			targets.append(prop)
			others.erase(prop)
	for prop in others:
		prop.make_plain(plain)
	for prop in targets:
		prop.paint(bright)


func hit() -> int:
	return targets.filter(func(t: Breakable) -> bool: return not t.intact).size()


func restore() -> void:
	for prop: Breakable in targets + others:
		prop.restore()


func _nearest(at: Vector3) -> Breakable:
	var best: Breakable = null
	var closest := INF
	for prop in others:
		var away := prop.center().distance_squared_to(at)
		if away < closest:
			closest = away
			best = prop
	return best
