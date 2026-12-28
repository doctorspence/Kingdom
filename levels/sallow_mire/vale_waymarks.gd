extends Node3D
## What marks the way out of the Mire to Blackthorn Vale (owner, 2026-12-26: "yes add one"): two old boundary
## stones either side of the east track with a witch hunters' warning post beside them (a lantern, boards nailed
## up, blackthorn hung from the arm), and a plain lantern post leading to it from the cutters' track.
## The lanterns shine through the fog, so the way shows from the war camp. Looks and collision only, built at run time.

@export var terrain: SculptedTerrain

## Lantern posts along the track: [x, z, the way its arm points (degrees, 0 = east)].
const POSTS := [[118.4, 3.4, 170.0], [122.6, -27.0, 200.0]]
## The post at the way out, and the stones: [x, z, yaw, height, lean].
const LAST := [127.5, -44.6, -80.0]
const STONES := [[129.0, -45.4, 12.0, 2.7, 5.0], [128.6, -34.6, -24.0, 2.3, -7.0]]
const FLAME := Color(1.0, 0.62, 0.26)

var _wood: Material = preload("res://levels/common/materials/dark_wood.tres")
var _iron: Material = preload("res://levels/common/materials/iron.tres")
var _stone: Material = preload("res://levels/common/materials/dark_stone.tres")
var _flames: Array[Dictionary] = []
var _t := 0.0


func _ready() -> void:
	if terrain == null:
		return
	for p: Array in POSTS:
		_post(p[0], p[1], p[2], 2.9)
	var last := _post(LAST[0], LAST[1], LAST[2], 3.9)
	_warning(last)
	for s: Array in STONES:
		_boundary_stone(s)


func _at(x: float, z: float) -> Vector3:
	return Vector3(x, terrain.height_at(x, z), z)


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees = rot
	mi.visibility_range_end = 90.0
	parent.add_child(mi)
	return mi


func _solid(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.position = at
	body.add_child(cs)
	parent.add_child(body)


## An oak post with an arm and a lit lantern hanging from it.
func _post(x: float, z: float, yaw: float, h: float) -> Node3D:
	var n := Node3D.new()
	n.position = _at(x, z)
	n.rotation_degrees = Vector3(0.0, yaw, 1.5)
	add_child(n)
	_box(n, Vector3(0, h * 0.5 - 0.4, 0), Vector3(0.17, h + 0.8, 0.17), _wood)
	_box(n, Vector3(0.45, h - 0.18, 0), Vector3(1.15, 0.12, 0.12), _wood)
	_box(n, Vector3(0.3, h - 0.45, 0), Vector3(0.62, 0.08, 0.08), _wood, Vector3(0, 0, 45))
	_solid(n, Vector3(0, h * 0.5, 0), Vector3(0.24, h, 0.24))
	_lantern(n, Vector3(0.88, h - 0.24, 0))
	return n


func _lantern(parent: Node3D, hook: Vector3) -> void:
	_box(parent, hook + Vector3(0, -0.12, 0), Vector3(0.02, 0.24, 0.02), _iron)
	var c := hook + Vector3(0, -0.42, 0)
	_box(parent, c + Vector3(0, 0.18, 0), Vector3(0.26, 0.05, 0.26), _iron)
	_box(parent, c + Vector3(0, -0.18, 0), Vector3(0.26, 0.05, 0.26), _iron)
	for sx: float in [-0.11, 0.11]:
		for sz: float in [-0.11, 0.11]:
			_box(parent, c + Vector3(sx, 0, sz), Vector3(0.025, 0.34, 0.025), _iron)
	var core := StandardMaterial3D.new()
	core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.albedo_color = Color(1.0, 0.78, 0.45)
	core.emission_enabled = true
	core.emission = FLAME
	core.emission_energy_multiplier = 2.5
	core.disable_fog = true
	_box(parent, c, Vector3(0.12, 0.2, 0.12), core)
	# The light in the fog: a soft glow the fog doesn't hide.
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.4, 3.4)
	halo.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.42))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.18, Color(1, 1, 1, 0.13))
	g.add_point(0.5, Color(1, 1, 1, 0.03))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = tex
	m.albedo_color = FLAME
	m.disable_fog = true
	halo.material_override = m
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = c
	halo.visibility_range_end = 75.0
	parent.add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = FLAME
	light.light_energy = 1.6
	light.omni_range = 8.0
	light.position = c
	light.distance_fade_enabled = true
	light.distance_fade_begin = 45.0
	light.distance_fade_length = 15.0
	parent.add_child(light)
	_flames.append({"light": light, "mat": m, "seed": _flames.size() * 7.3})


## The last post's extras: two rough boards nailed across it and a bundle of blackthorn hung from the arm.
func _warning(n: Node3D) -> void:
	_box(n, Vector3(0.02, 2.35, 0.12), Vector3(1.25, 0.3, 0.05), _wood, Vector3(0, 0, 4))
	_box(n, Vector3(-0.05, 1.95, 0.12), Vector3(1.0, 0.26, 0.05), _wood, Vector3(0, 0, -6))
	# Burnt into the boards: the hunters' sign, a stake crossed by a bar.
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = Color(0.03, 0.025, 0.02)
	burnt.roughness = 1.0
	_box(n, Vector3(0.0, 2.15, 0.155), Vector3(0.07, 0.62, 0.012), burnt)
	_box(n, Vector3(0.0, 2.32, 0.156), Vector3(0.4, 0.07, 0.012), burnt)
	var rope := Vector3(0.36, 3.35, 0)
	_box(n, rope, Vector3(0.02, 0.5, 0.02), burnt)
	for i in 9:
		var a := i * 40.0
		_box(n, rope + Vector3(0, -0.5, 0), Vector3(0.022, 0.62, 0.022), _wood, Vector3(26.0 * sin(deg_to_rad(a)), a, 26.0 * cos(deg_to_rad(a))))


## A rough old standing stone: a squared column, narrower and crooked towards the top.
func _boundary_stone(s: Array) -> void:
	var h: float = s[3]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s[0] * 100.0 + s[1])
	var rings: Array = []
	for r in 5:
		var k := r / 4.0
		var ring: Array[Vector3] = []
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			var w := lerpf(0.52, 0.3, k * k) * rng.randf_range(0.88, 1.1)
			ring.append(Vector3(cos(a) * w * 1.15, k * (h + 0.6) - 0.6 + (rng.randf_range(-0.1, 0.12) if r > 0 else 0.0), sin(a) * w * 0.72))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for r in 4:
		for i in 8:
			var j := (i + 1) % 8
			for v: Vector3 in [rings[r][i], rings[r + 1][j], rings[r][j], rings[r][i], rings[r + 1][i], rings[r + 1][j]]:
				st.add_vertex(v)
	var top := Vector3(0.04, h + 0.12, 0.0)
	for i in 8:
		for v: Vector3 in [rings[4][i], top, rings[4][(i + 1) % 8]]:
			st.add_vertex(v)
	st.generate_normals()
	var n := Node3D.new()
	n.position = _at(s[0], s[1])
	n.rotation_degrees = Vector3(0, s[2], s[4])
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _stone
	mi.visibility_range_end = 120.0
	n.add_child(mi)
	_solid(n, Vector3(0, h * 0.5, 0), Vector3(1.0, h, 0.65))


func _process(delta: float) -> void:
	_t += delta
	for f in _flames:
		var k := 1.0 + 0.1 * sin(_t * 7.1 + f.seed) + 0.07 * sin(_t * 12.7 + f.seed * 2.0)
		(f.light as OmniLight3D).light_energy = 1.6 * k
		(f.mat as StandardMaterial3D).albedo_color.a = k * 0.85
