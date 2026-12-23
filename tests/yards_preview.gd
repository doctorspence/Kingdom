extends Node3D
## A rough stand-in of the yards plan (docs/highcrown/yards/), put into Highcrown ONLY while tests/visual_yards.gd
## takes pictures. Nothing in the game loads this file. Outpost models where they exist, simple shapes where not.

const O := "res://assets/outpost/"
const M := "res://assets/outpost/materials/"
const C := "res://levels/common/materials/"
var terrain: ZoneTerrain
var items := {}
var _mats := {}
var _rng := RandomNumberGenerator.new()
var _trees: Array = []


func build() -> void:
	_rng.seed = 7
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/highcrown/yards/yards_plan.json"))
	for i: Array in plan.items:
		if not items.has(int(i[0])):
			items[int(i[0])] = Rect2(i[3][0], i[3][1], i[3][2] - i[3][0], i[3][3] - i[3][1])
	_ground(plan.streets)
	_bailey()
	_ward()


func y(x: float, z: float) -> float:
	return terrain.ground_y(Vector3(x, 0, z))


func mat(path: String, tint := Color.WHITE, size := 0.5) -> StandardMaterial3D:
	var k := path + str(tint) + str(size)
	if not _mats.has(k):
		var m: StandardMaterial3D = load(path) if load(path) is StandardMaterial3D else StandardMaterial3D.new()
		m = m.duplicate()
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * size
		m.albedo_color *= tint
		_mats[k] = m
	return _mats[k]


func mesh(m: Mesh, mt: Material, at: Vector3, b := Basis()) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mt
	mi.transform = Transform3D(b, at)
	add_child(mi)


func box(mt: Material, at: Vector3, s: Vector3, yaw := 0.0, tilt := 0.0) -> void:
	var m := BoxMesh.new()
	m.size = s
	mesh(m, mt, at, Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(tilt)))


func cyl(mt: Material, foot: Vector3, r0: float, r1: float, h: float, b := Basis()) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = h
	m.radial_segments = 12
	mesh(m, mt, foot + b.y * h * 0.5, b)


func put(asset: String, x: float, z: float, yaw := 0.0, up := 0.0, s := 1.0) -> void:
	var dir := asset.get_slice("/", 0)
	var f := ""
	for n in DirAccess.get_files_at(O + dir):
		if n.begins_with(asset.get_slice("/", 1) + "_") and n.ends_with(".scn"):
			f = O + dir + "/" + n
	if f == "":
		push_error("no model " + asset)
		return
	var n3: Node3D = load(f).instantiate()
	n3.position = Vector3(x, y(x, z) + up, z)
	n3.rotation.y = deg_to_rad(yaw)
	n3.scale = Vector3.ONE * s
	add_child(n3)


func glow(at: Vector3, e: float, r: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.25)
	l.light_energy = e
	l.omni_range = r
	l.position = at
	add_child(l)


func gable(mt: Material, r: Rect2, eave: float, rise: float, over := 0.6) -> void:
	r = r.grow(over)
	var along := r.size.x >= r.size.y
	var half := (r.size.y if along else r.size.x) * 0.5
	var ln := r.size.x if along else r.size.y
	var c := r.get_center()
	var m := PrismMesh.new()
	m.size = Vector3(half * 2.0, rise, ln)
	mesh(m, mt, Vector3(c.x, eave + rise * 0.5, c.y), Basis(Vector3.UP, PI * 0.5) if along else Basis())


## A shut building: stone foot, plastered walls with timbers (or all stone), roof, door, lit windows, chimneys.
func house(no: int, side: String, h := 3.6, stone := false, roof := "thatch", chimneys := 0) -> void:
	var r: Rect2 = items[no].grow(-0.5)
	var c := r.get_center()
	var g := y(c.x, c.y)
	var foot := mat(M + "rubble.tres")
	var wall := mat(M + ("limestone.tres" if stone else "daub.tres"))
	var oak := mat(M + "oak_stained.tres")
	box(foot, Vector3(c.x, g + 0.4, c.y), Vector3(r.size.x + 0.3, 1.2, r.size.y + 0.3))
	box(wall, Vector3(c.x, g + h * 0.5, c.y), Vector3(r.size.x, h, r.size.y))
	var rise := minf(r.size.x, r.size.y) * 0.48
	gable(mat(M + roof + ".tres"), r, g + h, rise)
	if not stone:
		for k in int(r.size.x / 2.4) + 1:
			var px := r.position.x + r.size.x * k / int(r.size.x / 2.4)
			for pz: float in [r.position.y, r.end.y]:
				box(oak, Vector3(px, g + h * 0.5 + 0.4, pz), Vector3(0.24, h - 0.8, 0.16))
		for k in int(r.size.y / 2.4) + 1:
			var pz := r.position.y + r.size.y * k / int(r.size.y / 2.4)
			for px: float in [r.position.x, r.end.x]:
				box(oak, Vector3(px, g + h * 0.5 + 0.4, pz), Vector3(0.16, h - 0.8, 0.24))
		for yy: float in [1.1, h - 0.12]:
			box(oak, Vector3(c.x, g + yy, c.y), Vector3(r.size.x + 0.14, 0.22, r.size.y + 0.14))
	var n: Vector2 = {"n": Vector2(0, -1), "s": Vector2(0, 1), "e": Vector2(1, 0), "w": Vector2(-1, 0)}[side]
	var face := c + Vector2(n.x * r.size.x, n.y * r.size.y) * 0.5
	var t := Vector2(-n.y, n.x)
	var yaw := rad_to_deg(atan2(n.x, n.y))
	put("cottages/CO03", face.x + n.x * 0.12, face.y + n.y * 0.12, yaw)
	var lit := StandardMaterial3D.new()
	lit.albedo_color = Color(0.9, 0.5, 0.25)
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.5, 0.22)
	lit.emission_energy_multiplier = 0.7
	var w := absf(t.x) * r.size.x + absf(t.y) * r.size.y
	for s: float in [-1.0, 1.0]:
		var p := face + t * s * w * 0.32
		box(oak, Vector3(p.x, g + 2.0, p.y), Vector3(1.1, 1.2, 0.2), yaw)
		box(lit, Vector3(p.x + n.x * 0.05, g + 2.0, p.y + n.y * 0.05), Vector3(0.8, 0.9, 0.2), yaw)
	for k in chimneys:
		var f := (k + 1.0) / (chimneys + 1.0)
		var cp := Vector2(lerpf(r.position.x, r.end.x, f), c.y) if r.size.x >= r.size.y else Vector2(c.x, lerpf(r.position.y, r.end.y, f))
		box(mat(M + "limestone.tres"), Vector3(cp.x, g + h + rise * 0.75, cp.y), Vector3(1.5, rise * 1.5 + 1.2, 1.5))
		smoke(Vector3(cp.x, g + h + rise * 1.5 + 1.0, cp.y))


func shed(no: int, h := 3.0, roof := "shingles") -> void:
	var r: Rect2 = items[no].grow(-0.6)
	var c := r.get_center()
	var g := y(c.x, c.y)
	var oak := mat(M + "oak_weathered.tres")
	for fx: float in [0.0, 0.5, 1.0]:
		for fz: float in [0.0, 1.0]:
			box(oak, Vector3(r.position.x + r.size.x * fx, g + h * 0.5, r.position.y + r.size.y * fz), Vector3(0.28, h, 0.28))
	box(oak, Vector3(c.x, g + h, r.position.y), Vector3(r.size.x, 0.25, 0.25))
	box(oak, Vector3(c.x, g + h, r.end.y), Vector3(r.size.x, 0.25, 0.25))
	gable(mat(M + roof + ".tres"), r, g + h + 0.1, minf(r.size.x, r.size.y) * 0.4)


func smoke(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.direction = Vector3(0.35, 1, 0)
	p.spread = 9.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0.05, 0, 0)
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.6
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.95, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(0.32, 0.32, 0.31, 0.3))
	gr.set_color(1, Color(0.32, 0.32, 0.31, 0.0))
	gt.gradient = gr
	m.albedo_texture = gt
	q.material = m
	p.mesh = q
	p.position = at
	add_child(p)


func fence(no: int, gate_side: String, stone := false) -> void:
	var r: Rect2 = items[no]
	for side: String in ["n", "s", "e", "w"]:
		var horiz := side in ["n", "s"]
		var ln := r.size.x if horiz else r.size.y
		var n := maxi(1, roundi(ln / 3.0))
		for k in n:
			if side == gate_side and k == n / 2:
				continue
			var f := (k + 0.5) / n
			var p := Vector2(r.position.x + ln * f, r.position.y if side == "n" else r.end.y) if horiz else Vector2(r.position.x if side == "w" else r.end.x, r.position.y + ln * f)
			if stone:
				box(mat(M + "rubble.tres"), Vector3(p.x, y(p.x, p.y) + 0.6, p.y), Vector3(ln / n + 0.05, 1.5, 0.5), 0.0 if horiz else 90.0)
			else:
				put("stable/ST13", p.x, p.y, 0.0 if horiz else 90.0)


func well(x: float, z: float) -> void:
	var g := y(x, z)
	var st := mat(M + "limestone.tres")
	for k in 12:
		var a := TAU * k / 12.0
		box(st, Vector3(x + cos(a) * 1.15, g + 0.45, z + sin(a) * 1.15), Vector3(0.4, 1.0, 0.66), -rad_to_deg(a))
	cyl(mat(M + "goods_dark.tres"), Vector3(x, g, z), 1.0, 1.0, 0.55)
	var oak := mat(M + "oak_stained.tres")
	for s: float in [-1.0, 1.0]:
		box(oak, Vector3(x + s * 1.2, g + 1.3, z), Vector3(0.2, 2.6, 0.2))
	cyl(oak, Vector3(x - 1.2, g + 1.9, z), 0.13, 0.13, 2.4, Basis(Vector3.BACK, -PI * 0.5))
	gable(mat(M + "shingles.tres"), Rect2(x - 1.3, z - 0.9, 2.6, 1.8), g + 2.6, 0.9, 0.3)
	put("blacksmith/BS15", x + 1.5, z + 1.0)


func rows(no: int, plants: Array) -> void:
	var r: Rect2 = items[no].grow(-1.4)
	var n := int(r.size.y / 2.6)
	for k in n:
		var z := r.position.y + (k + 0.5) * r.size.y / n
		box(mat(M + "goods_mud.tres"), Vector3(r.get_center().x, y(r.get_center().x, z) + 0.12, z), Vector3(r.size.x, 0.35, 1.3))
		for i in int(r.size.x / 0.75):
			var x := r.position.x + 0.4 + i * 0.75
			var s := _rng.randf_range(0.16, 0.34)
			var m := SphereMesh.new()
			m.radius = s
			m.height = s * 1.7
			m.radial_segments = 8
			m.rings = 4
			mesh(m, mat(M + plants[k % plants.size()] + ".tres", Color(0.75, 0.7, 0.55)), Vector3(x, y(x, z) + 0.35, z + _rng.randf_range(-0.25, 0.25)))


func tree(x: float, z: float, h: float, dark := false) -> void:
	var t: Node3D = load("res://levels/tithelands/props/%s.tscn" % ("tree_pine" if dark else "tree_oak")).instantiate()
	add_child(t)
	_trees.append([t, h])
	t.rotation.y = _rng.randf() * TAU
	t.position = Vector3(x, y(x, z) - 0.05, z)


## Trampled earth over both yards (grass is left at the wall feet) and cobbled streets, laid just over the lawn.
func _ground(streets: Array) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	var green: Array[Rect2] = []
	for n: int in [55, 58, 63, 62]:
		green.append(items[n])
	for area: Rect2 in [Rect2(-133, -3, 266, 85), Rect2(-99, -100, 198, 92)]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := int(area.size.x)
		var nz := int(area.size.y)
		for iz in nz + 1:
			for ix in nx + 1:
				var x := area.position.x + ix
				var z := area.position.y + iz
				var edge := minf(minf(x - area.position.x, area.end.x - x), minf(z - area.position.y, area.end.y - z))
				var a := smoothstep(0.5, 5.0, edge + noise.get_noise_2d(x, z) * 5.0)
				for gr: Rect2 in green:
					if gr.has_point(Vector2(x, z)):
						a = 0.25
				var tone := 0.85 + 0.6 * noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0)
				st.set_color(Color(tone, tone, tone, a))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x, y(x, z) + 0.05, z))
		for iz in nz:
			for ix in nx:
				var i := iz * (nx + 1) + ix
				for v: int in [i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]:
					st.add_index(v)
		mesh(st.commit(), _ground_mat(M + "earth_floor.tres", 1.1, 1), Vector3.ZERO)
	for s: Array in streets:
		if s[2] != "cobble":
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var idx := 0
		var pts: Array = s[0]
		for k in pts.size() - 1:
			var a2 := Vector2(pts[k][0], pts[k][1])
			var b2 := Vector2(pts[k + 1][0], pts[k + 1][1])
			var d := (b2 - a2).normalized()
			var n2 := Vector2(-d.y, d.x)
			var steps := maxi(1, int(a2.distance_to(b2)))
			for i in steps + 1:
				for j in 7:
					var u := j / 6.0 * 2.0 - 1.0
					var p := a2.lerp(b2, float(i) / steps) + n2 * u * (float(s[1]) * 0.5 + 0.4)
					st.set_color(Color(1, 1, 1, clampf((1.0 - absf(u)) * 5.0, 0.0, 1.0)))
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(p.x, y(p.x, p.y) + 0.08, p.y))
			for i in steps:
				for j in 6:
					var q := idx + i * 7 + j
					for v: int in [q, q + 7, q + 1, q + 1, q + 7, q + 8]:
						st.add_index(v)
			idx += (steps + 1) * 7
		mesh(st.commit(), _ground_mat("res://assets/castle/materials/flagstone.tres", 0.8, 2, Color(0.62, 0.6, 0.55)), Vector3.ZERO)


func _ground_mat(path: String, size: float, prio: int, tint := Color(0.8, 0.8, 0.8)) -> StandardMaterial3D:
	var m: StandardMaterial3D = mat(path, tint, size).duplicate()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = prio
	return m


func _bailey() -> void:
	var oak := mat(M + "oak_weathered.tres")
	var straw := mat(M + "straw.tres")
	put("castle_approach/CP09", 15, 64.5, 90); put("castle_approach/CP15", 15.4, 66.8, 80); put("market/MK22", 15.4, 63.4)
	put("castle_approach/CP10", 15.6, 71.6, 90); put("castle_approach/CP11", 16, 73.2, 90)
	for k in 5:   # sword posts
		var x := -18.0 + k * 2.1
		cyl(oak, Vector3(x, y(x, 10.4), 10.4), 0.16, 0.14, 1.9)
		cyl(mat(M + "rope.tres"), Vector3(x, y(x, 10.4) + 1.1, 10.4), 0.21, 0.21, 0.4)
	var gq := y(-39, 18)   # tilt target
	box(oak, Vector3(-39, gq + 1.4, 18), Vector3(0.25, 2.8, 0.25)); box(oak, Vector3(-39, gq + 2.7, 18), Vector3(3.0, 0.16, 0.16))
	put("white_knights/WK05", -40.3, 18.1, 0, 2.3, 1.3); cyl(mat(M + "cloth_burlap.tres"), Vector3(-37.7, gq + 1.6, 18), 0.25, 0.2, 0.9)
	for k in 4:   # archery
		var x := 23.8 + k * 2.1
		var b := Basis(Vector3.RIGHT, deg_to_rad(80))
		cyl(straw, Vector3(x, y(x, 1.4) + 1.3, 1.2), 0.75, 0.75, 0.35, b); cyl(mat(M + "cloth_red.tres"), Vector3(x, y(x, 1.4) + 1.3, 1.56), 0.25, 0.25, 0.02, b)
		box(oak, Vector3(x, y(x, 1.0) + 0.7, 1.0), Vector3(0.14, 1.5, 0.14))
	put("castle_approach/CP11", 25, 32); put("castle_approach/CP14", 28, 32)
	box(mat(C + "wood.tres"), Vector3(14.5, y(14.5, 0) + 0.6, -1.2), Vector3(6.4, 1.2, 3.6))   # muster platform
	for x: float in [11.8, 17.2]: put("white_knights/WK04", x, -2.4, 0, 1.2)
	house(8, "s", 3.6, true, "thatch", 2); house(9, "s", 3.8, false, "thatch", 1)
	put("market/MK08", -106, 11); put("inn/IN08", -80, 13.2); put("inn/IN08", -86, 13.2, 10); put("market/MK09", -96, 13)
	for k in 4: put("blacksmith/BS13", -90.7, 5.8 + k * 1.3, 90); put("blacksmith/BS13", -90.7, 5.8 + k * 1.3, 90, 0.85)
	well(-84, 22); put("stable/ST08", -81.6, 21, 90)
	house(11, "e", 3.2, true, "shingles", 1); fence(12, "n"); rows(12, ["goods_cabbage", "goods_leek", "goods_bean"])
	for k in 3: put("inn/IN04", -76.8, 48.5 + k * 3.0, 90)
	house(15, "n", 2.8, false, "shingles")
	put("stable/ST08", -121, 65); put("cottages/CO09", -117, 67.5); put("cottages/CO08", -117, 69.8); put("cottages/CO10", -119.8, 66)
	for k in 3: put("castle_approach/CP10", -102.8, 32.5 + k * 3.6, 90)
	put("castle_approach/CP13", -102.6, 40, 90)
	for x: float in [-91.5, -86.5, -73.0, -65.5]:
		var t: Node3D = load("res://levels/tithelands/props/tent.tscn").instantiate()
		t.position = Vector3(x, y(x, 73.5), 73.5); add_child(t)
	put("vfx/FX09", -79.8, 73); put("inn/IN11", -79.8, 73); glow(Vector3(-79.8, y(-79.8, 73) + 0.8, 73), 2.0, 10.0); put("inn/IN03", -79.8, 75.2)
	shed(19); put("carpenter/CR02", -66, 52); put("carpenter/CR12", -61.6, 55); put("carpenter/CR13", -64, 55); put("carpenter/CR16", -68, 54); put("carpenter/CR10", -65, 53.6)
	put("carpenter/CR08", -54, 62.4); put("carpenter/CR08", -51, 62.4); put("carpenter/CR03", -49.4, 61.5); put("carpenter/CR10", -50.5, 60.8)
	for k in 3:
		for h in 3: put("carpenter/CR07", -41.8 + k * 0.4 + 0.0, 49.6 + k * 1.1, 0, h * 0.4)
	_ballista(-38, 59); _shot(-28.5, 57.5); put("carpenter/CR16", -31, 64); put("castle_approach/CP16", -33, 58); put("carpenter/CR11", -41, 65, 70)
	for sx: float in [-1.0, 1.0]:
		for k in 3: _shot(sx * 36.0 - 5 + k * 3.4, 75)
		put("castle_approach/CP15", sx * 36 + 5.5, 75); put("castle_approach/CP16", sx * 36 + 7.2, 74.4)
	shed(24); put("castle_approach/CP09", 30, 53); put("market/MK17", 30, 53, 0, 1.0); put("market/MK08", 32, 54.5)
	put("carpenter/CR11", 38, 53, 100); put("carpenter/CR11", 44, 57, 65); put("castle_approach/CP14", 41, 58); put("market/MK08", 38, 58.6); put("castle_approach/CP15", 41.5, 54)
	# Smithy fitted out
	var gs := y(55.8, 70.2)
	box(mat(M + "rubble.tres"), Vector3(55.5, gs + 0.5, 67.4), Vector3(2.6, 1.0, 1.6)); box(mat(M + "rubble.tres"), Vector3(55.5, gs + 3.8, 66.9), Vector3(1.4, 4.6, 0.9))
	put("blacksmith/BS12", 55.5, 67.4, 0, 1.0); glow(Vector3(55.5, gs + 1.6, 67.9), 3.0, 9.0)
	put("blacksmith/BS05", 53.4, 67.6); put("blacksmith/BS03", 54.4, 70); put("blacksmith/BS03", 58.6, 71.4, 40); put("blacksmith/BS14", 57.4, 68); put("blacksmith/BS09", 51.4, 72, 90); put("blacksmith/BS08", 53, 73.4); put("blacksmith/BS19", 59.6, 67.4)
	shed(28); put("blacksmith/BS12", 45.4, 67.5, 0, 0, 1.6); put("blacksmith/BS12", 46.6, 69.4, 0, 0, 1.5); put("blacksmith/BS11", 47.4, 67.4)
	shed(29); put("stable/ST12", 70, 68); put("blacksmith/BS03", 72, 69.6); put("stable/ST20", 71, 69.6); put("blacksmith/BS16", 70.6, 70.2)
	for k in 5:   # stables
		put("stable/ST07", 86.2, 28.5 + k * 5.0, 90); put("stable/ST05", 88.5, 29.5 + k * 5.0, 0, 0); put("stable/ST06", 95.2, 28.5 + k * 5.0, 90)
	put("stable/ST15", 85.2, 48, 90); put("stable/ST17", 85, 45.8, 90)
	house(31, "s", 4.4, false, "thatch"); put("stable/ST04", 60, 30.2); put("stable/ST04", 67.5, 30.2, 12); put("stable/ST05", 64, 31)
	well(75.5, 26); put("stable/ST08", 75.5, 28.6); put("stable/ST12", 73, 30.6)
	fence(33, "w"); put("stable/ST06", 112, 30.4); put("stable/ST08", 106, 44, 90); put("stable/ST05", 113, 34); put("stable/ST15", 105.4, 36)
	put("stable/ST21", 114, 58.4, 0, 0, 1.7); put("stable/ST21", 116, 58.8, 60, 0, 1.6); put("stable/ST22", 118.6, 58.6, 60)
	fence(35, "e"); put("stable/ST07", 112, 67.5); fence(36, "s"); put("stable/ST07", 84, 65); put("stable/ST08", 90, 65); put("stable/ST05", 87, 68)
	house(37, "n", 3.0, true, "shingles", 1); put("market/MK11", 85.5, 74.8); put("market/MK10", 88.8, 74.8); put("inn/IN08", 91, 75)
	shed(38, 2.8); put("carpenter/CR02", 75, -0.6); put("blacksmith/BS19", 73, 0.8); put("carpenter/CR10", 76.4, 0.4); put("castle_approach/CP14", 78, -1)
	for k in 3: put("castle_approach/CP13", 84.8 + k * 3.2, 14.4)
	put("castle_approach/CP14", 92.4, 14.4)
	# Justice ground
	var gj := y(49, 9)
	box(mat(C + "wood.tres"), Vector3(49, gj + 0.5, 9), Vector3(6, 1.0, 4.2)); box(oak, Vector3(48, gj + 2.1, 9), Vector3(0.24, 2.3, 0.24)); box(oak, Vector3(48, gj + 2.6, 9), Vector3(1.9, 0.5, 0.16)); box(oak, Vector3(51, gj + 2.2, 9), Vector3(0.28, 2.6, 0.28))
	box(oak, Vector3(45.4, gj + 2.4, 9), Vector3(0.28, 4.8, 0.28)); box(oak, Vector3(45.4, gj + 4.7, 10), Vector3(0.22, 0.22, 2.4))
	for k in 8:
		var a := TAU * k / 8.0
		box(mat(C + "iron.tres"), Vector3(45.4 + cos(a) * 0.45, gj + 3.0, 11 + sin(a) * 0.45), Vector3(0.05, 1.9, 0.05))
	shed(41, 3.0, "thatch"); put("carpenter/CR02", 113, 0.6); put("props/DT14", 116, 1.4, 0, 0, 1.6)
	for k in 6: box(mat(M + "limestone.tres"), Vector3(115.6 + (k % 3) * 2.0, y(116, 16) + 0.45 + (k / 3) * 0.85, 15.6 + (k / 3) * 0.3), Vector3(1.7, 0.8, 1.1), k * 7.0 - 12.0)
	put("stable/ST23", 120.8, 17.4, 50)
	var gb := y(131, 3.6)
	for x: float in [130.0, 132.4]:
		for z: float in [2.2, 5.0]: box(oak, Vector3(x, gb + 4.5, z), Vector3(0.2, 9.0, 0.2))
	for h: float in [2.6, 5.4, 8.2]: box(mat(C + "wood.tres"), Vector3(131.2, gb + h, 3.6), Vector3(2.8, 0.12, 3.2))
	box(oak, Vector3(130.4, gb + 9.4, 4.6), Vector3(0.2, 0.2, 4.4)); box(mat(M + "rope.tres"), Vector3(130.4, gb + 5.6, 6.6), Vector3(0.05, 7.4, 0.05)); box(mat(M + "limestone.tres"), Vector3(130.4, gb + 1.6, 6.6), Vector3(1.0, 0.7, 0.7))


func _shot(x: float, z: float) -> void:
	var g := y(x, z)
	for l in 3:
		for i in 4 - l:
			for j in 3 - l:
				var m := SphereMesh.new()
				m.radius = 0.28
				m.height = 0.56
				m.radial_segments = 10
				m.rings = 6
				mesh(m, mat(M + "rubble.tres"), Vector3(x + (i + l * 0.5) * 0.56, g + 0.28 + l * 0.42, z + (j + l * 0.5) * 0.56 - 0.5))


func _ballista(x: float, z: float) -> void:
	var g := y(x, z)
	var oak := mat(M + "oak_stained.tres")
	box(oak, Vector3(x, g + 1.1, z), Vector3(0.4, 0.35, 4.6)); box(oak, Vector3(x, g + 1.3, z - 1.8), Vector3(1.6, 1.3, 0.4))
	box(oak, Vector3(x - 1.8, g + 1.4, z - 1.3), Vector3(2.4, 0.2, 0.2), 22); box(oak, Vector3(x + 1.6, g + 0.3, z + 0.6), Vector3(2.4, 0.2, 0.2), 60)
	for s: float in [-1.0, 1.0]: box(oak, Vector3(x + s * 0.7, g + 0.5, z), Vector3(0.25, 1.0, 3.2))


func _ward() -> void:
	var stone := mat(M + "limestone.tres")
	for s: float in [-1.0, 1.0]:   # ramp walls
		for k in 6:
			var z := -9.0 - k * 2.0
			var top := y(s * 9.5, z) + 1.0
			var low := y(s * 4.6, z) - 0.5
			box(stone, Vector3(s * 5.9, (top + low) * 0.5, z), Vector3(1.2, top - low, 2.02))
			box(mat("res://assets/castle/materials/ashlar_dark.tres"), Vector3(s * 5.9, top + 0.08, z), Vector3(1.4, 0.18, 2.02))
	for k in 3: put("stable/ST12", -30 + k * 4.0, -12.4)
	box(stone, Vector3(-21, y(-21, -12) + 0.3, -12), Vector3(1.2, 0.7, 0.8))
	for k in 3: put("inn/IN03", -18 + k * 3.0, -16.8, 180)
	house(47, "s", 5.2, true, "shingles", 2)
	var gc := y(18, -40.5)   # covered way
	for x: float in [14.2, 16.4, 21.8]:
		for z: float in [-41.8, -39.2]: box(mat(M + "oak_weathered.tres"), Vector3(x, gc + 1.7, z), Vector3(0.24, 3.4, 0.24))
	gable(mat(M + "shingles.tres"), Rect2(13.6, -42, 8.9, 3), gc + 3.4, 1.2, 0.3)
	well(50, -67.2)
	for k in 3:
		put("blacksmith/BS13", 24.6 + k * 1.7, -49.6); put("blacksmith/BS13", 24.6 + k * 1.7, -49.6, 0, 0.85)
	put("inn/IN08", 26, -47.6); put("market/MK07", 32.2, -36); put("market/MK08", 32.4, -39, 90); put("market/MK13", 32, -42.6, 90)
	house(51, "w", 3.2, false, "thatch", 1)
	for k in 3: put("cottages/CO09" if k != 1 else "cottages/CO08", 49.4 + k * 4.2, -88.4 + (k % 2) * 0.8)
	fence(53, "w"); put("cottages/CO13", 61, -69, 180); put("stable/ST07", 58, -66)
	fence(54, "s"); rows(54, ["goods_leek", "goods_cabbage", "goods_herb_green"])
	fence(55, "s", true)
	for x in range(68, 91, 5):
		for z: float in [-96.0, -91.0, -86.0]:
			tree(x, z, _rng.randf_range(3.6, 4.8))
			for k in 4:
				var m := SphereMesh.new()
				m.radius = 0.07
				m.height = 0.14
				var ax := x + _rng.randf_range(-1.6, 1.6)
				var az := z + _rng.randf_range(-1.6, 1.6)
				mesh(m, mat(M + "goods_rusted.tres"), Vector3(ax, y(ax, az) + 0.1, az))
	var gp := y(90.7, -72)   # pond
	for r: Rect2 in [Rect2(86.5, -77, 8.5, 0.7), Rect2(86.5, -67.7, 8.5, 0.7), Rect2(86.5, -77, 0.7, 10), Rect2(94.3, -77, 0.7, 10)]:
		box(stone, Vector3(r.get_center().x, gp + 0.3, r.get_center().y), Vector3(r.size.x, 0.9, r.size.y))
	var wat := StandardMaterial3D.new()
	wat.albedo_color = Color(0.07, 0.11, 0.1)
	wat.roughness = 0.08
	box(wat, Vector3(90.7, gp + 0.4, -72), Vector3(7.2, 0.05, 8.8))
	var gd := y(50.5, -95)   # dovecote
	cyl(stone, Vector3(50.5, gd, -95), 2.8, 2.6, 5.6); cyl(mat(M + "shingles.tres"), Vector3(50.5, gd + 5.6, -95), 3.3, 0.4, 2.6); cyl(mat(M + "oak_weathered.tres"), Vector3(50.5, gd + 8.1, -95), 0.5, 0.5, 0.8)
	fence(58, "w", true)
	box(mat(M + "goods_herb_green.tres", Color(0.5, 0.5, 0.4)), Vector3(83, y(83, -39) + 0.05, -39), Vector3(8, 0.2, 8))
	for k in 4: tree(76.5 + (k % 2) * 13.0, -46.0 + (k / 2) * 14.0, 3.4, true)
	put("inn/IN03", 83, -45.6); put("inn/IN03", 83, -32.6, 180)
	house(59, "e", 2.8, false, "shingles")
	for x: float in [76.0, 85.0]:   # stores under canvas
		var g := y(x, -19)
		box(mat(M + "oak_weathered.tres"), Vector3(x, g + 0.15, -19), Vector3(5.8, 0.3, 5.8)); box(mat(C + "canvas.tres"), Vector3(x, g + 1.1, -19), Vector3(5.2, 1.7, 5.2)); gable(mat(C + "canvas.tres"), Rect2(x - 2.6, -21.6, 5.2, 5.2), g + 1.95, 0.9, 0.15)
	put("castle_approach/CP14", 80.4, -17)
	put("stable/ST12", 47, -12.4); put("stable/ST12", 50.4, -12.4); put("inn/IN20", 53, -12.4)
	fence(62, "n"); rows(62, ["goods_herb_green", "goods_herb_purple"])
	for z: float in [-43.5, -36.0, -28.8, -21.6]:   # graves
		for x: float in [-82.8, -79.2]:
			box(mat("res://assets/castle/materials/ashlar.tres"), Vector3(x, y(x, z) + 0.45, z), Vector3(0.7, 0.95, 0.18), _rng.randf_range(-8, 8), _rng.randf_range(-7, 7)); box(mat(M + "goods_mud.tres"), Vector3(x, y(x, z + 1) + 0.08, z + 1), Vector3(0.9, 0.25, 1.9))
	tree(-93, -18.6, 6.0, true); tree(-77.6, -44.6, 6.5, true)
	var gx := y(-34, -40)   # standing cross
	for k in 3: box(stone, Vector3(-34, gx + 0.15 + k * 0.3, -40), Vector3(2.6 - k * 0.7, 0.3, 2.6 - k * 0.7))
	box(stone, Vector3(-34, gx + 2.6, -40), Vector3(0.36, 3.6, 0.36)); box(stone, Vector3(-34, gx + 3.7, -40), Vector3(1.4, 0.34, 0.34))
	house(65, "e", 3.8, true, "shingles", 1); put("inn/IN16", -77.6, -66.5, 90); put("inn/IN16", -77.6, -72.6, 90); put("cottages/CO10", -77.8, -68)
	house(66, "e", 3.0, false, "shingles")
	well(-72, -70)
	for k in 16:   # sparring ring
		var a := TAU * k / 16.0
		box(mat(M + "oak_weathered.tres"), Vector3(-80 + cos(a) * 5.0, y(-80, -92) + 0.5, -92 + sin(a) * 4.4), Vector3(0.16, 1.0, 0.16))
	for row in 3:
		for k in 9:
			for h in 2: put("blacksmith/BS13", -42.4 + k * 2.1, -95 + row * 2.1, 0, h * 0.85)


## Trees build themselves a moment after being added; call this a few frames later to bring them to size.
func size_trees() -> void:
	for e: Array in _trees:
		var t: Node3D = e[0]
		var top := 0.0
		for v: VisualInstance3D in t.find_children("*", "VisualInstance3D", true, false):
			top = maxf(top, ((t.global_transform.affine_inverse() * v.global_transform) * v.get_aabb()).end.y)
		if top > 0.5:
			t.scale = Vector3.ONE * float(e[1]) / top
		else:
			push_error("tree has no size yet")
