extends Node
## Checks that wrists stay straight and held things stay out of the body, in every clip that is played with something in the hand.
## The hands of the game's bodies have no bending wrist: the hand always follows on from the forearm (game/characters/straight_wrist.gd).
##   Godot_console --headless --fixed-fps 60 --path . --script res://tests/run.gd -- wrist_check [group ...] [table]
## KINGDOM_OLD_WRISTS=1 leaves the wrists as the clips have them, to compare.
## Groups: swords, long, bows, shields, knights, bandits, others (all when left out). "table" prints every clip, not only the bad ones.
## To look into one case: id=<weapon, shield or enemy>, clip=<part of a clip's name>, and "trace" for a line per frame.

const MAX_BEND := 12.0     # degrees between the forearm and the hand
const MAX_TWIST := 72.0    # degrees the hand is rolled on the end of the forearm (there is no twist bone to spread it over)
const MAX_SINK := 0.02     # metres a weapon may be inside the body ...
const MAX_SUNK := 0.03     # ... in this share of the clip's frames
const MAX_SNAP := 30.0     # degrees a weapon may turn in one frame at 60 a second on top of what its clip turns it (which can be 60)
const MAX_CROSS := 0.03    # share of the clip's frames a weapon may go through the shield in the other hand
const MAX_OFF := 0.03      # metres the left hand may be off a haft it holds

const STAND := ["Idle", "Sword_Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Jump_Start", "Jump", "Jump_Land", "ual2/Idle_Shield",
	"ual2/Sword_Block", "cut/Guard_Shove", "Hit_Chest"]
const SWINGS := ["ual2/Sword_Regular_A+ual2/Sword_Regular_A_Rec", "ual2/Sword_Regular_B+ual2/Sword_Regular_B_Rec", "ual2/Sword_Regular_C", "ual2/Sword_Heavy_Combo",
	"ual2/Sword_Dash", "Sword_Attack", "ual2/Melee_Hook+ual2/Melee_Hook_Rec", "cut/Jump_Slam", "cut/Jump_Chop", "cut/Sprint_Spin", "cut/High_Cut"]
const ENEMY_SWINGS := ["Sword_Attack", "ual2/Sword_Regular_A+ual2/Sword_Regular_A_Rec", "ual2/Sword_Regular_B+ual2/Sword_Regular_B_Rec", "ual2/Sword_Regular_Combo", "ual2/Sword_Heavy_Combo",
	"ual2/Shield_OneShot", "Spell_Simple_Shoot"]
const PLAYER_GROUPS := {
	"swords": ["rusty_sword", "steel_sword", "unsworn_longsword", "steel_dagger", "steel_mace", "reaver_axe", "harls_pick", "blackthorn_rod"],
	"long": ["steel_2h_sword", "unsworn_greatsword", "executioners_axe", "reaver_maul", "knotted_staff", "mystic_staff", "odo_gatebar", "lantern_staff"],
	"bows": ["steel_bow", "hartshorn_longbow", "hartshorn_spear", "boar_spear"],
	"shields": ["round_wood", "kite", "steel", "buckler", "unsworn"],
}
const ENEMY_GROUPS := {
	"knights": ["wk_templar", "wk_sergeant", "wk_executioner", "wk_cleanser", "wk_crossbowman", "wk_inquisitor", "zealot", "hc_vigil_knight"],
	"bandits": ["bandit_sword", "bandit_pick", "bandit_captain", "bandit_archer", "marauder", "harl", "hobb", "headsman"],
	"others": ["wh_hunter", "wh_templar", "wh_witchfinder", "mire_witch", "drowned", "da_shaman", "da_berserker", "vale_brother", "acolyte", "tallow", "watcher"],
}

var _failures := 0
var _table := false
var _trace := false
var _clips := PackedStringArray()
var cm: CharacterModel
var sk: Skeleton3D
var _b := {}
var _seen := {}
var _on := false
var _worst_all := {"bend": 0.0, "twist": 0.0, "sink": 0.0, "snap": 0.0}
var _frames_all := 0
var _bent_frames := 0
var _sunk_frames := 0
var _cross_frames := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	_table = "table" in args
	_trace = "trace" in args
	for a in args:
		if a.begins_with("clip="):
			_clips = a.trim_prefix("clip=").split(",")
	var groups: Array = Array(args).filter(func(a): return PLAYER_GROUPS.has(a) or ENEMY_GROUPS.has(a))
	if groups.is_empty():
		groups = PLAYER_GROUPS.keys() + ENEMY_GROUPS.keys()
	for g: String in groups:
		for id: String in PLAYER_GROUPS.get(g, []).filter(_wanted):
			_player(id, g == "shields")
			await _run(id, STAND + (SWINGS if g != "bows" else ["Spell_Simple_Shoot", "Punch_Jab", "Punch_Cross", "ual2/Sword_Regular_A", "ual2/Sword_Dash"]))
			if id.ends_with("staff"):
				await _run(id, ["Spell_Simple_Shoot", "cut/Arcane_Surge"])
			cm.free()
		for id: String in ENEMY_GROUPS.get(g, []).filter(_wanted):
			if await _enemy(id):
				await _run(id, STAND + ENEMY_SWINGS)
				cm.free()
	if _frames_all == 0:   # nothing was measured: a broken script, or a name that is not in any group
		_failures += 1
	print("frames %d, bent wrists in %.1f%%, weapon in the body in %.1f%%, through the shield in %.1f%%; worst bend %.0f, twist %.0f, sink %.3f, snap %.0f" % [_frames_all,
			100.0 * _bent_frames / maxi(_frames_all, 1), 100.0 * _sunk_frames / maxi(_frames_all, 1), 100.0 * _cross_frames / maxi(_frames_all, 1), _worst_all.bend, _worst_all.twist, _worst_all.sink, _worst_all.snap])
	print("wrist_check: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(mini(_failures, 1))


## "half=1" or "half=2": every other one of a group, so two runs can share it.
func _wanted(id: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("id=") and not id in a.trim_prefix("id=").split(","):
			return false
		if a.begins_with("half="):
			for g: Array in PLAYER_GROUPS.values() + ENEMY_GROUPS.values():
				if id in g:
					return g.find(id) % 2 == int(a.trim_prefix("half=")) - 1
	return true


func _player(id: String, shield: bool) -> void:
	cm = CharacterModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	cm.combat_life = true
	add_child(cm)
	var w := load("res://data/weapons/weapon_%s.tres" % ("steel_sword" if shield else id)) as WeaponData
	cm.both_hands = w.both_hands_always
	cm.hands_choke = w.hands_choke
	cm.hands_apart = w.hands_apart
	cm.attach_to_hand(w.visual_scene.instantiate(), "r")
	if shield:
		cm.attach_to_hand(load("res://data/shields/shield_%s.tres" % id).visual_scene.instantiate(), "l")
	cm.guard_style = &"" if shield else _guard_style(w)
	_take_bones()


## As in player.gd.
func _guard_style(weapon: WeaponData) -> StringName:
	var id := String(weapon.id)
	if weapon.light_combo.size() > 0 and weapon.light_combo[0].projectile_speed > 0.0 and id.ends_with("bow"):
		return &"bow"
	if id.ends_with("staff") or id.ends_with("spear"):
		return &"staff"
	if id.ends_with("dagger") or id.ends_with("knife"):
		return &"dagger"
	return &"two_hand" if weapon.two_handed else &"one_hand"


## The model out of an enemy's scene, dressed and armed as its data says.
func _enemy(id: String) -> bool:
	var e: Node = (load("res://game/enemies/%s.tscn" % id) as PackedScene).instantiate()
	var data: EnemyData = e.get("data")
	for c in e.find_children("*", "", true, false):
		if c is CharacterModel:
			cm = c
	if cm == null or data == null:
		print("skip ", id)
		e.free()
		return false
	cm.get_parent().remove_child(cm)
	cm.owner = null
	add_child(cm)
	cm.transform = Transform3D(Basis.from_scale(cm.scale), Vector3.ZERO)
	var off := data.offhand_scene.resource_path.get_file().to_lower() if data.offhand_scene else ""
	var held := data.weapon_scene.resource_path.get_file().to_lower() if data.weapon_scene else ""
	cm.hold_for(data.weapon_scene, data.offhand_scene != null)
	if data.weapon_scene:
		cm.attach_to_hand(data.weapon_scene.instantiate(), "r")
	if data.offhand_scene:
		cm.attach_to_hand(data.offhand_scene.instantiate(), "l")
	if e is Watcher:
		cm.attach_to_hand(Watcher.KNIFE.instantiate(), "l")
	cm.guard_style = &"" if "shield" in off else (&"dagger" if "dagger" in held else (&"staff" if off == "" and ("staff" in held or "spear" in held) else (
			&"two_hand" if off == "" and ("2h" in held or "greatsword" in held or "headsman_axe" in held) else &"one_hand")))
	e.free()
	_take_bones()
	return true


func _take_bones() -> void:
	sk = cm._skeleton
	if OS.get_environment("KINGDOM_OLD_WRISTS") != "" and cm._wrists:
		cm._wrists.active = false
	_b.clear()
	for n in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r",
			"upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]:
		_b[n] = sk.find_bone(n)
	sk.skeleton_updated.connect(_measure)


func _run(id: String, clips: Array) -> void:
	for spec: String in clips:
		if _clips.size() > 0 and not Array(_clips).any(func(c): return c in spec):
			continue
		cm.play(&"Idle", 0.0)
		await _wait(0.2)
		_seen = {"n": 0, "bend_l": 0.0, "bend_r": 0.0, "twist_l": 0.0, "twist_r": 0.0, "bent": 0, "sunk": 0, "sink": 0.0, "where": "", "bend_sum": 0.0, "snap": 0.0, "snap_at": "", "jolt": 0.0, "off": 0.0, "cross": 0}
		_before.clear()
		_on = true
		for clip in spec.split("+"):
			if not cm.has_anim(StringName(clip)):
				continue
			cm.play(StringName(clip), 0.08)
			await _wait(minf(cm.anim_length(StringName(clip)), 2.5))
		_on = false
		var n: int = maxi(_seen.n, 1)
		var bad: bool = maxf(_seen.bend_l, _seen.bend_r) > MAX_BEND or maxf(_seen.twist_l, _seen.twist_r) > MAX_TWIST or float(_seen.sunk) / n > MAX_SUNK \
				or _seen.snap > MAX_SNAP or _seen.off > MAX_OFF or float(_seen.cross) / n > MAX_CROSS
		if bad:
			_failures += 1
		if bad or _table:
			print("%s %-18s %-32s bend l %3.0f r %3.0f mean %3.0f | twist l %4.0f r %4.0f | in the body %3.0f%% deepest %.3f %s | snap %3.0f %s elbow %.2f | off %.3f | through the shield %.0f%%" % ["BAD" if bad else "ok ", id, spec.get_slice("+", 0),
					_seen.bend_l, _seen.bend_r, _seen.bend_sum / n, _seen.twist_l, _seen.twist_r, 100.0 * _seen.sunk / n, _seen.sink, _seen.where, _seen.snap, _seen.snap_at, _seen.jolt, _seen.off, 100.0 * _seen.cross / n])


func _measure() -> void:
	if not _on or not is_instance_valid(cm):
		return
	_seen.n += 1
	_frames_all += 1
	var bent := false
	for side in ["l", "r"]:
		if not cm.is_gripping(side):
			continue
		var fore := sk.get_bone_global_pose(_b["lowerarm_" + side])
		var hand := sk.get_bone_global_pose(_b["hand_" + side])
		var along := (hand.origin - fore.origin).normalized()
		var bend := rad_to_deg(along.angle_to(hand.basis.y.normalized()))
		var z := fore.basis.z - along * fore.basis.z.dot(along)
		var hz := hand.basis.z - along * hand.basis.z.dot(along)
		var twist := rad_to_deg(z.angle_to(hz)) if hz.length() > 0.2 else 0.0
		_seen["bend_" + side] = maxf(_seen["bend_" + side], bend)
		_seen["twist_" + side] = maxf(_seen["twist_" + side], twist)
		_seen.bend_sum += bend * 0.5
		bent = bent or bend > MAX_BEND
		_worst_all.bend = maxf(_worst_all.bend, bend)
		_worst_all.twist = maxf(_worst_all.twist, twist)
	if bent:
		_seen.bent += 1
		_bent_frames += 1
	_moved()
	if _crosses():
		_seen.cross += 1
		_cross_frames += 1
	var s := _sink()
	if s[0] > MAX_SINK:
		_seen.sunk += 1
		_sunk_frames += 1
	if s[0] > _seen.sink:
		_seen.sink = s[0]
		_seen.where = "%s at %.2f s" % [s[1], cm._anim.current_animation_position]
	_worst_all.sink = maxf(_worst_all.sink, s[0])
	if _trace:
		var w = cm._wrists
		print("%-22s %.2f  sink %.3f %-12s turn l %3.0f r %3.0f shift l %.2f r %.2f swing l %4.0f r %4.0f tilt l %3.0f r %3.0f | %s" % [cm._anim.current_animation, cm._anim.current_animation_position, s[0], s[1],
				rad_to_deg(w._turn.l.get_angle()), rad_to_deg(w._turn.r.get_angle()), w._shift.l.length(), w._shift.r.length(),
				rad_to_deg(w._swing.l), rad_to_deg(w._swing.r), rad_to_deg(w.tilt.l), rad_to_deg(w.tilt.r), _step])


var _step := ""
var _before := {}


## How far weapons and elbows went since the last frame, and whether the left hand is where it should be on a shared haft.
func _moved() -> void:
	_step = ""
	for side: String in ["l", "r"]:
		var item: Node3D = cm.in_hand(side)
		var elbow := sk.get_bone_global_pose(_b["lowerarm_" + side]).origin - sk.get_bone_global_pose(_b["upperarm_" + side]).origin
		if _before.has("elbow" + side):
			_seen.jolt = maxf(_seen.jolt, elbow.distance_to(_before["elbow" + side]))
		_before["elbow" + side] = elbow
		if item == null:
			_before.erase(side)
			continue
		var way := (sk.get_bone_global_pose(_b["hand_" + side]) * item.transform).basis.y.normalized()
		if _before.has(side):
			var turned := rad_to_deg(way.angle_to(_before[side]))
			if cm._wrists and _before.has("meant" + side):
				turned -= rad_to_deg((cm._wrists.meant[side] as Vector3).angle_to(_before["meant" + side]))
			_step += "%s step %3.0f " % [side, turned]
			if turned > _seen.snap:
				_seen.snap = turned
				_seen.snap_at = "%s %.2f" % [side, cm._anim.current_animation_position]
				_worst_all.snap = maxf(_worst_all.snap, turned)
		_before[side] = way
		if cm._wrists:
			_before["meant" + side] = cm._wrists.meant[side]
	var haft: Vector2 = cm.off_hand_on_haft()
	if haft.x > 0.999 and cm.in_hand("r"):
		var g := GripPose.GRIP
		var hand := sk.get_bone_global_pose(_b.hand_r)
		var axis := (hand * cm.in_hand("r").transform).basis.y.normalized()
		var p := hand * Vector3(-g.x, g.y, g.z)
		var l := sk.get_bone_global_pose(_b.hand_l) * g
		var off := l.distance_to(Geometry3D.get_closest_point_to_segment(l, p, p - axis * haft.y))
		_seen.off = maxf(_seen.off, off)
		_step += "off %.3f" % off


## Whether the right hand's weapon goes through the board on the left arm.
func _crosses() -> bool:
	var weapon := cm.in_hand("r")
	var shield := cm.in_hand("l")
	if weapon == null or shield == null or not cm.is_shield(shield):
		return false
	var box := cm.box_of(shield)
	var c := box.get_center()
	var to := (sk.get_bone_global_pose(_b.hand_l) * shield.transform).affine_inverse() * sk.get_bone_global_pose(_b.hand_r) * weapon.transform
	var long := cm.box_of(weapon)
	var a := to * Vector3(0, long.position.y, 0)
	var b := to * Vector3(0, long.end.y, 0)
	if signf(a.x - c.x) == signf(b.x - c.x):
		return false
	var p := a.lerp(b, (c.x - a.x) / (b.x - a.x))
	return Vector2((p.y - c.y) / (box.size.y * 0.45), (p.z - c.z) / (box.size.z * 0.45)).length() < 1.0


## How deep the held weapon is in the body, and where: points along its middle line against capsules fitted to the bodies.
func _sink() -> Array:
	var worst := 0.0
	var where := ""
	var scale_ := sk.global_basis.get_scale().x
	for side: String in cm._hand_items:
		var item: Node3D = cm._hand_items[side]
		if not is_instance_valid(item) or not item.get_parent() is BoneAttachment3D:
			continue
		var holder := item.get_parent() as BoneAttachment3D
		if not String(holder.bone_name).begins_with("hand_"):
			continue
		if not item.has_meta(&"pts"):
			item.set_meta(&"pts", _points(item))
		var to := sk.get_bone_global_pose(sk.find_bone(holder.bone_name)) * item.transform
		for part: Array in _parts():
			for p: Vector3 in item.get_meta(&"pts"):
				var q := to * p
				var d: float = part[3] - q.distance_to(Geometry3D.get_closest_point_to_segment(q, part[1], part[2])) * scale_
				if d > worst:
					worst = d
					where = "%s in %s" % [side, part[0]]
	return [worst, where]


func _points(item: Node3D) -> PackedVector3Array:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		var b := (item.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var out := PackedVector3Array()
	var n := String(item.name).to_lower()
	if "shield" in n or "buckler" in n:   # a board: its back, not quite to the rim
		var c := box.get_center()
		for i in 5:
			for j in 5:
				var u := (i - 2) / 2.0 * 0.85
				var v := (j - 2) / 2.0 * 0.85
				if u * u + v * v < 0.9:
					out.append(Vector3(c.x, c.y + u * box.size.y * 0.5, c.z + v * box.size.z * 0.5))
		return out
	if "bow" in n:
		return out
	var y := box.position.y
	while y <= box.end.y:
		if absf(y) > 0.10:
			out.append(Vector3(0, y, 0))
		y += 0.04
	return out


## [name, from, to, radius in metres]: the body without its arms (fitted to the Martial and the White Knight, clothes included).
func _parts() -> Array:
	var side := (sk.get_bone_global_pose(_b.upperarm_l).origin - sk.get_bone_global_pose(_b.upperarm_r).origin).normalized() / sk.global_basis.get_scale().x
	var o := {}
	for n in ["pelvis", "spine_01", "spine_03", "neck_01", "Head", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
		o[n] = sk.get_bone_global_pose(_b[n]).origin
	var up: Vector3 = sk.get_bone_global_pose(_b.Head).basis.y.normalized() / sk.global_basis.get_scale().x
	var out := [["head", o.Head + up * 0.05, o.Head + up * 0.13, 0.105], ["neck", o.neck_01, o.Head, 0.06]]
	for s in [-0.06, 0.06]:
		out.append(["chest", o.spine_01 + side * s, o.spine_03 + side * s + (o.neck_01 - o.spine_03) * 0.4, 0.115])
		out.append(["hips", o.pelvis + side * s, o.spine_01 + side * s, 0.115])
	for s in ["l", "r"]:
		out.append(["thigh", o["thigh_" + s], o["calf_" + s], 0.075])
		out.append(["shin", o["calf_" + s], o["foot_" + s], 0.05])
	return out


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
