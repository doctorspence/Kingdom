extends SceneTree
## Writes what the Martial's Blender scripts need, as .npy files: the UAL1 skeleton at rest and in a set of
## poses, the mannequin (a source of skin weights), every armor and every weapon and shield in the hand.
##   Godot_console --headless --path . --script res://tools/martial/export_rig.gd -- <out folder>

const RIG := "res://assets/characters/mannequin/UAL1_Standard.glb"
const POSES := [["Idle", 0.5], ["Sword_Idle", 0.5], ["Jog_Fwd", 0.15], ["Jog_Fwd", 0.6], ["Sprint", 0.3], ["Sprint", 0.8], ["Walk", 0.25], ["Walk", 0.75],
	["Sword_Attack", 0.2], ["Sword_Attack", 0.45], ["Sword_Attack", 0.7], ["Crouch_Fwd", 0.3], ["Roll", 0.3], ["Roll", 0.55], ["Sitting_Idle", 0.5],
	["ual2/Idle_Shield", 0.5], ["ual2/Sword_Heavy_Combo", 0.3], ["ual2/Sword_Heavy_Combo", 0.7]]
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_cmdline_user_args()[0] + "/"
	DirAccess.make_dir_recursive_absolute(out)
	var cm := CharacterModel.new()
	cm.add_child((load(RIG) as PackedScene).instantiate())
	root.add_child(cm)
	await process_frame
	var sk: Skeleton3D = cm._skeleton
	var info := {"bones": [], "parents": [], "poses": [], "meshes": {}}
	var rest := PackedFloat32Array()
	for i in sk.get_bone_count():
		info.bones.append(sk.get_bone_name(i))
		info.parents.append(sk.get_bone_parent(i))
		_xf(rest, sk.get_bone_global_rest(i))
	_npy("rest", rest, [sk.get_bone_count(), 3, 4])
	var poses := PackedFloat32Array()
	for p in POSES:
		if not cm.has_anim(StringName(p[0])):
			print("no clip ", p[0])
			continue
		cm.hold(false)
		cm.play(StringName(p[0]), 0.0)
		cm.hold(true)
		cm.seek(cm.anim_length(StringName(p[0])) * p[1])
		await process_frame
		for i in sk.get_bone_count():
			_xf(poses, sk.get_bone_global_pose(i))
		info.poses.append("%s@%.2f" % p)
	_npy("poses", poses, [info.poses.size(), sk.get_bone_count(), 3, 4])
	for m in (load(RIG) as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false):
		_mesh("mannequin_" + String(m.name), m, info, sk)
	for dir in ["Leather", "Chainmail", "Plate", "Mystic", "Wizard"]:
		for f in ResourceLoader.list_directory("res://assets/equipment/Armor/" + dir):
			if f.ends_with(".scn") and not f.ends_with("_f.scn"):
				_scene("armor_" + f.get_basename(), "res://assets/equipment/Armor/%s/%s" % [dir, f], info, sk)
	for f in ["hero_male", "hero_bare", "hero_vanguard"]:
		_scene("old_" + f, "res://assets/characters/hero/%s.scn" % f, info, sk)
	for f in ResourceLoader.list_directory("res://data/items/armor"):
		var it: ItemData = load("res://data/items/armor/" + f)
		info.meshes["item:" + f] = {"slot": it.slot, "scene": it.model_scene.resource_path if it.model_scene else ""}
	for f in ResourceLoader.list_directory("res://data/weapons"):
		var w: WeaponData = load("res://data/weapons/" + f)
		if w.visual_scene:
			_held("weapon_" + f.get_basename().trim_prefix("weapon_"), w.visual_scene, info, w.both_hands_always)
	for f in ResourceLoader.list_directory("res://data/shields"):
		var s: ShieldData = load("res://data/shields/" + f)
		if s.visual_scene:
			_held("shield_" + f.get_basename().trim_prefix("shield_"), s.visual_scene, info, false)
	var j := FileAccess.open(out + "info.json", FileAccess.WRITE)
	j.store_string(JSON.stringify(info))
	print("exported %d meshes, %d poses" % [info.meshes.size(), info.poses.size()])
	quit()


## The item's meshes in the item's own space (grip at the origin, blade up +Y).
func _held(name_: String, ps: PackedScene, info: Dictionary, both: bool) -> void:
	var n := ps.instantiate() as Node3D
	root.add_child(n)
	if preload("res://game/characters/shield_hold.gd").is_shield(n):
		preload("res://game/characters/shield_hold.gd").fit(n)
	var v := PackedFloat32Array()
	var idx := PackedInt32Array()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf: Transform3D = n.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var base := v.size() / 3
			for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
				var q := xf * p
				v.append_array([q.x, q.y, q.z])
			if a[Mesh.ARRAY_INDEX]:
				for i in a[Mesh.ARRAY_INDEX]:
					idx.append(base + i)
			else:
				for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
					idx.append(base + i)
	_npy(name_ + ".v", v, [v.size() / 3, 3])
	_npyi(name_ + ".f", idx, [idx.size() / 3, 3])
	info.meshes[name_] = {"kind": "held", "root": String(n.name), "both": both, "axe": cm_is_axe(n)}
	n.queue_free()


func cm_is_axe(item: Node3D) -> bool:
	return String(item.name).begins_with("BD_axe") or item.name in CharacterModel.AXE_SCENES or item.has_meta(&"axe")


func _scene(name_: String, path: String, info: Dictionary, sk: Skeleton3D) -> void:
	var n: Node = (load(path) as PackedScene).instantiate()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		_mesh(name_ + "." + String(mi.name), mi, info, sk)
	n.free()


func _mesh(name_: String, mi: MeshInstance3D, info: Dictionary, sk: Skeleton3D) -> void:
	var v := PackedFloat32Array()
	var idx := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var base := v.size() / 3
		var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			v.append_array([p.x, p.y, p.z])
		if a[Mesh.ARRAY_INDEX]:
			for i in a[Mesh.ARRAY_INDEX]:
				idx.append(base + i)
		else:
			for i in n:
				idx.append(base + i)
		var per: int = a[Mesh.ARRAY_BONES].size() / n if a[Mesh.ARRAY_BONES] else 0
		for i in n:
			for k in 4:
				var b := -1
				var w := 0.0
				if k < per:
					var bind: int = a[Mesh.ARRAY_BONES][i * per + k]
					w = a[Mesh.ARRAY_WEIGHTS][i * per + k]
					b = mi.skin.get_bind_bone(bind) if mi.skin else bind
					if mi.skin and mi.skin.get_bind_name(bind) != &"":
						b = sk.find_bone(mi.skin.get_bind_name(bind))
				bones.append(b)
				weights.append(w)
	_npy(name_ + ".v", v, [v.size() / 3, 3])
	_npyi(name_ + ".f", idx, [idx.size() / 3, 3])
	_npyi(name_ + ".b", bones, [bones.size() / 4, 4])
	_npy(name_ + ".w", weights, [weights.size() / 4, 4])
	info.meshes[name_] = {"kind": "skinned"}


func _xf(to: PackedFloat32Array, t: Transform3D) -> void:
	for r in 3:
		to.append_array([t.basis.x[r], t.basis.y[r], t.basis.z[r], t.origin[r]])


func _npy(name_: String, data: PackedFloat32Array, shape: Array) -> void:
	_write(name_, "<f4", data.to_byte_array(), shape)


func _npyi(name_: String, data: PackedInt32Array, shape: Array) -> void:
	_write(name_, "<i4", data.to_byte_array(), shape)


func _write(name_: String, descr: String, bytes: PackedByteArray, shape: Array) -> void:
	var dims := ", ".join(shape.map(func(x): return str(int(x)))) + ("," if shape.size() == 1 else "")
	var head := "{'descr': '%s', 'fortran_order': False, 'shape': (%s), }" % [descr, dims]
	while (head.length() + 11) % 64 != 0:
		head += " "
	head += "\n"
	var f := FileAccess.open(out + name_ + ".npy", FileAccess.WRITE)
	f.store_buffer(PackedByteArray([0x93, 0x4E, 0x55, 0x4D, 0x50, 0x59, 1, 0]))
	f.store_16(head.length())
	f.store_string(head)
	f.store_buffer(bytes)
