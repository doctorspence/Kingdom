extends Node
## Step 1 of the quarry rock's collision (tools/gullet_mouth/quarry_col.py is step 2; run it, it calls this): writes the raw
## collision of the mouth's rock, timber and works and the ground's heights to user://quarry_col/. Needs the argument `rawcol`.

const AREA := Rect2(-173.0, -119.0, 47.0, 58.0)
const STEP := 0.15


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 120:
		await get_tree().physics_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://quarry_col"))
	var out := PackedVector3Array()
	var ground: SculptedTerrain
	for n: String in ["Cliff", "Walls", "Portal", "Works"]:
		var part := scene.find_child(n, true, false)
		ground = part.get(&"terrain")
		for cs: CollisionShape3D in part.find_children("*", "CollisionShape3D", true, false):
			if cs.shape is ConcavePolygonShape3D:
				for v in (cs.shape as ConcavePolygonShape3D).get_faces():
					out.append(cs.global_transform * v)
			elif cs.shape is BoxShape3D:   # (timber and stores: so that no slot stays open between them and the rock)
				var box := BoxMesh.new()
				box.size = (cs.shape as BoxShape3D).size
				for v in box.get_faces():
					out.append(cs.global_transform * v)
			else:
				print("left out: ", cs.shape.get_class(), " in ", n, " at ", cs.global_position)
	var h := PackedFloat32Array()
	for ix in int(AREA.size.x / STEP):
		for iz in int(AREA.size.y / STEP):
			h.append(ground.height_at(AREA.position.x + ix * STEP, AREA.position.y + iz * STEP))
	FileAccess.open("user://quarry_col/faces.bin", FileAccess.WRITE).store_buffer(out.to_byte_array())
	FileAccess.open("user://quarry_col/heights.bin", FileAccess.WRITE).store_buffer(h.to_byte_array())
	print("raw collision: %d triangles, %d heights" % [out.size() / 3, h.size()])
	get_tree().quit()
