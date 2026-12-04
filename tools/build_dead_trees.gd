extends SceneTree
## Builds three gnarled dead-tree meshes (silhouette pieces for the Tithelands overhaul) into
## levels/tithelands/overhaul/dead_tree_a|b|c.res:
##   Godot_console --headless --path . --script res://tools/build_dead_trees.gd
## A leaning trunk that tapers, a few bare limbs and twigs, a stump flare at the foot. Base at y = 0.

const OUT := "res://levels/tithelands/overhaul/dead_tree_%s.res"

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	for i in 3:
		rng.seed = 5100 + i * 77
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h: float = [4.6, 5.8, 3.8][i]
		var lean := Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.25, 0.25))
		var top := Vector3(0, h, 0) + lean * h * 0.4
		var mid: Vector3 = Vector3(0, h * 0.5, 0) + lean * h * 0.15
		_limb(st, Vector3(0, -0.1, 0), mid, 0.42, 0.26, 7)
		_limb(st, mid, top, 0.26, 0.09, 7)
		# flare of roots at the foot
		for k in 4:
			var a := TAU * k / 4.0 + rng.randf()
			_limb(st, Vector3(cos(a) * 0.15, 0.5, sin(a) * 0.15), Vector3(cos(a) * 0.7, -0.05, sin(a) * 0.7), 0.17, 0.07, 5)
		# limbs: each one starts on the trunk, goes out and up, and forks once or twice
		var limbs: int = [5, 6, 4][i]
		for k in limbs:
			var t := rng.randf_range(0.38, 0.92)
			var base: Vector3 = mid.lerp(top, (t - 0.5) * 2.0) if t > 0.5 else Vector3(0, h * t, 0) + lean * h * t * 0.3
			var a := rng.randf() * TAU
			var dir := Vector3(cos(a), rng.randf_range(0.25, 0.85), sin(a)).normalized()
			_branch(st, base, dir, rng.randf_range(1.2, 2.4) * (1.1 - t * 0.5), 0.12 * (1.2 - t * 0.5), 2)
		st.generate_normals()
		st.index()
		st.set_material(_bark())
		var mesh := st.commit()
		var err := ResourceSaver.save(mesh, OUT % ["abc"[i]])
		print("saved dead tree ", "abc"[i], " ", error_string(err), " ", mesh.get_aabb())
	quit()


func _bark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/bark/color.png")
	m.albedo_color = Color(0.62, 0.58, 0.52)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures_painted/bark/normal.png")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.8, 0.8, 0.8)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _branch(st: SurfaceTool, from: Vector3, dir: Vector3, length: float, r0: float, depth: int) -> void:
	var to := from + dir * length
	var r1 := r0 * 0.5
	_limb(st, from, to, r0, r1, 5)
	if depth > 0:
		for k in 2:
			var d2 := (dir + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.1, 0.6), rng.randf_range(-0.8, 0.8))).normalized()
			_branch(st, from.lerp(to, rng.randf_range(0.5, 0.9)), d2, length * rng.randf_range(0.45, 0.7), r1 * 0.9, depth - 1)


## A tapered tube from `a` to `b` with radii r0 to r1.
func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, sides: int) -> void:
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p00 := a + (u * cos(a0) + v * sin(a0)) * r0
		var p01 := a + (u * cos(a1) + v * sin(a1)) * r0
		var p10 := b + (u * cos(a0) + v * sin(a0)) * r1
		var p11 := b + (u * cos(a1) + v * sin(a1)) * r1
		for p in [p00, p01, p11, p00, p11, p10]:
			st.add_vertex(p)
