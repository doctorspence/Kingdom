extends Node
## Where the left forearm sits against the held shield, in the shield's own space (face = -X), for each
## shield and the clips a shield fighter uses. A forearm point with x < the shield's back, inside its
## outline, is going through it.
##   Godot_console --headless --path . --script res://tests/run.gd -- measure_shield_arm

const CLIPS := [&"Idle", &"Sword_Idle", &"ual2/Idle_Shield", &"Walk", &"Jog_Fwd", &"Sprint", &"Sword_Attack", &"cut/Guard_Shove", &"ual2/Idle_Shield_Break"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for f in ["round_wood", "buckler", "kite", "iron", "bronze", "steel"]:
		var sd: Resource = load("res://data/shields/shield_%s.tres" % f)
		var it: Node3D = sd.visual_scene.instantiate()
		add_child(it)
		var box := AABB()
		for mi: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = it.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			print("  ", f, " ", mi.name, " ", b)
		it.queue_free()
	var cm := CharacterModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	get_tree().root.add_child(cm)
	cm.set_body(false)
	cm.set_outfit(true, false, "vanguard")
	var item: Node3D = load("res://data/shields/shield_round_wood.tres").visual_scene.instantiate()
	cm.attach_to_hand(load("res://data/weapons/weapon_rusty_sword.tres").visual_scene.instantiate(), "r")
	cm.attach_to_hand(item, "l")
	var sk: Skeleton3D = cm.find_children("*", "Skeleton3D", true, false)[0]
	for clip in CLIPS:
		var length := cm.anim_length(clip)
		if length <= 0.0:
			print(clip, " missing")
			continue
		cm.hold(false)
		cm.play(clip, 0.0)
		for i in 3:
			await get_tree().process_frame
		cm.hold(true)
		for k in 4:
			cm.seek(length * (0.1 + 0.25 * k))
			for i in 3:
				await get_tree().process_frame
			var inv := item.global_transform.affine_inverse()
			var e := inv * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("lowerarm_l")).origin)
			var w := inv * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_l")).origin)
			print("%s %.2f elbow %.3v wrist %.3v" % [clip, k * 0.25 + 0.1, e, w])
	get_tree().quit()
