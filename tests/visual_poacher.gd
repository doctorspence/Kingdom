extends SceneTree
## Pictures of the Poacher bandit (BD_poacher.scn, the P5 pipeline bandit), not a pass/fail check.
## Windowed. Saves user://shots/poacher_<shot>.png and prints skin-vs-skeleton proof.
##   Godot --path . --resolution 1280x720 --script res://tests/visual_poacher.gd

const BANDIT := "res://assets/characters/bandit/bandit.tscn"
const OUTFIT := "res://assets/characters/bandit/BD_poacher.scn"

var bandit: Node3D
var cam: Camera3D
var sk: Skeleton3D
var ap: AnimationPlayer


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := "user://shots"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_stage()
	for i in 6:
		await process_frame
	_skin_proof()
	var shots := [["front", 0.0, &"Idle", 0.5], ["back", 180.0, &"Idle", 0.5], ["side", 90.0, &"Idle", 0.5],
			["walk", 35.0, &"Walk", 0.45], ["jog", -35.0, &"Jog_Fwd", 0.3], ["hit", 40.0, &"Hit_Chest", 0.14],
			["death", 40.0, &"Death01", 2.2]]
	for s in shots:
		_shot(float(s[1]), s[2] as StringName, float(s[3]))
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/poacher_%s.png" % [out_dir, s[0]])
		print("saved ", s[0])
	quit()


func _skin_proof() -> void:
	var outfit: Node = (load(OUTFIT) as PackedScene).instantiate()
	var meshes := outfit.find_children("*", "MeshInstance3D", true, false)
	var rig_names: Array[StringName] = []
	for i in sk.get_bone_count():
		rig_names.append(sk.get_bone_name(i))
	for m in meshes:
		var skin := (m as MeshInstance3D).skin
		var ok := skin != null and skin.get_bind_count() == sk.get_bone_count()
		if ok:
			for i in skin.get_bind_count():
				ok = ok and skin.get_bind_name(i) == rig_names[i]
		print("%s: skin binds %s on the shared skeleton (%d binds, %d bones), %d triangles" % [
			m.name, "MATCH" if ok else "MISMATCH", skin.get_bind_count() if skin else -1,
			sk.get_bone_count(), (m as MeshInstance3D).mesh.surface_get_array_len(0) / 3])
	outfit.free()


func _stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.085, 0.085, 0.085)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.6, 0.57)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, -28, 0)
	key.light_energy = 1.5
	key.light_color = Color(1.0, 0.94, 0.86)
	key.shadow_enabled = true
	root.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-12, 60, 0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.82, 0.88, 1.0)
	root.add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-25, 170, 0)
	rim.light_energy = 0.9
	root.add_child(rim)
	cam = Camera3D.new()
	root.add_child(cam)
	bandit = (load(BANDIT) as PackedScene).instantiate()
	bandit.set("outfit", load(OUTFIT) as PackedScene)
	root.add_child(bandit)
	sk = bandit.find_children("*", "Skeleton3D", true, false)[0]
	ap = bandit.find_children("*", "AnimationPlayer", true, false)[0]
	var audio := bandit.get_node_or_null("CharacterAudio")
	if audio:
		audio.process_mode = Node.PROCESS_MODE_DISABLED


func _shot(deg: float, anim: StringName, t: float) -> void:
	sk.reset_bone_poses()
	if ap.has_animation(anim):
		ap.play(anim)
		ap.seek(t, true)
		ap.pause()
	else:
		print("no animation ", anim)
	var a := deg_to_rad(deg)
	var at := Vector3(0, 0.95, 0)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 30.0
	cam.position = at + Vector3(sin(a) * 5.6, 0.6, cos(a) * 5.6)
	cam.look_at(at)
