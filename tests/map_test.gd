# TEST: MAPS
# Loads every map in maps/, including new ones you add, and checks the player lands and every prop breaks and scores.
#
# Run: godot --headless --path . --fixed-fps 120 -s res://tests/map_test.gd

extends TestBase


func run() -> void:
	for file in ResourceLoader.list_directory("res://maps"):
		await load_map(file)
		await ticks(60)
		var props := get_nodes_in_group("breakable")
		check("%s: player lands" % file, p.grounded and not tunnelled())
		check("%s: all %d breakables have a size" % [file, props.size()], props.all(func(b: Breakable) -> bool: return b.bounds.size.length() > 0.5))
		var wrong := 0
		for b: Breakable in props:
			var before := game.hud.total
			b.shatter(b.center())
			wrong += int(game.hud.total - before != b.points)
		check("%s: every breakable breaks and scores" % file, wrong == 0)
		check("%s: F1 panel lists the values" % file, game.get_node("TuningPanel").controls.has("rocket_speed"))
