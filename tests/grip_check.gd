extends Node
## Checks how closely the player's hands close round a handle: every finger pad and the palm must touch it (no gap over
## 6 mm) without sinking in more than 7 mm.
##   Godot_console --headless --path . --script res://tests/run.gd -- grip_check [look]

const RADIUS := 0.0225   # sword, mace and shield grips are 0.022 to 0.024
const GAP := 0.006
const SINK := 0.007

var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var look: String = args[1] if args.size() > 1 else "martial"
	var cm := CharacterModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(cm)
	cm.set_body(false)
	cm.set_outfit(true, false, look)
	cm.attach_to_hand((load("res://data/weapons/weapon_bronze_sword.tres") as WeaponData).visual_scene.instantiate(), "r")
	cm.attach_to_hand((load("res://data/shields/shield_round_wood.tres") as Resource).visual_scene.instantiate(), "l")
	cm.play(&"Sword_Idle", 0.0)
	for i in 40:
		await get_tree().process_frame
	var sk: Skeleton3D = cm._skeleton
	# the closed hand only exists while the skeleton updates: the plain pose comes back afterwards
	await sk.skeleton_updated
	for side in ["r", "l"]:
		var mirror := -1.0 if side == "r" else 1.0
		var hand := sk.get_bone_global_pose(sk.find_bone("hand_" + side)).affine_inverse()
		var axis := Vector2(GripPose.GRIP.x * mirror, GripPose.GRIP.y)
		var near := {}
		for n: MeshInstance3D in cm._outfit["bare_hands"]:
			var a := n.mesh.surface_get_arrays(0)
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var per := bones.size() / verts.size()
			for i in verts.size():
				var p := Vector3.ZERO
				var top := -1
				var most := 0.0
				for k in per:
					var w := weights[i * per + k]
					if w <= 0.0:
						continue
					var bind := bones[i * per + k]
					var b := n.skin.get_bind_bone(bind)
					if b < 0:
						b = sk.find_bone(n.skin.get_bind_name(bind))
					p += (sk.get_bone_global_pose(b) * n.skin.get_bind_pose(bind) * verts[i]) * w
					if w > most:
						most = w
						top = b
				var name_ := sk.get_bone_name(top)
				if not name_.ends_with("_" + side):
					continue
				var part := name_.trim_suffix("_" + side)
				var q := hand * p
				if absf(q.z) > 0.055:
					continue
				var d := Vector2(q.x, q.y).distance_to(axis) - RADIUS
				near[part] = minf(near.get(part, 1.0), d)
		var line := ""
		for part: String in near:
			line += "%s %.0f  " % [part, near[part] * 1000.0]
		print(side, " mm from the handle: ", line)
		for f in ["index", "middle", "ring", "pinky", "thumb"]:
			var best := 1.0
			var worst := 1.0
			for j in ["_02", "_03"]:
				best = minf(best, near.get(f + j, 1.0))
			_check("%s %s touches (%.1f mm)" % [side, f, best * 1000.0], best < GAP and best > -SINK)
		# the pads at the finger roots are the part of the palm a handle lies on
		var palm: float = near.hand
		for f in ["index", "middle", "ring", "pinky"]:
			palm = minf(palm, near.get(f + "_01", 1.0))
		_check("%s palm touches (%.1f mm)" % [side, palm * 1000.0], palm < GAP and palm > -SINK)
	print("%s: %d problem(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(_failures)


func _check(what: String, ok: bool) -> void:
	if not ok:
		_failures += 1
	print("ok    " if ok else "FAIL  ", what)
