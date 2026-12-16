extends SceneTree
## Builds the White Knights' other looks (assets/characters/white_knight/wk_looks.gd): their
## materials, one WK_<look>.scn each, and the red shield. Run tools/wk_look_textures.gd and an
## --import first, so the textures exist. Name looks after "--" to build only those.
##   Godot_console --headless --path . --script res://tools/build_wk_looks.gd

const WK := preload("res://assets/characters/white_knight/white_knight.gd")
const Looks := preload("res://assets/characters/white_knight/wk_looks.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for n: String in Looks.MATS:
		_keep_mat(n, Looks.make_mat(n))
	var want := OS.get_cmdline_user_args()
	for look: String in Looks.LOOKS:
		if not want.is_empty() and not want.has(look):
			continue
		var root := Looks.build(look)
		print("%s: %d triangles" % [look, root.get_meta("triangles")])
		_pack(root, WK.DIR + root.name + ".scn")
	# the Order's heater painted the other way round: a pale cross on red
	var red := WK.make_mat("wk_cloth")
	red.resource_name = "wkv_red"
	red.albedo_texture = load(WK.TEX + "wkv_views_red.webp")
	_keep_mat("wkv_red", red)
	WK.remap = {"wk_cloth": "wkv_red"}
	var sh := WK.shield()
	WK.remap = {}
	sh.name = "WK_heater_shield_red"
	_pack(sh, WK.DIR + "WK_heater_shield_red.scn")
	quit()


func _keep_mat(n: String, m: Material) -> void:
	var err := ResourceSaver.save(m, WK.MAT_DIR + n + ".tres", ResourceSaver.FLAG_CHANGE_PATH)
	if err != OK:
		push_error("material %s: %d" % [n, err])
	WK._mats[n] = m


func _pack(root: Node3D, path: String) -> void:
	for c in root.get_children():
		c.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, path)
	if err != OK:
		push_error("%s: %d" % [path, err])
	root.free()
