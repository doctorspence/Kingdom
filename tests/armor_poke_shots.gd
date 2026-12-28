extends Node
## Colour-coded pictures for finding body or clothes that poke through armor: armor white, the body and clothes under it
## magenta, the head and hair green. tools/martial/find_pokes.py reads them and counts small magenta specks on white.
## Run windowed: Godot_console.exe --path . --resolution 512x512 --script res://tests/run.gd -- armor_poke_shots <look> <out folder> <set> [set...]
## A set is item names joined by "+" (item_ is added): plate_legs or leather_body+leather_hood

const SLOTS := {1: "head", 2: "shoulders", 3: "chest", 4: "hands", 5: "legs", 6: "feet", 7: "cloak"}
const POSES := [["Idle", 0.5], ["Walk", 0.3], ["Jog_Fwd", 0.15], ["Jog_Fwd", 0.6], ["Sprint", 0.4], ["Crouch_Fwd", 0.3], ["Sword_Attack", 0.35], ["Sword_Attack", 0.6],
		["ual2/Sword_Regular_A", 0.5], ["ual2/Sword_Heavy_Combo", 0.35], ["Roll", 0.4], ["Jump_Start", 0.6]]
const CELL := 384

var _flat := {}


func _ready() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	add_child(env)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24.0
	for set_: String in args.slice(2):
		var cm := CharacterModel.new()
		cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
		add_child(cm)
		cm.set_body(false)
		cm.set_outfit(true, false, args[0])
		for id in set_.split("+"):
			var item: ItemData = load("res://data/items/armor/item_%s.tres" % id)
			cm.set_armor(SLOTS[item.slot], item.model_scene)
		for piece: String in cm._outfit:
			for n: MeshInstance3D in cm._outfit[piece]:
				_paint(n, Color.GREEN if piece.begins_with("kit_") or piece in ["head", "hair", "beard", "scalp"] else Color.MAGENTA)
		for slot in cm._armor:
			for n: MeshInstance3D in cm._armor[slot]:
				_paint(n, Color.WHITE)
		var sheet := Image.create(CELL * 4, CELL * POSES.size(), false, Image.FORMAT_RGB8)
		for pi in POSES.size():
			var p: Array = POSES[pi]
			cm.hold(false)
			cm.play(StringName(p[0]), 0.0)
			await get_tree().process_frame
			cm.hold(true)
			cm.seek(cm.anim_length(StringName(p[0])) * p[1])
			for i in 4:
				await get_tree().process_frame
			for yi in 4:
				var a := deg_to_rad(25.0 + yi * 90.0)
				cam.look_at_from_position(Vector3(sin(a) * 4.6, 1.25, cos(a) * 4.6), Vector3(0, 0.95, 0))
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				img.resize(CELL, CELL, Image.INTERPOLATE_NEAREST)
				sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(yi * CELL, pi * CELL))
		sheet.save_png("%s/%s.png" % [args[1], set_])
		cm.queue_free()
		await get_tree().process_frame
	get_tree().quit()


## Flat colour, keeping the depth push of tucked.gdshader.
func _paint(n: MeshInstance3D, c: Color) -> void:
	var now := n.material_override
	if now == null:
		now = n.mesh.surface_get_material(0)
	var key := "%s%s" % [c.to_html(), now.get_instance_id() if now is ShaderMaterial else 0]
	if not _flat.has(key):
		if now is ShaderMaterial and (now as ShaderMaterial).shader.code.contains("uniform float depth"):
			var m := now.duplicate() as ShaderMaterial
			m.shader = Shader.new()
			m.shader.code = (now as ShaderMaterial).shader.code.replace("	AO = orm.r;", "	ALBEDO = vec3(0.0); SPECULAR = 0.0; EMISSION = vec3(%f, %f, %f);" % [c.r, c.g, c.b])
			_flat[key] = m
		else:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = c
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_flat[key] = m
	n.material_override = _flat[key]
