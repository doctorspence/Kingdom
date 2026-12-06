extends Node
## Tithelands overhaul lights: shots at the shrine / lane mouths, day, dusk, night.
## Args after the name: optional  light:off  (frees OverhaulLights for a before shot).
## Saves user://shots/tl_<label>_<time>.png

const SPOTS := [["spawn", -2.8, 120.4, 0.0], ["shrine", -4.0, 124.0, 70.0], ["ale", -12.0, 105.0, 80.0], ["smithy", 15.0, 103.0, -75.0], ["camp", 30.0, 124.0, -80.0]]
const TIMES := [["day", 0.35], ["dusk", 0.64], ["night", 0.85]]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var off := "light:off" in OS.get_cmdline_user_args()
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	if off and scene.has_node("OverhaulLights"):
		scene.get_node("OverhaulLights").free()
	get_tree().root.add_child(scene)
	if not off and not scene.has_node("OverhaulLights"):
		var n := TitheOverhaulLights.new()
		n.name = "OverhaulLights"
		n.terrain = scene.get_node("Terrain")
		scene.add_child(n)
	await _frames(90)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 600.0
	scene.add_child(cam)
	var dn := get_tree().get_first_node_in_group(&"day_night")
	var hud: Node = scene.get_node_or_null("Hud")
	var tag := "off" if off else "on"
	for t in TIMES:
		dn.call(&"set_time", t[1])
		for s in SPOTS:
			var terrain: ZoneTerrain = scene.get_node("Terrain")
			cam.global_position = Vector3(s[1], terrain.height_at(s[1], s[2]) + 1.9, s[2])
			cam.rotation = Vector3(deg_to_rad(-3.0), deg_to_rad(s[3]), 0)
			for i in 40:
				cam.make_current()
				if hud:
					hud.visible = false
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://shots/tl_%s_%s_%s.png" % [s[0], t[0], tag])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
