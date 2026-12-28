extends Node
## Highcrown's yards: can a guard still reach you? A Zealot is set on a player who shifts about (2 m either way) behind the new buildings,
## fences and stacks, once in each area, and must get within striking distance. "bare" runs the same chases without the
## yard props ("OLD" ones go round buildings that were always there), to tell a new problem from an old one. part=1/3 runs every third chase (run the parts side by side).
##   Godot_console --headless --fixed-fps 60 --path . --script res://tests/run.gd -- yards_chase_check [bare] [part=1/3]

const SECONDS := 22.0
const REACH := 3.0
## name, guard x, z, player x, z
## (The armoury's player stands inside it, by its north wall: the ground behind that wall is solid rock.)
const CHASES := [
	["pells", -14, 15, -14, 7.5], ["tilt lane", -33, 18, -44, 18], ["muster platform", 9, -1, 20.5, -1], ["targets", 27, 9, 27, 1.2],
	["bakehouse", -98, 15, -90.75, 2.8], ["brewhouse", -90.8, 15, -74.8, 6], ["garden through", -65, 32, -65, 5], ["garden inside", -52, 22, -70, 18],
	["well", -88, 22, -80, 24.5], ["camp", -79, 66, -79, 77.5], ["wash lines", -111, 66, -119, 71.5], ["carpenter", -65, 60, -65, 45.5],
	["saw trestle", -52, 59, -52, 67], ["great engine", -34, 53, -34, 68], ["timber wagons", -46, 24, -54, 24], ["sacks", -104, 22, -112, 22],
	["tally shelter", 30, 58, 35.5, 48.5], ["supply wagons", 46, 44, 54, 44], ["forge", 55.6, 63, 55.6, 76.5], ["charcoal", 42, 73, 50, 64.5],
	["hay barn", 64, 32, 64, 19], ["paddock through", 101, 47, 123, 36], ["paddock inside", 100, 33, 116, 50], ["dog run", 107, 64, 118, 73],
	["sties", 87, 61.5, 87, 73], ["slaughter shed", 87, 73, 94, 80], ["justice", 49, 15, 49, 4.5], ["bowyer", 69, -1, 81.5, 3.5],
	["masons", 113, 7, 106, -1], ["cut stone", 118, 21, 118, 12],
	["kitchen", 27, -32, 20.5, -46.5], ["wash-house", 46, -80, 62, -80], ["sheets", 53, -85.5, 53, -91], ["hens", 52, -66, 63, -71],
	["kitchen garden", 75, -63, 70, -74], ["orchard", 76.5, -77, 88, -94], ["noble garden", 71, -39, 88, -44], ["canvas stores", 80, -12, 80, -25],
	["herbs", -41, -50, -49, -42.3], ["infirmary", -76, -69.5, -86, -76.5], ["graves", -74, -30, -95.4, -33], ["ring", -72, -92, -88, -92],
	["OLD armoury", 88, 16, 88, 0.5], ["OLD guard quarters", -57, -75, -57, -94], ["OLD mess hall", -100, 52, -73, 52],
	["winter wood", -34, -87, -34, -98.6],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var part := 0
	var parts := 1
	for a in args:
		if a.begins_with("part="):
			part = a.trim_prefix("part=").get_slice("/", 0).to_int() - 1
			parts = a.get_slice("/", 1).to_int()
	Net.world_scene = "res://levels/highcrown/highcrown.tscn"
	var scene: Node = load("res://levels/highcrown/highcrown.tscn").instantiate()
	scene.get_node(^"SpawnDirector").free()
	if "bare" in args:
		scene.get_node(^"Yards").free()
	get_tree().root.add_child(scene)
	for i in 30:
		await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var terrain := scene.get_node(^"Terrain") as ZoneTerrain
	var space := player.get_world_3d().direct_space_state
	var bad := 0
	for k in range(part, CHASES.size(), parts):
		var c: Array = CHASES[k]
		var goal := _ground(space, c[3], c[4])
		var from := _ground(space, c[1], c[2])
		player.velocity = Vector3.ZERO
		player.global_position = goal
		var e := (load("res://game/enemies/zealot.tscn") as PackedScene).instantiate() as Enemy
		e.position = from
		scene.add_child(e, true)
		for i in 10:
			await get_tree().physics_frame
		e._taunt(1, 999.0)
		var across := (goal - from).cross(Vector3.UP).normalized()
		var best := INF
		var t := 0.0
		while t < SECONDS and best > REACH:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			player.health = player.max_health()
			player.global_position = goal + across * sin(t * 1.2) * 2.0
			if e.state == Enemy.State.IDLE or e.state == Enemy.State.RETURN:
				e._taunt(1, 999.0)
			best = minf(best, e.global_position.distance_to(player.global_position))
		if best > REACH:
			bad += 1
			print("  STUCK %s: got within %.1f m, stopped at (%.1f, %.1f)" % [c[0], best, e.global_position.x, e.global_position.z])
		else:
			print("  ok %s in %.1f s" % [c[0], t])
		e.queue_free()
		await get_tree().physics_frame
	print("%s: %d chase(s) stuck" % ["PASS" if bad == 0 else "FAIL", bad])
	get_tree().quit(0 if bad == 0 else 1)


## Standing height at a place (skipping roofs: the lowest floor with room above the yard's ground).
func _ground(space: PhysicsDirectSpaceState3D, x: float, z: float) -> Vector3:
	var y := 24.0 if z < -5.4 else 12.0
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 1.5, z), Vector3(x, y - 2.0, z), 1)
	var hit := space.intersect_ray(q)
	return (hit.position if not hit.is_empty() else Vector3(x, y, z)) + Vector3.UP * 0.05
