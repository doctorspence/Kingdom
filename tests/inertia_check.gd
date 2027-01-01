extends Node
## Checks that no joint jumps when the animation changes (Inertia), in every pair of moves, against how much it moves
## in a normal picture of those moves; that attacks start from a clean pose before they can hit; and resets.
##   Godot_console.exe --headless --fixed-fps 120 --path . --script res://tests/run.gd -- inertia_check [old]

const MOVES: Array[StringName] = [&"Idle", &"Walk", &"Jog_Fwd", &"Sprint", &"Roll", &"Jump_Start", &"ual2/Idle_Shield",
		&"ual2/Sword_Regular_A", &"ual2/Sword_Regular_B", &"ual2/Sword_Regular_C", &"ual2/Sword_Heavy_Combo", &"ual2/Melee_Hook", &"Sword_Attack", &"Punch_Jab"]
const WATCHED: Array[String] = ["pelvis", "spine_01", "spine_03", "Head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_r", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"]

var model: CharacterModel
var skel: Skeleton3D
var layer: Inertia
var failures := 0
var last: Array[Quaternion] = []
var now: Array[Quaternion] = []
var dt := 0.0
var usual := {}   # clip -> how fast each joint turns at most in it by itself (radians a second)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var old := OS.get_cmdline_user_args().has("old")
	model = CharacterModel.new()
	model.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(model)
	model.inertia = not old
	skel = model._skeleton
	layer = model._inertia
	for a: AttackData in _attacks():
		model.learn_swing(a)
	var mod := Probe.new()
	mod.owner_check = self
	skel.add_child(mod)
	skel.move_child(mod, layer.get_index() + 1)  # straight after it, as the other layers get it
	await _wait(0.1)
	for m in MOVES:
		model.play(m, 0.0, 1.0, true)
		layer.reset()
		await get_tree().process_frame
		await get_tree().process_frame
		var most := PackedFloat32Array()
		most.resize(WATCHED.size())
		var t := 0.0
		while t < minf(model.anim_length(m), 1.0) - 0.05:
			await get_tree().process_frame
			t += get_process_delta_time()
			for i in WATCHED.size():
				most[i] = maxf(most[i], last[i].angle_to(now[i]) / dt)
		usual[m] = most
	var worst := 0.0
	var bad := 0
	var pairs := 0
	for a in MOVES:
		for b in MOVES:
			if a == b:
				continue
			model.play(a, 0.0, 1.0, true)
			layer.reset()
			await _wait(0.16 if a != &"Idle" else 0.05)
			model.play(b, 0.1, 1.0, true)
			var jump := 0.0
			var where := ""
			for k in 3:  # the change and the pictures after it
				await get_tree().process_frame
				for i in WATCHED.size():
					var speed := last[i].angle_to(now[i]) / dt
					var allowed := maxf(maxf(usual[a][i], usual[b][i]) * 1.15, 6.0)
					# what is left of one pose has to go somewhere in the time before the blow
					if layer._quick > 0.0:
						allowed += layer._off[i_of(i)].length() * 1.9 / layer._quick
					if speed / allowed > jump:
						jump = speed / allowed
						where = "%s %.0f deg/s, allowed %.0f" % [WATCHED[i], rad_to_deg(speed), rad_to_deg(allowed)]
			pairs += 1
			worst = maxf(worst, jump)
			if jump > 1.0:
				bad += 1
				if bad < 12:
					print("  jumps: %s -> %s: %s" % [a, b, where])
	_check("%d changes, worst joint at %.2f of what is normal (%d jump)" % [pairs, worst, bad], bad == 0)
	for a: AttackData in _attacks():
		model.play(&"Sprint", 0.0, 1.0, true)
		layer.reset()
		await _wait(0.2)
		model.play(a.anim, 0.08, a.anim_speed * 1.2, true)
		var left := 0.0
		while model._anim.current_animation_position < a.hit_start and model._anim.current_animation == a.anim:
			left = layer._times[3] - layer._since
			await get_tree().process_frame
		_check("%s: nothing left of the sprint %.3f s before it can hit" % [a.anim, -left], left <= 0.0)
	# a second change before the first has died away
	model.play(&"Sprint", 0.0, 1.0, true)
	await _wait(0.3)
	model.play(&"Idle", 0.2)
	await _wait(0.1)
	model.play(&"Jog_Fwd", 0.2)
	await get_tree().process_frame
	await get_tree().process_frame
	var fast := 0.0
	for i in WATCHED.size():
		fast = maxf(fast, last[i].angle_to(now[i]) / dt)
	_check("two changes on top of each other do not jump (%.0f deg/s)" % rad_to_deg(fast), fast < 14.0)
	# a teleport
	model.play(&"Idle", 0.2)
	await get_tree().process_frame
	model.global_position += Vector3(20, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("a teleport forgets it", layer._since > 1.0)
	# a copy on another machine
	model.mirror(&"Jog_Fwd", 1.0, 501)
	await _wait(0.3)
	model.mirror(&"Idle", 1.0, 502)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("copies of other players melt the same way", layer._since < 0.1)
	print("%s (%d failed)" % ["ALL INERTIA CHECKS PASSED" if failures == 0 else "INERTIA CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func i_of(i: int) -> int:
	return layer._names.find(StringName(WATCHED[i]))


func _attacks() -> Array[AttackData]:
	var out: Array[AttackData] = []
	for f: String in ["weapon_steel_sword", "weapon_reaver_axe", "weapon_boar_spear"]:
		var w := load("res://data/weapons/%s.tres" % f) as WeaponData
		out.append_array(w.light_combo)
		out.append(w.heavy)
	return out


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


class Probe extends SkeletonModifier3D:
	var owner_check: Node
	func _process_modification_with_delta(delta: float) -> void:
		if delta <= 0.0:
			return
		var s := get_skeleton()
		var list: Array[Quaternion] = []
		for n: String in owner_check.WATCHED:
			list.append(s.get_bone_pose_rotation(s.find_bone(n)))
		owner_check.last = owner_check.now if not (owner_check.now as Array).is_empty() else list
		owner_check.now = list
		owner_check.dt = delta
