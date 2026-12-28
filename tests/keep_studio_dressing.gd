extends "res://game/world/castle_dressing.gd"
## The castle's furnisher with only the Great Keep in it (tests/keep_studio.gd). A room whose script does not work is left empty.

var only := 0   # 1..4: just that floor (faster)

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


func _k_floor(floors: Node3D, i: int, rooms: Array, inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	if only == 0 or only == i + 1:
		super(floors, i, rooms, inner, fy, ceil_y, holes)


func _k_room(path: String, root: Node3D, inner: Rect2, fy: float, ceil_y: float, holes: Array) -> void:
	var s := load(path) as GDScript
	if s == null or not s.can_instantiate():
		print("STUDIO !! %s does not work: that room is left out" % path)
		return
	var t := Time.get_ticks_msec()
	super(path, root, inner, fy, ceil_y, holes)
	print("STUDIO %s built in %d ms" % [path.get_file(), Time.get_ticks_msec() - t])
