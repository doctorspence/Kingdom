extends Node
## Dev helper: where a shield and a sword sit in the hand bones (for idle_flourishes.gd).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var m := CharacterModel.new()
	var body: Node3D = load("res://assets/characters/mannequin/UAL1_Standard.glb").instantiate()
	body.name = "Model"
	m.add_child(body)
	add_child(m)
	await get_tree().process_frame
	var shield: ShieldData = load("res://data/shields/shield_round_wood.tres")
	var sword: WeaponData = load("res://data/weapons/weapon_rusty_sword.tres") if ResourceLoader.exists("res://data/weapons/weapon_rusty_sword.tres") else null
	m.attach_to_hand(shield.visual_scene.instantiate(), "l")
	if sword:
		m.attach_to_hand(sword.visual_scene.instantiate(), "r")
	m.play(&"ual2/Idle_Shield", 0.0)
	for i in 5:
		await get_tree().process_frame
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	for side in ["l", "r"]:
		var hand := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_" + side))
		var holder: Node3D = m._hand_holders.get(side)
		if holder == null:
			continue
		var item: Node3D = m._hand_items[side]
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
			var b := (item.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var c_item := box.get_center()
		var c_hand := hand.affine_inverse() * (item.global_transform * c_item)
		print(side, " item=", item.name, " local box pos=", box.position, " size=", box.size)
		print(side, " center in hand frame=", c_hand)
		for ax in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			print(side, " item axis ", ax, " -> hand ", (hand.basis.inverse() * item.global_transform.basis * ax).normalized())
		var chest := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("spine_03"))
		print(side, " center rel chest (world axes)=", item.global_transform * c_item - chest.origin)
	get_tree().quit()
