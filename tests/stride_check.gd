extends Node
## Measures how fast each looping run animation's planted foot moves backwards
## (= the ground speed at which the feet don't slide), so the numbers in
## CharacterModel (walk/run/sprint_anim_speed) can be checked against the animation.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- stride_check


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# The player's model, built the way player.tscn builds it ("Visual" + the mannequin).
	var model := CharacterModel.new()
	model.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(model)
	model.set_physics_process(false)
	await get_tree().process_frame
	var anim: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var skel: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var cm := model as CharacterModel
	for pair in [[CharacterModel.ANIM_WALK, cm.walk_anim_speed], [CharacterModel.ANIM_RUN, cm.run_anim_speed],
			[CharacterModel.ANIM_SPRINT, cm.sprint_anim_speed]]:
		var anim_name: StringName = pair[0]
		var a := anim.get_animation(anim_name)
		anim.play(anim_name)
		anim.speed_scale = 0.0
		var speeds: Array[float] = []
		for foot in ["foot_l", "foot_r"]:
			var bone := skel.find_bone(foot)
			var samples: Array[Vector3] = []
			var steps := 120
			for i in steps + 1:
				anim.seek(a.length * i / steps, true)
				skel.force_update_all_bone_transforms()
				samples.append(skel.global_transform * skel.get_bone_global_pose(bone).origin)
			var low := INF
			for s in samples:
				low = minf(low, s.y)
			# Planted = within 5 cm of the lowest point and moving backwards.
			# Take the median backward speed (heel-to-toe roll makes the ends noisy).
			var dt := a.length / steps
			var planted: Array[float] = []
			for i in steps:
				var v := -(samples[i + 1] - samples[i]).dot(model.forward()) / dt
				if samples[i].y < low + 0.05 and samples[i + 1].y < low + 0.05 and v > 0.0:
					planted.append(v)
			var lo := INF
			var hi := -INF
			for s in samples:
				var f := s.dot(model.forward())
				lo = minf(lo, f)
				hi = maxf(hi, f)
			print("  %s %s: foot swings %.2f m front-to-back, planted %d of %d samples" % [anim_name, foot, hi - lo, planted.size(), steps])
			planted.sort()
			if not planted.is_empty():
				speeds.append(planted[planted.size() / 2])
		var measured := (speeds[0] + speeds[1]) * 0.5 if speeds.size() == 2 else NAN
		print("%-10s length %.2fs  planted-foot speed %.2f m/s (CharacterModel says %.2f)" % [anim_name, a.length, measured, pair[1]])
		# Second check: whichever ball-of-foot is lower carries the body. Average its
		# backward speed over the whole cycle = ground covered per second.
		var balls := []
		for b in ["ball_l", "ball_r", "foot_l", "foot_r"]:
			if skel.find_bone(b) >= 0:
				balls.append(skel.find_bone(b))
		if balls.size() >= 2:
			var bl: int = balls[0]
			var br: int = balls[1]
			var n := 240
			var dt2 := a.length / n
			var covered := 0.0
			var prev_l := Vector3.ZERO
			var prev_r := Vector3.ZERO
			for i in n + 1:
				anim.seek(a.length * i / n, true)
				skel.force_update_all_bone_transforms()
				var pl := skel.global_transform * skel.get_bone_global_pose(bl).origin
				var pr := skel.global_transform * skel.get_bone_global_pose(br).origin
				if i > 0:
					var low_prev := prev_l if prev_l.y < prev_r.y else prev_r
					var low_now := pl if prev_l.y < prev_r.y else pr
					covered += -(low_now - low_prev).dot(model.forward())
				prev_l = pl
				prev_r = pr
			print("%-10s lower-foot ground speed %.2f m/s (bones %s)" % [anim_name, covered / a.length, skel.get_bone_name(bl)])
			# Third check: the ball of the foot while it is truly on the floor (within 2 cm of its lowest).
			for tol in [0.01, 0.02, 0.04]:
				var ys: Array[float] = []
				var fs: Array[float] = []
				for i in n + 1:
					anim.seek(a.length * i / n, true)
					skel.force_update_all_bone_transforms()
					var p := skel.global_transform * skel.get_bone_global_pose(bl).origin
					ys.append(p.y)
					fs.append(p.dot(model.forward()))
				var low2 := INF
				for y in ys:
					low2 = minf(low2, y)
				var vs: Array[float] = []
				for i in n:
					if ys[i] < low2 + tol and ys[i + 1] < low2 + tol:
						vs.append(-(fs[i + 1] - fs[i]) / dt2)
				vs.sort()
				var mean := 0.0
				for v in vs:
					mean += v
				mean /= maxf(1.0, vs.size())
				print("    ball within %.0f cm: %d/%d samples, median %.2f mean %.2f m/s" % [tol * 100.0, vs.size(), n, vs[vs.size() / 2] if vs.size() else NAN, mean])
			if OS.get_cmdline_user_args().has("profile"):
				for i in range(0, n + 1, 8):
					anim.seek(a.length * i / n, true)
					skel.force_update_all_bone_transforms()
					var pl := skel.global_transform * skel.get_bone_global_pose(bl).origin
					var pr := skel.global_transform * skel.get_bone_global_pose(br).origin
					var hip := skel.global_transform * skel.get_bone_global_pose(0).origin
					print("    t=%.3f  L y=%.3f f=%+.3f   R y=%.3f f=%+.3f   root y=%.3f" % [a.length * i / n, pl.y, pl.dot(model.forward()), pr.y, pr.dot(model.forward()), hip.y])
	get_tree().quit()
