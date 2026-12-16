extends SceneTree
## Pictures of the fur-cloaked White Knight (look "fur" in wk_looks.gd), not a pass/fail check.
## Windowed. Saves user://shots/wkfur_<shot>.png.
##   Godot --path . --resolution 1280x720 --script res://tests/visual_wk_fur.gd

const KNIGHT := "res://assets/characters/white_knight/white_knight.tscn"
const FUR := "res://assets/characters/white_knight/WK_fur.scn"

var knight: Node3D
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
	var shots := ["front", "back", "side_l", "side_r", "walk", "attack", "guard"]
	for s in shots:
		match s:
			"front": _shot(0.0, &"Idle", 0.5)
			"back": _shot(180.0, &"Idle", 0.5)
			"side_l": _shot(90.0, &"Idle", 0.5)
			"side_r": _shot(-90.0, &"Idle", 0.5)
			"walk": _shot(30.0, &"Walk", 0.35)
			"attack": _shot(35.0, &"ual2/Sword_Regular_Combo", 0.7)
			"guard": _shot(-30.0, &"ual2/Idle_Shield", 0.3)
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/wkfur_%s.png" % [out_dir, s])
		print("saved ", s, " (%d draws)" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()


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
	knight = (load(KNIGHT) as PackedScene).instantiate()
	root.add_child(knight)
	knight.call("wear_outfit", load(FUR) as PackedScene)
	sk = knight.find_children("*", "Skeleton3D", true, false)[0]
	ap = knight.find_children("*", "AnimationPlayer", true, false)[0]
	var audio := knight.get_node_or_null("CharacterAudio")
	if audio:
		audio.process_mode = Node.PROCESS_MODE_DISABLED


func _shot(deg: float, anim: StringName, t: float) -> void:
	sk.reset_bone_poses()
	ap.play(anim)
	ap.seek(t, true)
	ap.pause()
	var a := deg_to_rad(deg)
	var at := Vector3(0, 0.95, 0)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 30.0
	cam.position = at + Vector3(sin(a) * 5.6, 0.6, cos(a) * 5.6)
	cam.look_at(at)
