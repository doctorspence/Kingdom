extends Node
## Pictures of the player character (assets/characters/hero/) next to a bandit, close-ups of the hands
## round a weapon, and armor sets on the body. Not a pass/fail check. Run windowed:
##   Godot_console.exe --path . --resolution 1280x720 --script res://tests/run.gd -- visual_hero [shots...]
## Shots: lineup, front, back, side, face, grip, grip_left, armor_<set> (set = chain, plate, leather, wizard),
## armor_<set>_back, motion_<set>. Pictures go to user://shots/hero_<shot>.png

const RIG := "res://assets/characters/mannequin/UAL1_Standard.glb"
const SWORD := "res://assets/equipment/Weapons/Swords/iron_sword.scn"
const SHIELD := "res://assets/equipment/Weapons/Shields/iron_shield.scn"
const SETS := {
	"chain": {"chest": "Chainmail/chainmail_body", "legs": "Chainmail/chainmail_legs", "hands": "Leather/leather_gloves", "feet": "Leather/leather_boots"},
	"plate": {"chest": "Plate/platebody", "legs": "Plate/plate_legs", "hands": "Leather/leather_gloves"},
	"leather": {"chest": "Leather/leather_body", "legs": "Leather/leather_breeches", "feet": "Leather/leather_boots", "hands": "Leather/leather_gloves", "shoulders": "Leather/leather_pauldrons"},
	"leatherhood": {"chest": "Leather/leather_body", "legs": "Leather/leather_breeches", "feet": "Leather/leather_boots", "hands": "Leather/leather_gloves", "head": "Leather/leather_hood", "shoulders": "Leather/leather_pauldrons"},
	"wizard": {"chest": "Wizard/wizard_robe_top", "legs": "Wizard/wizard_robe_bottom", "cloak": "Wizard/wizard_cloak", "head": "Wizard/wizard_hat"},
}

var world: Node3D
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	world = Node3D.new()
	get_tree().root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = load("res://levels/common/overcast_env.tres")
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 200, 0)
	fill.light_energy = 0.6
	world.add_child(fill)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_.mesh = pm
	world.add_child(floor_)
	cam = Camera3D.new()
	cam.fov = 40
	world.add_child(cam)
	cam.current = true
	var shots: Array = OS.get_cmdline_user_args().slice(1)
	if shots.is_empty():
		shots = ["lineup", "front", "back", "side", "face", "grip", "grip_left"]
	for shot: String in shots:
		await _take(shot)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/hero_%s.png" % shot)
		print("saved ", shot)
	get_tree().quit()


func _clear() -> void:
	for c in world.get_children():
		if c is CharacterModel:
			c.queue_free()
	await _frames(2)


func _hero(pos: Vector3, anim: StringName, t: float, armed := true, armor := {}) -> CharacterModel:
	var cm := CharacterModel.new()
	cm.name = "Hero"
	cm.add_child((load(RIG) as PackedScene).instantiate())
	cm.position = pos
	world.add_child(cm)
	cm.set_body(false)
	cm.set_outfit(true, false)
	for slot in armor:
		cm.set_armor(slot, load("res://assets/equipment/Armor/%s.scn" % armor[slot]))
	if armed:
		cm.attach_to_hand((load(SWORD) as PackedScene).instantiate(), "r")
		cm.attach_to_hand((load(SHIELD) as PackedScene).instantiate(), "l")
	cm.play(anim, 0.0)
	await _frames(3)
	cm.seek(t)
	cm.set_speed(0.0)
	return cm


func _take(shot: String) -> void:
	await _clear()
	cam.fov = 40.0
	var at := Vector3(0, 0.95, 0)
	match shot:
		"lineup":
			var bandit: Node3D = (load("res://assets/characters/bandit/bandit.tscn") as PackedScene).instantiate()
			bandit.name = "Bandit"
			bandit.position = Vector3(0.6, 0, 0)
			world.add_child(bandit)
			await _hero(Vector3(-0.6, 0, 0), &"Sword_Idle", 0.5)
			await _frames(3)
			(bandit as CharacterModel).seek(0.5)
			(bandit as CharacterModel).set_speed(0.0)
			cam.look_at_from_position(Vector3(0.4, 1.3, 4.4), Vector3(0, 0.95, 0))
		"front", "back", "side":
			await _hero(Vector3.ZERO, &"Idle", 0.5, false)
			var eye: Vector3 = {"front": Vector3(0.3, 1.2, 3.2), "back": Vector3(-0.3, 1.2, -3.2), "side": Vector3(3.2, 1.2, 0.4)}[shot]
			cam.look_at_from_position(eye, at)
		"skull_front", "skull_side", "head_front", "head_side":
			# the head straight on: "skull" hides the hair and beard to show the bone structure
			var hc := await _hero(Vector3.ZERO, &"Idle", 0.5, false)
			if shot.begins_with("skull"):
				for n in hc.find_children("Outfit_*", "MeshInstance3D", true, false):
					if n.name in ["Outfit_hair", "Outfit_beard", "Outfit_cloak"]:
						n.visible = false
			var sk2: Skeleton3D = hc.find_children("*", "Skeleton3D", true, false)[0]
			var head := sk2.global_transform * sk2.get_bone_global_pose(sk2.find_bone("Head"))
			var hcen := head * Vector3(0.0, 0.12, 0.0)
			var hdir: Vector3 = (head.basis.z if shot.ends_with("front") else head.basis.x).normalized()
			cam.fov = 20.0
			cam.look_at_from_position(hcen + hdir * 1.0, hcen)
		"face":
			await _hero(Vector3.ZERO, &"Idle", 0.5, false)
			cam.look_at_from_position(Vector3(0.25, 1.68, 0.75), Vector3(0, 1.62, 0))
		_ when shot.begins_with("grip"):
			# grip[_l]_<back|palm|thumb>[_attack]: close-up of a hand, from the back of the hand, the
			# palm side, or along the handle from the thumb
			var side := "l" if shot.contains("_l_") else "r"
			var anim := &"Sword_Attack" if shot.ends_with("_attack") else &"Sword_Idle"
			var cm := await _hero(Vector3.ZERO, anim, 0.35 if shot.ends_with("_attack") else 0.5, true)
			if side == "l":
				# the shield hides the hand: show the grip on a second sword instead
				cm.clear_hands()
				cm.attach_to_hand((load(SWORD) as PackedScene).instantiate(), "l")
				await _frames(3)
			var sk: Skeleton3D = cm.find_children("*", "Skeleton3D", true, false)[0]
			if not shot.contains("back"):
				# only the hands, so the camera can look from inside the body
				for n in sk.get_children():
					if n is MeshInstance3D and n.name != "Outfit_hands":
						n.visible = false
			var hand := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_" + side))
			var mirror := -1.0 if side == "r" else 1.0
			var c := hand * Vector3(GripPose.GRIP.x * mirror * 0.5, 0.10, 0.0)
			var palm := (hand.basis.x * mirror).normalized()
			var dir := -palm
			if shot.contains("palm"):
				dir = palm
			elif shot.contains("thumb"):
				dir = hand.basis.z.normalized()
			cam.fov = 18.0
			cam.look_at_from_position(c + (dir + Vector3(0, 0.25, 0)).normalized() * 0.75, c)
		_:
			if shot.begins_with("armor_") or shot.begins_with("motion_"):
				var key := shot.trim_prefix("armor_").trim_prefix("motion_").trim_suffix("_back").trim_suffix("_low")
				var anim := &"Jog_Fwd" if shot.begins_with("motion_") else &"Idle"
				await _hero(Vector3.ZERO, anim, 0.3, shot.begins_with("motion_"), SETS[key])
				var eye := Vector3(-0.3, 1.2, -3.2) if shot.ends_with("_back") else (Vector3(1.6, 0.5, 1.6) if shot.ends_with("_low") else Vector3(1.4, 1.25, 3.0))
				cam.look_at_from_position(eye, at)
	await _frames(6)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
