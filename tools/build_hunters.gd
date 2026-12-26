extends SceneTree
## Builds the witch hunters (assets/characters/witch_hunter/): WH_hat.scn, WH_helm.scn, WH_buckler.scn
## and WH_crossbow.scn, from hunter_outfits.gd.
##   Godot_console --headless --path . --script res://tools/build_hunters.gd
## After changing hunter_paint.gd, paint the textures and import them first:
##   ... --script res://tools/build_hunters.gd -- paint
##   Godot_console --headless --path . --import

const Outfits := preload("res://assets/characters/witch_hunter/hunter_outfits.gd")
const Paint := preload("res://assets/characters/witch_hunter/hunter_paint.gd")
const DIR := "res://assets/characters/witch_hunter/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if "paint" in OS.get_cmdline_user_args():
		var named := Array(OS.get_cmdline_user_args())
		named.erase("paint")
		Paint.paint_all(named)
		print("painted; now run --import, then this tool again")
		quit()
		return
	# name what to build to build only that (hat, helm, buckler, crossbow), so they can run side by side
	var only := OS.get_cmdline_user_args()
	var mats := {}
	for n: String in Outfits.MATS:
		var path := DIR + "materials/%s.tres" % n
		if only.is_empty() or "materials" in only:
			ResourceSaver.save(Outfits.make_mat(n), path)
		mats[n] = load(path)
	for what: String in ["hat", "helm", "keeper", "handler", "scholar", "inquisitor", "mother", "finder", "brother", "captive", "finder_hat", "buckler", "crossbow", "clapper"]:
		if not only.is_empty() and not what in only:
			continue
		var root: Node3D
		match what:
			"buckler":
				root = Outfits.buckler(mats)
			"crossbow":
				root = Outfits.crossbow(mats)
			"clapper":
				root = Outfits.clapper(mats)
			_:
				root = Outfits.build(what, mats)
		_save(root)
	quit()


func _save(root: Node3D) -> void:
	root.set_meta("shield_back", -0.31)
	for c in root.get_children():
		c.owner = root
	if root.name == "WH_crossbow":
		var tip := Marker3D.new()
		tip.name = "Tip"
		tip.position = Vector3(0, 0.058, -0.44)
		root.add_child(tip)
		tip.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, DIR + "%s.scn" % root.name, ResourceSaver.FLAG_COMPRESS)
	print("%-12s %6d triangles (%s)" % [root.name, root.get_meta("triangles"), error_string(err)])
	root.free()
