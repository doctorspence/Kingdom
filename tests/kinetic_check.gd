extends Node
## Measures every melee swing of the real player: when hips, chest, upper arm, forearm and weapon tip move
## fastest before the blow, and how far the planted feet slide (KineticChain).
##   Godot_console.exe --headless --fixed-fps 360 --path . --script res://tests/run.gd -- kinetic_check [raw] [weapon ids]

const WEAPONS: Array[StringName] = [&"item_steel_sword", &"item_steel_dagger", &"item_steel_mace", &"item_reaver_axe", &"item_boar_spear", &"item_steel_2h_sword", &"item_reaver_greataxe", &"item_wooden_staff"]
const PARTS: Array[String] = ["hips", "chest", "upper", "fore", "tip"]

const WIDE := 2   # pictures to each side a speed is measured over (360 a second)

var player: Player
var skel: Skeleton3D
var rows: Array = []
var failures := 0
var _time := 0.0


func _ready() -> void:
	_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var raw := args.has("raw")
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _seconds(0.3)
	player = get_tree().get_first_node_in_group(&"player") as Player
	skel = player.model._skeleton
	if "kinetic_chain" in player.model:
		player.model.set(&"kinetic_chain", not raw)
	skel.skeleton_updated.connect(_record)
	var list := WEAPONS.duplicate()
	var only: Array = Array(args).filter(func(a: String) -> bool: return a.begins_with("item_"))
	if not only.is_empty():
		list.assign(only)
	for id: StringName in list:
		if ItemDB.get_item(id) == null:
			print("no such item ", id)
			continue
		player.inventory.load_dict({})
		var it := ItemInstance.make(ItemDB.get_item(id), 1, ItemInstance.Rarity.COMMON)
		player.inventory.backpack.add(it)
		player.inventory.equip(it.uid)
		player._refresh_gear()
		player.weapons_out = true
		await _seconds(0.2)
		var n := 0
		for a: AttackData in player.weapon.light_combo + [player.weapon.heavy]:
			n += 1
			if a == null:
				continue
			await _swing(a, "%s %s" % [String(id).trim_prefix("item_"), "heavy" if a == player.weapon.heavy else "light %d" % n])
	print("%s (%d failed)" % ["ALL KINETIC CHECKS PASSED" if failures == 0 else "KINETIC CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _swing(a: AttackData, what: String) -> void:
	player.global_position = Vector3(60, 0.05, 70)
	player.velocity = Vector3.ZERO
	player.stamina = 100.0
	player._set_state(Player.State.MOVE)
	player.model.face_instantly(Vector3.FORWARD)
	player.model.play(player.model.idle_anim, 0.0)
	player.model._combat_body.set(&"force_variant", 0)
	player.reset_physics_interpolation()
	await _seconds(0.25)
	rows.clear()
	player._start_attack(a, Vector3.FORWARD)
	while player.state == Player.State.ATTACK and player._attack.t < a.hit_end + 0.1:
		await get_tree().process_frame
	var r := rows.duplicate()
	player._set_state(Player.State.MOVE)
	var n := r.size()
	# the blow: the tip's fastest moment in or just before the hit window
	var tip: Array[Vector3] = []
	for k in n:
		var p: Dictionary = r[maxi(k - WIDE, 0)]
		var q: Dictionary = r[mini(k + WIDE, n - 1)]
		tip.append((q.tip - p.tip) / maxf(q.time - p.time, 0.001))
	var blow := 0
	for k in n:
		if r[k].t >= a.hit_start - 0.06 and r[k].t <= a.hit_end and (blow == 0 or tip[k].length() > tip[blow].length()):
			blow = k
	# everything is counted along this swing only, not in the wind-up before it
	var way := tip[blow].normalized()
	var arm: Vector3 = r[blow].tip - r[blow].shoulder
	var axis := arm.cross(tip[blow]).normalized()
	var start := blow
	for k in range(blow, 1, -1):
		start = k
		if tip[k].dot(way) < tip[blow].length() * 0.12:
			break
	var span: float = r[blow].time - r[start].time
	var line := ""
	var order: Array[float] = []
	var thrust := KineticChain.THRUSTS.has(a.anim)
	for p: String in PARTS:
		var best := start
		var top := -INF
		for k in range(maxi(1, start - 10), mini(blow + 3, n - 1)):
			var v := tip[k].dot(way)
			if p != "tip":
				var x: Dictionary = r[maxi(k - WIDE, 0)]
				var y: Dictionary = r[mini(k + WIDE, n - 1)]
				var turn := (y[p] as Basis) * (x[p] as Basis).inverse()
				var w := Inertia._turn(turn.get_rotation_quaternion()) / maxf(y.time - x.time, 0.001)
				v = w.dot(Vector3.UP * signf(axis.y) if p in ["hips", "chest"] and absf(axis.y) > 0.35 else axis)
			if v > top:
				top = v
				best = k
		order.append(r[blow].time - r[best].time)
		line += "%s %3.0f ms (%.0f) " % [p, order[-1] * 1000.0, top if p == "tip" else rad_to_deg(top)]
	var slide := 0.0
	var slid := ""
	for f: String in ["lf", "rf"]:
		var from := Vector3.INF
		for k in range(maxi(start - 4, 0), mini(blow + 6, n)):
			if r[k][f + "y"] > 0.012:
				from = Vector3.INF
				continue
			if from == Vector3.INF:
				from = r[k][f]
			var s := Vector2(r[k][f].x - from.x, r[k][f].z - from.z).length()
			if s > slide:
				slide = s
				slid = "%s at t %.2f, %s" % [f, r[k].t, r[k][f + "s"]]
	if OS.get_cmdline_user_args().has("trace"):
		for k in range(0, n, 4):
			print("   %.3f t %.2f body %.2f | L z %.2f y %.3f %s | R z %.2f y %.3f %s" % [r[k].time - r[0].time, r[k].t, r[k].base - r[0].base, r[k].lf.z - r[0].base, r[k].lfy, r[k].lfs, r[k].rf.z - r[0].base, r[k].rfy, r[k].rfs])
	var good := true
	if player.weapon.two_handed:  # both hands hold the shaft: where it goes decides what the forearm does
		order[3] = clampf(order[3], order[4], order[2])
	for k in 4:
		good = good and order[k] >= order[k + 1] - 0.010  # to within half a drawn picture
	_check("%-22s %-24s swing %3.0f ms: %s| hit window %.2f, blow %.2f" % [what, a.anim, span * 1000.0, line, a.hit_start, r[blow].t], good or thrust)
	_check("%-22s feet on the ground slide %.1f cm (%s)" % [what, slide * 100.0, slid], slide < 0.05)
	await _seconds(0.1)


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _record() -> void:
	if player.state != Player.State.ATTACK or Engine.is_in_physics_frame():
		return
	var world := skel.get_global_transform_interpolated()
	var turn := func(b: String) -> Basis: return (world.basis * skel.get_bone_global_pose(skel.find_bone(b)).basis).orthonormalized()
	var at := func(b: String) -> Vector3: return world * skel.get_bone_global_pose(skel.find_bone(b)).origin
	var item := player.model._hand_items.get("r") as Node3D
	var tip: Vector3 = at.call("hand_r")
	if is_instance_valid(item):  # where it is drawn: with the hand of this picture
		tip = world * skel.global_transform.affine_inverse() * item.global_transform * Vector3(0, player._attack._length, 0)
	var row := {"time": _time, "t": player._attack.t, "hips": turn.call("pelvis"), "chest": turn.call("spine_03"), "upper": turn.call("upperarm_r"),
			"fore": turn.call("lowerarm_r"), "tip": tip - world.origin, "shoulder": at.call("upperarm_r") - world.origin, "base": world.origin.z}
	for i in 2:
		var f: Variant = player.model._feet._feet[i]
		var ball: Vector3 = world * skel.get_bone_global_pose(f.bones[2]) * (f.sole[1] as Vector3)
		row["lf" if i == 0 else "rf"] = ball
		row["lfs" if i == 0 else "rfs"] = "%s step %.2f off %.2f short %.2f" % ["held" if f.planted else "free", f.step, f.off.length(), f.short]
		row["lfy" if i == 0 else "rfy"] = ball.y
	rows.append(row)


func _seconds(t: float) -> void:
	await get_tree().create_timer(t).timeout
