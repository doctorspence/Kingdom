extends Node
## The sounds of Highcrown's yards. Work you can hear but never see: the hammer, the saw and the axe stop when anybody
## comes near. Each player's own game plays them, so nothing is sent over the network. All on the Ambience slider.
## [cue, x, height above the ground, z, shortest wait, longest wait, silent within metres of a player]

const SPOTS := [
	[&"yard_hammer", 55.6, 1.0, 71.0, 1.0, 1.5, 15.0],
	[&"yard_saw", -52.0, 1.8, 62.0, 1.3, 2.2, 14.0],
	[&"yard_chop", -89.8, 0.8, 11.4, 3.0, 7.0, 13.0],
	[&"yard_mason", 113.4, 1.2, 0.8, 0.9, 1.6, 14.0],
	[&"yard_creak", 41.0, 6.0, 56.0, 9.0, 22.0, 0.0],
	[&"yard_creak", -33.6, 6.0, 75.6, 10.0, 26.0, 0.0],
	[&"yard_chain", 44.0, 4.5, 7.2, 8.0, 20.0, 0.0],
	[&"yard_dog", 104.0, 0.8, 70.0, 14.0, 40.0, 0.0],
	[&"yard_pot", 26.7, 1.5, -39.7, 5.0, 14.0, 0.0],
	[&"yard_wings", 50.5, 7.0, -95.0, 10.0, 25.0, 0.0],
	[&"crow", 45.6, 5.5, 7.2, 25.0, 60.0, 0.0],
	[&"crow", -93.0, 5.0, -18.6, 20.0, 55.0, 0.0],
]
## Work comes in bouts: this many strokes, then a rest of so many seconds.
const BOUT := Vector2i(6, 16)
const REST := Vector2(5.0, 14.0)

var _wait := PackedFloat32Array()
var _left := PackedInt32Array()


func _ready() -> void:
	for s: Array in SPOTS:
		_wait.append(randf_range(1.0, s[5]))
		_left.append(randi_range(BOUT.x, BOUT.y))


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for i in SPOTS.size():
		_wait[i] -= delta
		if _wait[i] > 0.0:
			continue
		var s: Array = SPOTS[i]
		_wait[i] = randf_range(s[4], s[5])
		var parent := get_parent() as Node3D
		var ground: float = parent.call(&"_h", s[1], s[3])
		var at: Vector3 = parent.global_transform * Vector3(s[1], ground + float(s[2]), s[3])
		if cam.global_position.distance_to(at) > 70.0:
			continue
		if float(s[6]) > 0.0:
			_left[i] -= 1
			if _left[i] <= 0:
				_left[i] = randi_range(BOUT.x, BOUT.y)
				_wait[i] = randf_range(REST.x, REST.y)
			if _anyone_within(at, s[6]):
				_wait[i] = randf_range(6.0, 12.0)   # the work has stopped; it stays stopped a while
				continue
		Audio.sfx(s[0], at)


func _anyone_within(at: Vector3, r: float) -> bool:
	for p in get_tree().get_nodes_in_group(&"player"):
		if (p as Node3D).global_position.distance_to(at) < r:
			return true
	return false
