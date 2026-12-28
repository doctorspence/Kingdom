extends "res://game/world/castle_dressing.gd"
## The castle's furnisher with only the Great Keep in it (tests/keep_studio.gd).

func scene_key() -> String:
	return ""


func _build() -> void:
	_body = StaticBody3D.new()
	_body.name = "Collision"
	add_child(_body)
	var t0 := Time.get_ticks_msec()
	_keep_dressing()
	_spire_stair_and_towers()
	_k_light_pass()
	_k_flames = []
	_commit()
	print("STUDIO dressing built in %d ms, %d props left out (walk lines)" % [Time.get_ticks_msec() - t0, _skipped])
