extends Node
## A repeatable headless cost sample. Fixed physics ticks, not GPU FPS.
func _ready() -> void:
	run.call_deferred()


func run() -> void:
	var scene := preload("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 60:
		await get_tree().physics_frame
	var p := get_tree().get_first_node_in_group("local_player") as Player
	p.global_position = Vector3(30, 0.03, 30)
	p.reset_physics_interpolation()
	for i in 30:
		await get_tree().physics_frame
	var times := PackedFloat64Array()
	var prev := Time.get_ticks_usec()
	var peak := 0.0
	var stop := 0.0
	var reversed := 0
	for i in 1200:
		var phase := i % 120
		if phase == 0:
			Input.action_press("move_forward")
		if phase == 45:
			Input.action_release("move_forward")
			Input.action_press("move_back")
		if phase == 90:
			Input.action_release("move_back")
			stop = p.global_position.z
		await get_tree().physics_frame
		var now := Time.get_ticks_usec()
		times.append(now - prev)
		prev = now
		if i < 120:
			peak = maxf(peak, absf(p.global_position.x - 30.0))
			if i >= 45 and reversed == 0 and p.velocity.z > p.tuning.run_speed * 0.9:
				reversed = i - 44
			if i == 119:
				print("reversal ticks=", reversed, " sideways m=", peak, " coast m=", p.global_position.z - stop)
	times.sort()
	print("1200 ticks us median=", times[600], " p95=", times[1140])
	get_tree().quit()
