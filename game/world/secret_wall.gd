class_name SecretWall
extends StaticBody3D
## A cracked section of rock that hides a passage (the Gullet's hidden chest room).
## Interact to push it open; it then stays open (saved with the world).
## Look: a lumpy slab of the same rock as the tunnel around it (same material and weathering as the Gullet's
## walls when it sits inside the Gullet), with only a faint seam: a hairline crack and a slight edge.

@export var wall_id := &"secret_wall"
@export var width := 3.4
@export var wall_height := 3.6

var _mesh: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group(&"interactables")
	_mesh = MeshInstance3D.new()
	_mesh.position.y = wall_height * 0.5
	# The rock-slab look is the Gullet's (look overhaul); other secret walls (Highcrown) keep the classic look.
	var in_gullet: bool = get_parent() != null and get_parent().get_script() == load("res://game/world/gullet.gd")
	if in_gullet:
		_mesh.mesh = _rock_slab()
		add_child(_mesh)
	else:
		_classic_look()
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, wall_height, width)
	_shape.shape = box
	_shape.position.y = wall_height * 0.5
	add_child(_shape)
	WorldState.flag_changed.connect(func(key: StringName, _v: Variant) -> void:
		if key == _flag():
			_show_open(true))
	if is_open():
		_show_open(false)


## The original dark box with a pale crack (kept for secret walls outside the Gullet, e.g. Highcrown).
func _classic_look() -> void:
	var m := BoxMesh.new()
	m.size = Vector3(0.4, wall_height, width)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.14, 0.11)
	mat.roughness = 1.0
	m.material = mat
	_mesh.mesh = m
	add_child(_mesh)
	var crack := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.05, 1.8, 0.06)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.4, 0.34, 0.26)
	cm.material = cmat
	crack.mesh = cm
	crack.position = Vector3(0.22, 1.5, 0.4)
	crack.rotation.x = 0.2
	add_child(crack)


## A grid of points on each long face (the x faces), pushed in and out by noise like the tunnel's rough rock,
## with a thin crack carved along a jagged line. The slab reaches a little past the opening on every side
## (into the rock) so no gap can show; its top stays level with the opening so it sinks out of sight.
func _rock_slab() -> ArrayMesh:
	var gullet := get_parent()
	var mat: Material
	var tinter := false
	if gullet != null and gullet.has_method("_rock_material") and gullet.has_method("_tint_colors"):
		mat = gullet.call("_rock_material")
		tinter = true
	else:
		var base := load("res://levels/common/materials/dark_stone.tres") as StandardMaterial3D
		var m := base.duplicate() as StandardMaterial3D
		m.vertex_color_use_as_albedo = true
		mat = m
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.9
	var fine := FastNoiseLite.new()
	fine.seed = 78
	fine.frequency = 3.2
	# The crack: a jagged line down the face, with two short branches.
	var crack: Array = [Vector2(0.35, 1.9), Vector2(0.22, 1.25), Vector2(0.4, 0.6), Vector2(0.28, 0.0),
			Vector2(0.46, -0.7), Vector2(0.38, -1.3), Vector2(0.5, -2.05)]
	var branches: Array = [[Vector2(0.28, 0.0), Vector2(-0.4, -0.12), Vector2(-0.85, 0.12)],
			[Vector2(0.4, 0.6), Vector2(0.95, 0.72), Vector2(1.25, 0.58)]]
	var half_w := width * 0.5 + 0.1
	var y_top := wall_height * 0.5
	var y_bot := -wall_height * 0.5 - 0.3
	var nz := 28
	var ny := 28
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for face in [1.0, -1.0]:
		var base_i := verts.size()
		var rows: Array = []
		for j in ny + 1:
			var yy := lerpf(y_bot, y_top, float(j) / ny)
			for i in nz + 1:
				var zz := lerpf(-half_w, half_w, float(i) / nz)
				var hgt := _height(noise, fine, face, yy, zz, crack, branches)
				var e := 0.03
				var hy := (_height(noise, fine, face, yy + e, zz, crack, branches) - hgt) / e
				var hz := (_height(noise, fine, face, yy, zz + e, crack, branches) - hgt) / e
				var p := Vector3(face * (0.2 + hgt), yy, zz)
				verts.append(p)
				norms.append(Vector3(face, -hy * face, -hz * face).normalized())
				var seam := _seam(face, yy, zz, crack, branches)
				var shade := 1.0 - 0.2 * seam
				cols.append(Color(shade, shade, shade, 1.0))
		# Triangles, wound so the clockwise side faces out.
		for j in ny:
			for i in nz:
				var a := base_i + j * (nz + 1) + i
				var b := a + 1
				var c := a + nz + 1
				var d := c + 1
				for tri in [[a, b, d], [a, d, c]]:
					var va: Vector3 = verts[tri[0]]
					var vb: Vector3 = verts[tri[1]]
					var vc: Vector3 = verts[tri[2]]
					var cr := (vb - va).cross(vc - va)
					if cr.x * face > 0.0:
						idx.append(tri[0])
						idx.append(tri[2])
						idx.append(tri[1])
					else:
						idx.append(tri[0])
						idx.append(tri[1])
						idx.append(tri[2])
	# Weathering to match the tunnel's own rock (the slab is at this node's position in the Gullet).
	if tinter:
		var world_pts := PackedVector3Array()
		for k in verts.size():
			world_pts.append(position + Vector3(verts[k].x, verts[k].y + wall_height * 0.5, verts[k].z))
		var tint: PackedColorArray = gullet.call("_tint_colors", world_pts, false)
		for k in verts.size():
			cols[k] = Color(tint[k].r * cols[k].r, tint[k].g * cols[k].g, tint[k].b * cols[k].b, 1.0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	return mesh


## Distance (m) from the crack lines in the face's (y, z) plane, as a 0..1 strength.
func _seam(face: float, y: float, z: float, crack: Array, branches: Array) -> float:
	var best := 9.0
	var pt := Vector2(z, y)
	var lines: Array = [crack]
	lines.append_array(branches)
	for line in lines:
		for k in (line as Array).size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(pt, line[k], line[k + 1])
			best = minf(best, pt.distance_to(q))
	return clampf(1.0 - best / 0.07, 0.0, 1.0)


## Surface height (m) pushed out of the face plane: slow lumps, fine grit and the groove of the crack.
func _height(noise: FastNoiseLite, fine: FastNoiseLite, face: float, y: float, z: float, crack: Array,
		branches: Array) -> float:
	var h := noise.get_noise_2d(z * face + 3.0, y) * 0.14 + fine.get_noise_2d(z, y * face) * 0.04
	h -= 0.03 * _seam(face, y, z, crack, branches)
	return h


func _flag() -> StringName:
	return StringName("opened_" + String(wall_id))


func is_open() -> bool:
	return WorldState.get_flag(_flag(), false)


func get_interact_text() -> String:
	return "" if is_open() else "Push the cracked wall"


func interact(_player: Node3D) -> void:
	if is_open():
		return
	WorldState.set_flag(_flag(), true)
	Audio.sfx(&"shield_bash", global_position, -2.0)
	CombatFx.word(global_position + Vector3.UP * 2.0, "The wall gives way")


func _show_open(animate: bool) -> void:
	_shape.set_deferred(&"disabled", true)
	remove_from_group(&"interactables")
	if animate:
		var tween := create_tween()
		tween.tween_property(_mesh, "position:y", -wall_height * 0.5, 1.0).set_trans(Tween.TRANS_SINE)
	else:
		_mesh.position.y = -wall_height * 0.5
