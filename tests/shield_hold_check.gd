extends Node
## Checks that every player shield is held clear of the forearm (game/characters/shield_hold.gd), only
## once, and that enemy shields are left alone.
##   Godot_console --headless --path . --script res://tests/run.gd -- shield_hold_check

const Hold := preload("res://game/characters/shield_hold.gd")
## The forearm in the shield's space (tests/measure_shield_arm.gd): [z, outermost x], steel guards on.
const ARM := [[0.0, -0.092], [0.2, -0.122], [0.3, -0.130]]

var _failures := 0


func _ready() -> void:
	for id in ["round_wood", "buckler", "kite", "iron", "bronze", "steel"]:
		var item: Node3D = load("res://data/shields/shield_%s.tres" % id).visual_scene.instantiate()
		add_child(item)
		_check("%s is a player shield" % id, Hold.is_shield(item))
		Hold.fit(item)
		var count := item.get_child_count()
		Hold.fit(item)
		_check("%s is fitted only once" % id, item.get_child_count() == count)
		var tilt := tan(deg_to_rad(Hold.TILT))
		for a in ARM:
			var back: float = Hold.BOARD_BACK - Hold.STAND_OFF - a[0] * tilt
			_check("%s clears the arm at z %.1f (%.3f < %.3f)" % [id, a[0], back, a[1]], back < a[1])
		item.queue_free()
	var seen := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var scene: Variant = load("res://data/enemies/" + f).get("offhand_scene")
		if scene is PackedScene:
			seen += 1
			var item: Node = scene.instantiate()
			if item is Node3D and Hold.is_shield(item):
				_check("%s: enemy off-hand %s is left alone" % [f, item.name], false)
			item.free()
	_check("enemy off-hand items are left alone (%d looked at)" % seen, seen > 0)
	print("%s: %d problem(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(_failures)


func _check(what: String, ok: bool) -> void:
	if not ok:
		_failures += 1
	print("ok    " if ok else "FAIL  ", what)
