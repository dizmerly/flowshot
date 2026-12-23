# GAME RULES
# What ties a map together: adding up score, timing laps, resetting with R, hiding the text with F2. Attached to game.tscn.
# Every map needs one game.tscn and one player.tscn.
#
# You don't wire anything up. It finds props, lap gates and the surf start by their groups when the map loads.
# In a map with a TargetRun, a lap only counts as your best if you hit every target.
# To change how points are worked out: see Hud.value in ui/hud.gd.

class_name Game
extends Node

var player: Player
var surf_start: Node3D
var targets: TargetRun  # only in maps that have one switched on
var lap_start := -1.0
var last_lap := 0.0
var last_note := ""
var best_lap := INF
var clock := 0.0  # simulated seconds, so a frame hitch can't stretch or shrink a lap

@onready var hud: Hud = $HUD


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	surf_start = get_tree().get_first_node_in_group("surf_start")
	if surf_start:
		hud.hint += "   T surf course"
	if not player.is_node_ready():
		await player.ready
	player.run_reset.connect(_on_run_reset)
	for gate: LapGate in get_tree().get_nodes_in_group("lap_gate"):
		gate.body_entered.connect(_on_gate.bind(gate.is_finish))
	var run := get_tree().get_first_node_in_group("target_run") as TargetRun
	if run and run.enabled:
		targets = run
		targets.setup()
	for prop: Breakable in get_tree().get_nodes_in_group("breakable"):
		prop.broken.connect(_on_broken)
	var tunable: Array[Node] = [player, player.launcher, hud]
	$TuningPanel.setup(tunable)


func _process(_delta: float) -> void:
	var lap := "Lap: --"
	if lap_start >= 0.0:
		lap = "Lap: %.2f s" % (clock - lap_start)
	if last_lap > 0.0:
		lap += "   Last: %.2f s%s   Best: %s" % [last_lap, last_note, "%.2f s" % best_lap if best_lap < INF else "--"]
	if targets:
		lap += "\nTargets: %d / %d" % [targets.hit(), targets.targets.size()]
	hud.show_run(_speed(), lap)


func _physics_process(delta: float) -> void:
	clock += delta


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("hide_hud"):
		hud.visible = not hud.visible
	elif event.is_action_pressed("surf_course") and surf_start:
		player.teleport(surf_start.global_position)


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _on_broken(prop: Breakable) -> void:
	hud.add(Hud.value(prop.points, _speed(), hud.speed_bonus))


func _on_run_reset() -> void:
	hud.reset()
	lap_start = -1.0
	if targets:
		targets.restore()
	else:
		get_tree().call_group("breakable", "restore")
	get_tree().call_group("rocket", "queue_free")


func _on_gate(body: Node3D, is_finish: bool) -> void:
	if body != player:
		return
	if not is_finish:
		lap_start = clock
		if targets:  # every lap starts fresh, so scores and times compare
			targets.restore()
			hud.reset()
	elif lap_start >= 0.0:
		last_lap = clock - lap_start
		var missed := targets.targets.size() - targets.hit() if targets else 0
		last_note = " (missed %d)" % missed if missed else ""
		if not missed:
			best_lap = minf(best_lap, last_lap)
		lap_start = -1.0
