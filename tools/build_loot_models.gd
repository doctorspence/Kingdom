extends "res://tools/render_extra_icons.gd"
## Saves the stand-in 3D models behind the inventory icons (render_extra_icons.gd) as
## scenes, so loot lying on the ground can show them: assets/loot_models/<item id>.scn.
## Items with a real model (the equipment pack's weapons, shields and armor) need none.
## Run after changing a stand-in (from the project folder), then import:
##   Godot_console.exe --headless --path . --script res://tools/build_loot_models.gd

const OUT := "res://assets/loot_models/"
## The two cloth and leather hoods have no armor model in the pack any more, so they
## get a hood built here: id -> [pack material, colour].
const HOODS := {
	"item_leather_hood": ["leather", Color(0.55, 0.4, 0.28)],
}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var rows: Array = []
	for row in LIST:
		rows.append([row[0], row[2], row[3]])
	rows.append(["item_leather_hood", "object", "hood"])  # no icon of its own
	var done := 0
	for row in rows:
		if row[2] == "harls_pick":
			continue  # it is already a real model, the one the player holds
		var built: Node3D
		if HOODS.has(row[0]):
			built = _hood(HOODS[row[0]][0], HOODS[row[0]][1])
		elif row[1] == "armor":
			var parts: PackedStringArray = String(row[2]).split(":")
			built = A.build(parts[0], A.male_profile())
			if built:
				_recolor(built, parts[1])
		else:
			built = _make(row[2])
		if built == null:
			push_error("no model for " + String(row[0]))
			continue
		# only the shapes: worn armor drops its skeleton and lies there as built
		var out := Node3D.new()
		out.name = row[0]
		for m in built.find_children("*", "MeshInstance3D", true, false):
			var copy := MeshInstance3D.new()
			copy.mesh = (m as MeshInstance3D).mesh
			copy.transform = _local_xf(m, built)
			out.add_child(copy)
			copy.owner = out
		var scene := PackedScene.new()
		scene.pack(out)
		var err := ResourceSaver.save(scene, "%s%s.scn" % [OUT, row[0]], ResourceSaver.FLAG_COMPRESS)
		print("%s: %d meshes, %s" % [row[0], out.get_child_count(), error_string(err)])
		done += 1
		out.free()
		built.free()
	print("loot models: ", done)
	quit()


## A hood standing on its collar: a deep cap, a shadowed face opening and a short cape.
func _hood(base: String, color: Color) -> Node3D:
	var m := Mesh2.new()
	var cloth := _tint(base, color)
	var inside := _plain(Color(0.04, 0.03, 0.025), 0.0, 1.0)
	m.lathe(cloth, Transform3D.IDENTITY, [[0.23, 0.0], [0.19, 0.04], [0.11, 0.08], [0.12, 0.14], [0.125, 0.19], [0.1, 0.25], [0.05, 0.29], [0.0, 0.3]], 22, true, false)
	m.lathe(inside, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.17, 0.112)), [[0.075, 0.0], [0.06, 0.012], [0.0, 0.018]], 16, true, false)
	_torus(m, cloth, Vector3(0, 0.17, 0.118), 0.078, 0.014, 22, 1.0, Basis(Vector3.RIGHT, PI * 0.5))
	return _node("hood", m)
