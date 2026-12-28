extends Node
## Check: the character-select hero plays its idle flourishes by itself (the signature
## move soon after a character is shown, then others), and every flourish clip builds.
##   Godot_console.exe --path . --script res://tests/run.gd -- menu_idles_check


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var problems := 0
	var menu: Control = load("res://game/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	menu._customize(false)   # with nobody saved the menu opens on the customization screen
	var hero: CharacterPreview = menu._hero
	if not hero.flourishes:
		print("FAIL: flourishes are off in the main menu")
		problems += 1
	var seen := {}
	var t := 0.0
	while t < 14.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if hero._flourish != &"":
			seen[hero._flourish] = true
	print("flourishes seen: ", seen.keys())
	if seen.is_empty():
		print("FAIL: no flourish played in 14 s")
		problems += 1
	for clip: StringName in hero.FLOURISH.CLIPS:
		if not hero.play_flourish(clip):
			print("FAIL: could not play ", clip)
			problems += 1
	print("MENU IDLES CHECK: ", "PASS" if problems == 0 else "FAIL (%d)" % problems)
	get_tree().quit(1 if problems else 0)
