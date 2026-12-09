extends "res://tests/tithe_overhaul_check.gd"
## QA (round 3): the raid march on the bare zone (every overhaul node freed), with the round-3 terrain relief
## (default) or without it (`norelief`: the land script is swapped for tests/qa_tithe_norelief_land.gd).
## Compare the RAID lines of the two runs:
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_r3_raid
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_r3_raid norelief


func _run() -> void:
	var norelief := "norelief" in OS.get_cmdline_user_args()
	zone = load("res://levels/tithelands/tithelands.tscn").instantiate()
	if norelief:
		(zone.get_node("Terrain") as SculptedTerrain).land_script = load("res://tests/qa_tithe_norelief_land.gd")
	for n in ["OverhaulDressing", "OverhaulLights"] + ROUND2:
		var node := zone.get_node_or_null(n)
		if node:
			node.free()
	get_tree().root.add_child(zone)
	await _frames(40)
	terrain = zone.get_node("Terrain")
	player = get_tree().get_first_node_in_group(&"player") as Player
	print("QA raid march, bare zone, relief %s; height at hollow (9,110.3) = %.3f, at (0,100) = %.3f" % ["OFF" if norelief else "ON", terrain.height_at(9.0, 110.3), terrain.height_at(0.0, 100.0)])
	await _raids(true)
	_finish()
