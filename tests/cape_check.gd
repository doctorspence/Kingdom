extends Node
## Checks the swinging cloak (game/characters/cape_sim.gd): it hangs down when standing, trails in a run, never flies
## over the head, stays outside the body, keeps its length, and costs little time.
##   Godot_console --headless --path . --script res://tests/run.gd -- cape_check [show]

const CapeSim := preload("res://game/characters/cape_sim.gd")
## [clip, seconds, forward speed]
const MOVES := [["Idle", 1.5, 0.0], ["Walk", 1.0, 1.6], ["Jog_Fwd", 1.2, 4.5], ["Sprint", 1.2, 7.0], ["gait/Run", 1.2, 6.3], ["gait/Sprint", 1.2, 8.6], ["Idle", 1.0, 0.0], ["Sword_Attack", 1.0, 0.5],
		["Roll", 0.9, 4.5], ["Idle", 0.8, 0.0], ["Crouch_Fwd", 1.0, 1.2], ["Jump_Start", 0.5, 4.0], ["Death01", 2.0, 0.0]]

## How far an inner fold may sink into the body. The shader draws the outer side 35 mm nearer, so shallow folds never show.
## In a hard twist one edge point is caught between the shoulder and the back, and rolled up in a ball the cloak is held to
## the body (cape_sim.gd _tumble): filmed from behind (visual_martial swing), next to nothing shows in either.
const DEEP := {"Sword_Attack": 0.09, "Roll": 0.16}

var _failures := 0


func _ready() -> void:
	var cm := CharacterModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(cm)
	cm.set_body(false)
	cm.set_outfit(true, false, "martial")
	var cape: CapeSim = cm.find_children("*", "Skeleton3D", true, false).filter(func(n): return n is CapeSim)[0]
	var show := OS.get_cmdline_user_args().has("show")
	var body: Skeleton3D = cape._body
	for i in 2:   # the cloak first moves when the body has had its first pose
		await get_tree().process_frame
	for m in MOVES:
		cm.play(StringName(m[0]), 0.15)
		var t := 0.0
		var deepest := 0.0
		var longest := 0.0
		var highest := -9.0
		var frames := 0
		var where := ""
		while t < m[1]:
			await get_tree().process_frame
			var dt := cm.get_process_delta_time()
			t += dt
			frames += 1
			cm.position.z += m[2] * dt
			for i in range(cape._cols * 2, cape._n):
				highest = maxf(highest, cape._x[i].y - (body.global_transform * body.get_bone_global_pose(body.find_bone("Head"))).origin.y)
				longest = maxf(longest, cape._x[i].distance_to(cape._x[i - cape._cols]) / cape._down[i])
			for si in cape._solid.size():
				var s: Array = cape._solid[si]
				var a: Vector3 = cape._last_ends[si][0]
				var ab: Vector3 = cape._last_ends[si][1] - a
				for j in (s[6] as PackedInt32Array).size():
					var p: Vector3 = cape._x[s[6][j]]
					if p.y < cm.position.y + 0.03:
						continue   # squeezed between him and the ground
					var k := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
					var deep: float = lerpf(s[4], s[5], k) + s[7][j] - p.distance_to(a + ab * k)
					if deep > deepest:
						deepest = deep
						where = "%s, point %d,%d" % [CapeSim.SOLIDS[si][0], s[6][j] / cape._cols, s[6][j] % cape._cols]
		print("%-13s %3d frames  into the body %.0f mm  stretch %.2f  over the head %.2f m" % [m[0], frames, deepest * 1000.0, longest, highest])
		_check(deepest < DEEP.get(m[0], 0.04), "%s: the cloak goes %.0f mm into the body (%s)" % [m[0], deepest * 1000.0, where])
		_check(longest < 1.35, "%s: the cloak stretches %.2f times" % [m[0], longest])
		if m[0] in ["Idle", "Walk", "Jog_Fwd", "Sprint", "gait/Run", "gait/Sprint", "Crouch_Fwd"]:
			_check(highest < 0.12, "%s: the cloak flies over the head" % m[0])
		if show and m[0] == "Idle":
			var inv := body.global_transform.affine_inverse()
			for r in cape._rows:
				var line := ""
				for c in [0, 1, 3, 5, 6]:
					var i: int = r * cape._cols + c
					var x: Vector3 = inv * cape._x[i]
					var g: Vector3 = inv * cape._goal[i]
					line += "  (%.2f %.2f %.2f|%+.2f %+.2f %+.2f)" % [cape._rest[i].x, cape._rest[i].y, cape._rest[i].z, x.x - g.x, x.y - g.y, x.z - g.z]
				print(line)
	var t0 := Time.get_ticks_usec()
	for i in 200:
		cape._frame -= 1
		cape._follow()
	var each := (Time.get_ticks_usec() - t0) / 200.0
	print("one frame of cloak: %.2f ms" % (each / 1000.0))
	_check(each < 2500.0, "the cloak takes %.2f ms a frame" % (each / 1000.0))
	print("%s: %d problem(s)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(_failures)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  PROBLEM: ", what)
