extends SceneTree
## Makes assets/characters/mannequin/gait.res, the recorded jog, run and sprint (library "gait"). See README.md here.
##   1. Godot_console.exe --headless --path . --script res://tools/gait/build_gait.gd -- rest F:/x/rest.json
##   2. python tools/gait/fit.py F:/x/cmu F:/x/rest.json F:/x/gait.json
##   3. Godot_console.exe --headless --path . --script res://tools/gait/build_gait.gd -- save F:/x/gait.json

const OUT := "res://assets/characters/mannequin/gait.res"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var body: Node = (load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate()
	var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var anim: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	if args[0] == "rest":
		var rest := {}
		for i in sk.get_bone_count():
			var g := sk.get_bone_global_rest(i)
			var b := g.basis.orthonormalized()
			var par := sk.get_bone_parent(i)
			rest[sk.get_bone_name(i)] = {"parent": sk.get_bone_name(par) if par >= 0 else "", "pos": [g.origin.x, g.origin.y, g.origin.z],
				"rot": [[b.x.x, b.y.x, b.z.x], [b.x.y, b.y.y, b.z.y], [b.x.z, b.y.z, b.z.z]]}
		FileAccess.open(args[1], FileAccess.WRITE).store_string(JSON.stringify(rest))
	else:
		var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
		var lib := AnimationLibrary.new()
		for clip: String in made:
			lib.add_animation(clip, _clip(made[clip], anim.get_animation(&"Jog_Fwd")))
		print("saved: ", error_string(ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)), " ", lib.get_animation_list())
	body.free()
	quit()


## The same tracks as the library's jog, so blending never finds one missing; bones the recording
## doesn't have (fingers) keep the jog's first pose.
func _clip(d: Dictionary, like: Animation) -> Animation:
	var a := Animation.new()
	a.length = d.length
	a.loop_mode = Animation.LOOP_LINEAR
	a.set_meta(&"speed", float(d.speed))    # ground speed (m/s) it was made for
	a.set_meta(&"stride", float(d.stride))  # metres in one stride (both steps)
	a.set_meta(&"down", PackedFloat32Array(d.down))  # left lands, left lifts, right lands, right lifts (0-1)
	for i in like.get_track_count():
		var type := like.track_get_type(i)
		var bone := String(like.track_get_path(i).get_concatenated_subnames())
		var t := a.add_track(type)
		a.track_set_path(t, like.track_get_path(i))
		var keys: Array = []
		if type == Animation.TYPE_POSITION_3D and bone == "pelvis":
			keys = d.pelvis
		elif type == Animation.TYPE_ROTATION_3D and (d.turns as Dictionary).has(bone):
			keys = d.turns[bone]
		if keys.is_empty():
			a.track_insert_key(t, 0.0, like.track_get_key_value(i, 0))
			continue
		for k in keys.size() + 1:  # the last key is the first again: the loop closes
			var v: Array = keys[k % keys.size()]
			var time: float = a.length * k / keys.size()
			if type == Animation.TYPE_POSITION_3D:
				a.position_track_insert_key(t, time, Vector3(v[0], v[1], v[2]))
			else:
				a.rotation_track_insert_key(t, time, Quaternion(v[0], v[1], v[2], v[3]).normalized())
	return a
