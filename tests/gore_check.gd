extends Node
## Automated check of blood and dismemberment (game/combat/gore): where swings land, what each
## weapon takes off, that a cut loses nothing of the body, and that a rest puts it back.
##   ... --headless --script res://tests/run.gd -- gore_check

const Parts := preload("res://game/combat/gore/body_parts.gd")
const Cutter := preload("res://game/combat/gore/limb_cutter.gd")
const Trace := preload("res://game/combat/gore/blade_trace.gd")

var player: Player
var failures := 0
var _arena: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_arena = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(_arena)
	get_tree().current_scene = _arena
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	_clear()
	player.global_position = Vector3(0, 0.05, 0)
	CombatFx.gore = 2

	# --- Weapons by name ------------------------------------------------------------
	var E := Trace.Edge
	for w: Array in [["iron_sword.scn", E.BLADE], ["steel_2h_sword.scn", E.GREAT], ["BD_axe.scn", E.BLADE], ["iron_mace.scn", E.BLUNT],
			["iron_dagger.scn", E.KNIFE], ["BD_crossbow.scn", E.NONE], ["BD_harl_pick.scn", E.PIERCE], ["wooden_staff.scn", E.BLUNT], ["", E.NONE]]:
		_check("%s cuts as it should" % w[0], Trace.edge_of(w[0]) == w[1])

	# --- Where swings land, every weapon against three bodies --------------------------
	var tally := {}
	var swings := 0
	var taken := 0
	var mismatches := 0
	var slowest := 0
	for kind: String in ["bandit_sword", "wk_templar", "hound"]:
		for weapon: String in ["iron_sword", "woodcutters_axe", "steel_2h_sword"]:
			_hold(weapon)
			var moves: Array = player.weapon.light_combo.duplicate()
			moves.append(player.weapon.heavy)
			moves.append(player.weapon.move(&"jump_heavy"))
			for far: float in [0.9, 1.5, 2.1]:
				for off: float in [-0.35, 0.0, 0.35]:
					var e := await _add(kind, Vector3(off, 0.02, -far), 180.0)
					for a: AttackData in moves:
						var hit := HitInfo.new()
						var t := Time.get_ticks_usec()
						hit.trace(player.model, a, a.hit_start, e.model)
						slowest = maxi(slowest, Time.get_ticks_usec() - t)
						swings += 1
						tally[hit.part] = tally.get(hit.part, 0) + 1
						var cuts := CombatFx.limbs_taken(e.model, hit)
						var contact := Parts.find(e.model._skeleton, hit.part)
						var expected: bool = contact != null and contact.limb and hit.edge in [Trace.Edge.BLADE, Trace.Edge.GREAT]
						if expected != (not cuts.is_empty()) or (not cuts.is_empty() and cuts[0][0] != hit.part):
							mismatches += 1
						if not cuts.is_empty():
							taken += 1
					_clear()
	print("      landed on: ", tally)
	print("      %d of %d killing swings take something off; slowest trace %.2f ms" % [taken, swings, slowest / 1000.0])
	_check("every swing lands somewhere on the body", not tally.has(&""))
	_check("only contacted limbs come off, on the correct side", taken > 0 and mismatches == 0)
	_check("...and not always the same thing", tally.size() >= 5)

	# --- Cutting every limb off every sort of body ----------------------------------------
	var worst := 0.0
	for kind: String in ["bandit_sword", "marauder", "wk_templar", "wk_recruit", "hc_vigil_knight", "hound"]:
		var e := await _add(kind, Vector3(0, 0.02, -2), 180.0)
		var sk := e.model._skeleton
		for p in Parts.of(sk):
			if not p.limb:
				continue
			var plan: Array = CombatFx.LimbGore.plan(e.model, p.id, 0.5, Vector3.RIGHT, Vector3(0, 0.3, -1).normalized())
			var b := sk.find_bone(p.bone)
			var from := sk.get_bone_global_rest(b).origin
			var to := sk.get_bone_global_rest(sk.find_bone(p.end)).origin
			var job := Cutter.new()
			job.cuts.append({"bone": b, "origin": from.lerp(to, plan[1]), "normal": plan[2], "limit": p.radius * 1.4})
			job.gather(sk)
			var before := 0.0
			for s in job.surfaces:
				var whole := PackedInt32Array(range(s.arrays[Mesh.ARRAY_VERTEX].size()))
				if s.arrays[Mesh.ARRAY_INDEX] != null and s.arrays[Mesh.ARRAY_INDEX].size() > 0:
					whole = s.arrays[Mesh.ARRAY_INDEX]
				before += _area(s.arrays[Mesh.ARRAY_VERTEX], whole)
			var t := Time.get_ticks_usec()
			job.work()
			worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
			var after := 0.0
			var off := 0.0
			for s in job.surfaces:
				after += _area(s.arrays[Mesh.ARRAY_VERTEX], s.body)
				for l in s.limbs:
					off += _area(s.arrays[Mesh.ARRAY_VERTEX], l)
			var piece: Dictionary = job.pieces[0]
			var good: bool = absf(before - after - off) < before * 0.002 and off > before * 0.005 and off < before * 0.45 \
					and not piece.is_empty() and piece.hull.size() >= 6 and job.stumps[0].radius > 0.01
			if not good:
				print("      area %.3f = %.3f + %.3f, face %.3f" % [before, after, off, job.stumps[0].radius])
			_check("%s: the %s comes off cleanly" % [kind, p.id], good)
		_clear()
	print("      slowest cut %.0f ms (on another thread)" % worst)

	# --- A real kill --------------------------------------------------------------------
	_hold("iron_sword")
	var e := await _add("bandit_sword", Vector3(0, 0.02, -1.6), 180.0)
	e.model.sheathe(false)
	var mesh_before := _meshes(e)
	var hit := _hit(e, &"forearm_r", Trace.Edge.BLADE)
	e.receive_hit(hit)
	_check("the blow kills", e.state == Enemy.State.DEAD)
	await _seconds(1.0)
	await _wait_for_pieces(2)
	_check("the sword arm is off", CombatFx.LimbGore.is_severed(e.model) and _meshes(e) != mesh_before)
	_check("...the piece, the sword it held and the shield he dropped are in the world", _bodies() == 3)
	_check("...and the hand's sword is gone from the body", not (e.model._hand_items["r"] as Node3D).visible)
	e.reset_from_rest()
	await _frames(3)
	_check("a rest makes it whole", _meshes(e) == mesh_before and not CombatFx.LimbGore.is_severed(e.model) and _bodies() == 0)
	_check("...sword in hand", (e.model._hand_items["r"] as Node3D).visible)
	_check("...with nothing left on the bones", e.model._skeleton.find_children("*", "Decal", true, false).is_empty())
	_clear()

	# Rest while the cut is still being worked out.
	e = await _add("wk_templar", Vector3(0, 0.02, -1.6), 180.0)
	mesh_before = _meshes(e)
	e.receive_hit(_hit(e, &"head", Trace.Edge.BLADE))
	e.reset_from_rest()
	await _seconds(0.8)
	_check("a rest right after the blow: still whole", _meshes(e) == mesh_before and _bodies() == 0)
	e.receive_hit(_hit(e, &"head", Trace.Edge.BLADE))
	await _seconds(0.8)
	await _wait_for_pieces(1)
	_check("...and killed again, it loses its head", CombatFx.LimbGore.is_severed(e.model) and _pieces() == 1)
	_clear()

	# --- What each weapon may do ----------------------------------------------------------
	e = await _add("bandit_sword", Vector3(0, 0.02, -1.6), 180.0)
	_check("a mace doesn't cut an arm off", CombatFx.limbs_taken(e.model, _hit(e, &"arm_l", Trace.Edge.BLUNT)).is_empty())
	_check("...but breaks a skull", CombatFx.limbs_taken(e.model, _hit(e, &"head", Trace.Edge.BLUNT)).size() == 1)
	_check("a dagger doesn't take a leg", CombatFx.limbs_taken(e.model, _hit(e, &"thigh_l", Trace.Edge.KNIFE)).is_empty())
	_check("an arrow takes nothing", CombatFx.limbs_taken(e.model, _hit(e, &"head", Trace.Edge.PIERCE)).is_empty())
	var nowhere := HitInfo.new()
	_check("a spell takes nothing", CombatFx.limbs_taken(e.model, nowhere).is_empty())
	var sent := HitInfo.from_dict(_hit(e, &"shin_l", Trace.Edge.GREAT).to_dict())
	_check("a friend's hit arrives with its place and edge", sent.part == &"shin_l" and sent.edge == Trace.Edge.GREAT and sent.point.is_finite())
	CombatFx.gore = 1
	e.receive_hit(_hit(e, &"head", Trace.Edge.BLADE))
	await _seconds(0.6)
	_check("gore Low: no dismemberment", e.state == Enemy.State.DEAD and not CombatFx.LimbGore.is_severed(e.model))
	_clear()
	CombatFx.gore = 0
	CombatFx.gore_fx.clear()
	e = await _add("bandit_sword", Vector3(0, 0.02, -1.6), 180.0)
	e.receive_hit(_hit(e, &"head", Trace.Edge.BLADE))
	await _seconds(0.6)
	_check("gore Off: no blood at all", not CombatFx.LimbGore.is_severed(e.model) and CombatFx.gore_fx._splats.is_empty())
	CombatFx.gore = 2
	print("gore_check: %s" % ("ALL OK" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(mini(failures, 1))


func _hit(e: Enemy, part: StringName, edge: int) -> HitInfo:
	var hit := HitInfo.new()
	hit.damage = 99999.0
	hit.attacker = player
	hit.origin = player.global_position
	var seg := Parts.segment(e.model._skeleton, Parts.find(e.model._skeleton, part))
	hit.part = part
	hit.along = 0.5
	hit.point = seg[0].lerp(seg[1], 0.5)
	hit.dir = Vector3(0.9, 0.1, -0.4).normalized()
	hit.blade = Vector3(0.3, 0.0, -0.95).normalized()
	hit.edge = edge
	return hit


func _meshes(e: Enemy) -> Array:
	var out := []
	for n in e.model._skeleton.get_children():
		if n is MeshInstance3D:
			out.append((n as MeshInstance3D).mesh)
	return out


# Fixed FPS can advance simulation time faster than the worker finishes a mesh.
func _wait_for_pieces(count: int) -> void:
	var deadline := Time.get_ticks_msec() + 2500
	while _bodies() < count and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _bodies() -> int:
	return CombatFx.world().get_children().filter(func(n: Node) -> bool: return n is RigidBody3D and not n.is_queued_for_deletion()).size()


## Limbs on the ground (not the weapons a dead man drops).
func _pieces() -> int:
	return CombatFx.world().get_children().filter(func(n: Node) -> bool: return n is RigidBody3D and not n.is_queued_for_deletion() and n.get(&"land_cue") != &"clang_block").size()


static func _area(v: PackedVector3Array, idx: PackedInt32Array) -> float:
	var sum := 0.0
	for i in range(0, idx.size() - 2, 3):
		sum += (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]]).length() * 0.5
	return sum


func _hold(weapon: String) -> void:
	player.weapon = load("res://data/weapons/weapon_%s.tres" % weapon)
	player.model.clear_hands()
	player.model.attach_to_hand(player.weapon.visual_scene.instantiate(), "r")
	player.model.face_instantly(Vector3(0, 0, -1))


func _add(kind: String, at: Vector3, yaw_deg: float) -> Enemy:
	var e := (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
	e.position = at
	e.rotation_degrees.y = yaw_deg
	_arena.add_child(e, true)
	await _frames(2)
	return e


func _clear() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.remove_from_group(&"enemies")
		e.queue_free()
	for n in CombatFx.world().get_children():
		if n is RigidBody3D:
			n.queue_free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _check(label: String, ok: bool) -> void:
	print("%s %s" % ["ok   " if ok else "FAIL ", label])
	if not ok:
		failures += 1
