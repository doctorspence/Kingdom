extends "res://tests/fort_play.gd"

func run_test() -> void:
	var guards := fort.get_node("Coven")
	var elder := guards.get_node("Elder") as Enemy
	var west := guards.get_node("BellWest") as Enemy
	var quest := fort.get_node("Rescue")
	var ok := not west.visible and guards.get_child_count()==15
	player.global_position = fort.to_global(Vector3(0,-8,-36))
	var hp := player.health
	for i in 540:
		await get_tree().physics_frame
		if player.health<hp:
			break
	print("Elder attack ",hp," -> ",player.health)
	ok = ok and player.health<hp
	elder._die()
	await get_tree().physics_frame
	ok = ok and quest.done("elder_dead")
	WorldState.set_flag(&"fort_alarm",true)
	await get_tree().physics_frame
	ok = ok and west.visible and west.health>0
	print("FORT COMBAT CHECK ",ok)
	get_tree().quit(0 if ok else 1)
