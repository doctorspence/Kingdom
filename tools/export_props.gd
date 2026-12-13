extends SceneTree
## Bakes the starting-zone props library (assets/props/, see its MANIFEST.md) to
## assets/props/<folder>/<ID_name>.scn:
##   Godot_console --headless --path . --script res://tools/export_props.gd
## Materials are the outpost kit's (hand-painted), embedded in each scene.
## Optional: name folders after `--` to bake only those (a plain re-bake rewrites every .scn with
## new internal ids, so bake just the folder you changed):  ... --script res://tools/export_props.gd -- farm tools

const Kit := preload("res://assets/outpost/materials/outpost_kit.gd")
const Catalog := preload("res://assets/props/catalog.gd")
const BASE := "res://assets/props/"


func _initialize() -> void:
	_bake.call_deferred()


func _own(n: Node, owner_: Node) -> void:
	for c in n.get_children():
		c.owner = owner_
		_own(c, owner_)


func _save_scene(root: Node, path: String) -> int:
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		return err
	return ResourceSaver.save(ps, path)


func _bake() -> void:
	var only := OS.get_cmdline_user_args()
	var entries: Array = []
	for e in Catalog.entries():
		if only.is_empty() or only.has(e[0]):
			entries.append(e)
	# 1. Build everything once so shared materials exist.
	var built: Array = []
	for e in entries:
		built.append((e[2] as Callable).call())
	# 2. Save each asset.
	var total := 0
	var ok := 0
	for i in entries.size():
		var e: Array = entries[i]
		var node: Node3D = built[i]
		node.name = e[1]
		DirAccess.make_dir_recursive_absolute(BASE + e[0])
		var path := BASE + "%s/%s.scn" % [e[0], e[1]]
		var tris := 0
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			tris += Kit.tris((mi as MeshInstance3D).mesh)
		total += tris
		var size := Vector3.ZERO
		var mesh_node := node.get_node_or_null("Mesh") as MeshInstance3D
		if mesh_node:
			size = mesh_node.mesh.get_aabb().size
		var err := _save_scene(node, path)
		if err == OK:
			ok += 1
		else:
			push_error("%s failed: %d" % [path, err])
		print("%-15s %-40s %6d tris  %5.2f x %5.2f x %5.2f m" % [e[0], e[1], tris, size.x, size.y, size.z])
	print("assets saved: %d / %d, %d triangles total" % [ok, entries.size(), total])
	for n in built:
		(n as Node).free()
	quit()
