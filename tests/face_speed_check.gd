extends Node
## How long the sculpted head takes to build, part by part (hd_face.gd). A new face must be ready in well under a blink.
##   Godot_console --headless --path . --script res://tests/run.gd -- face_speed_check

const Kit := preload("res://game/characters/faces/face_kit.gd")
const Hd := preload("res://game/characters/faces/hd_face.gd")


func _ready() -> void:
	var t0 := Time.get_ticks_usec()
	Hd.meshes("")
	print("  first face, with loading: %d ms" % ((Time.get_ticks_usec() - t0) / 1000))
	var worst := 0
	for change: Dictionary in [{}, {"shape": 3}, {"shape": 3, "nose": 1}, {"shape": 3, "nose": 1, "hair": 6}, {"shape": 3, "nose": 1, "hair": 13, "beard": 4}, {"shape": 10, "nose": 3, "hair": 16, "beard": 10, "brow": 2}]:
		var c := Kit.default_choice()
		c.merge(change, true)
		t0 = Time.get_ticks_usec()
		var m: Dictionary = Hd.meshes(Kit.encode(c))
		var one := (Time.get_ticks_usec() - t0) / 1000
		t0 = Time.get_ticks_usec()
		Hd.make_helm(m.helm)
		print("  %s: %d ms, helmet version %d ms" % [change, one, (Time.get_ticks_usec() - t0) / 1000])
		worst = maxi(worst, one)
	print("%s slowest face %d ms" % ["  ok  " if worst < 200 else "  FAIL", worst])
	get_tree().quit()
