extends Node
## Node census of the built Gullet, to prove a code change did not alter what the dungeon builds.
## Instances levels/tithelands/props/gullet.tscn, waits for the build (the rock shell finishes a few
## frames after _ready), then prints one line per node under the Gullet, in tree order:
##   path | class | global position (cm) | mesh surfaces/vertices | light data | collision shape data
## Writes the same text to user://gullet_census.txt (Godot's app_userdata folder) when it ends.
## Seeds the global random generator first, so the placements that use randf() are repeatable.
## Run it twice (before and after a change) and diff the two outputs:
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- gullet_census > census.txt
## Lines starting with "NODE" are the census; the rest is Godot's own chatter and can be ignored.

const WAIT_FRAMES := 30


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(20261204)
	var holder := Node3D.new()
	get_tree().root.add_child(holder)
	var g: Node3D = (load("res://levels/tithelands/props/gullet.tscn") as PackedScene).instantiate()
	holder.add_child(g)
	# Light flicker tweens would make the energies differ run to run: stop them so the base values show.
	for t in get_tree().get_processed_tweens():
		t.kill()
	for i in WAIT_FRAMES:
		await get_tree().process_frame
	var lines: PackedStringArray = []
	_walk(g, g, lines)
	var f := FileAccess.open("user://gullet_census.txt", FileAccess.WRITE)
	for l in lines:
		print(l)
		if f:
			f.store_line(l)
	print("NODE_COUNT %d" % lines.size())
	get_tree().quit(0)


func _walk(root: Node, n: Node, out: PackedStringArray) -> void:
	out.append(_describe(root, n))
	for c in n.get_children():
		_walk(root, c, out)


func _r(v: float) -> String:
	return "%.2f" % (snappedf(v, 0.01) + 0.0)


func _v3(v: Vector3) -> String:
	return "(%s,%s,%s)" % [_r(v.x), _r(v.y), _r(v.z)]


func _describe(root: Node, n: Node) -> String:
	var path := "." if n == root else str(root.get_path_to(n))
	var s := "NODE %s | %s" % [path, n.get_class()]
	if n is Node3D:
		s += " | " + _v3((n as Node3D).global_position)
	var mesh: Mesh = null
	if n is MeshInstance3D:
		mesh = (n as MeshInstance3D).mesh
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
		mesh = (n as MultiMeshInstance3D).multimesh.mesh
		s += " | instances=%d" % (n as MultiMeshInstance3D).multimesh.instance_count
	if mesh:
		var verts := 0
		for i in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(i)
			if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
				verts += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		s += " | mesh %s surfaces=%d verts=%d" % [mesh.get_class(), mesh.get_surface_count(), verts]
	elif n is MeshInstance3D or n is MultiMeshInstance3D:
		s += " | mesh none"
	if n is GeometryInstance3D:
		var gi := n as GeometryInstance3D
		s += " | mat_override=%s cast=%d" % [gi.material_override.get_class() if gi.material_override else "-", gi.cast_shadow]
		var mt: Material = gi.material_override
		if mt == null and n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).mesh.get_surface_count() > 0:
			mt = (n as MeshInstance3D).mesh.surface_get_material(0)
		if mt is BaseMaterial3D:
			s += " albedo=%s emis=%s" % [(mt as BaseMaterial3D).albedo_color.to_html(), (mt as BaseMaterial3D).emission_enabled]
		elif mt is ShaderMaterial:
			s += " shader=%s" % (mt as ShaderMaterial).shader.resource_path.get_file()
	if n is Light3D:
		var l := n as Light3D
		# Lights inside baked props flicker from their own scripts: only the builder's own lights show energy.
		var en := _r(l.light_energy) if n.get_parent() == root else "~"
		s += " | light col=%s energy=%s shadow=%s" % [l.light_color.to_html(), en, l.shadow_enabled]
		if l is OmniLight3D:
			s += " range=%s" % _r((l as OmniLight3D).omni_range)
		elif l is SpotLight3D:
			s += " range=%s angle=%s" % [_r((l as SpotLight3D).spot_range), _r((l as SpotLight3D).spot_angle)]
	if n is CollisionShape3D:
		var sh := (n as CollisionShape3D).shape
		if sh == null:
			s += " | shape none"
		elif sh is BoxShape3D:
			s += " | shape Box %s" % _v3((sh as BoxShape3D).size)
		elif sh is CylinderShape3D:
			s += " | shape Cylinder r=%s h=%s" % [_r((sh as CylinderShape3D).radius), _r((sh as CylinderShape3D).height)]
		elif sh is SphereShape3D:
			s += " | shape Sphere r=%s" % _r((sh as SphereShape3D).radius)
		elif sh is CapsuleShape3D:
			s += " | shape Capsule r=%s h=%s" % [_r((sh as CapsuleShape3D).radius), _r((sh as CapsuleShape3D).height)]
		elif sh is ConcavePolygonShape3D:
			s += " | shape Concave faces=%d" % ((sh as ConcavePolygonShape3D).get_faces().size() / 3)
		else:
			s += " | shape %s" % sh.get_class()
		s += " disabled=%s" % (n as CollisionShape3D).disabled
	if n is GPUParticles3D:
		s += " | particles amount=%d" % (n as GPUParticles3D).amount
	if n is FogVolume:
		s += " | fog shape=%d size=%s" % [(n as FogVolume).shape, _v3((n as FogVolume).size)]
	return s
