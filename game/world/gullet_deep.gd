extends RefCounted
## The Deep Chamber (Gullet area 7, the boss arena) and the black stone: the cave kit pieces (tunnel-mouth arches,
## flared pillars, boulders, ledges) and the Black Shard crystal clusters (two in the Excavation, one in the arena).
## `g` is the Gullet node (game/world/gullet.gd): shared helpers (_box, _timber, _asset, _rock_chunk...), the layout
## tables (Gullet.CARVES...) and the root all nodes are added to. Split out of gullet.gd on 2026-12-04 (architecture
## artist, no visual change): same nodes, same order, same random calls as before.

var g: Gullet


func _init(gullet: Gullet) -> void:
	g = gullet


## Rock arches round the tunnel mouths, flared pillars in the deep chamber, boulders and
## ledges at room edges, from the hideout cave kit. All walk-through dressing.
func build_cave_assets() -> void:
	# [x, z, rotation (radians), scale]: arch faces the room it opens into.
	for o in [[-42.3, 25.0, -PI * 0.5, 1.3], [-14.3, -5.0, PI * 0.5, 1.3], [27.3, -2.0, -PI * 0.5, 1.4],
			[17.0, 8.2, PI, 1.15], [49.0, 3.6, PI, 1.3]]:
		g._asset("Cave_Geometry/cave_opening", Vector3(o[0], 0, o[1]), o[2], false, o[3])
	for pl in Gullet.PILLARS:
		var v := Gullet.px(pl[0], pl[1])
		var n := g._asset("Cave_Geometry/rock_pillar", v, randf() * TAU, false, 1.0)
		if n:
			n.scale = Vector3(1.7, 2.8, 1.7)
	var rocks := [["large", -57.5, 18.5], ["medium", -57.0, 32.4], ["large", -13.4, 8.0], ["medium", 26.6, -17.0],
			["large", 66.5, 3.6], ["medium", 8.0, 25.0], ["large", 8.2, 39.5], ["medium", 57.5, 39.5], ["small", -44.0, 18.0]]
	for r in rocks:
		g._asset("Cave_Geometry/rock_" + r[0], Vector3(r[1], 0, r[2]), randf() * TAU)
	g._asset("Cave_Geometry/stone_ledge_3m", Vector3(-51.0, 0, 16.3), 0.0)
	g._asset("Cave_Geometry/stone_ledge_3m", Vector3(-9.0, 0, 8.5), PI)


const _STONE_SHADER := """
shader_type spatial;
// The black stone: near-black, glossy, with thin dim green veins. Emission is far too low to light anything.
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 p = lp * 2.3;
	float w = sin(p.x * 1.7 + p.y * 2.3) * 0.5 + sin(p.z * 2.1 - p.y * 1.3) * 0.5;
	float v = abs(sin(p.x * 2.6 + p.z * 1.9 + p.y * 1.1 + w * 1.6));
	float vein = 1.0 - smoothstep(0.0, 0.07, v);
	float fine = 1.0 - smoothstep(0.0, 0.05, abs(sin(p.y * 4.0 - p.x * 3.1 + w * 2.4)));
	vein = max(vein, fine * 0.5);
	ALBEDO = vec3(0.022, 0.024, 0.03);
	METALLIC = 0.0;
	SPECULAR = 0.45;
	ROUGHNESS = mix(0.56, 0.3, COLOR.r);   // soft dark body, glassier on the flat cut faces
	EMISSION = vec3(0.07, 0.30, 0.12) * vein * 0.2;
}
"""

var _stone_mat: ShaderMaterial


## One lumpy rounded mass of black stone: a deformed sphere (rx, ry, rz) with up to two flat
## cut planes (where the quarrymen's tools struck it) that slice it flat. Flat cuts are flat
## shaded, the rest smooth. Local origin is the mass centre.
func _stone_mesh(rx: float, ry: float, rz: float, cuts: Array, rng: RandomNumberGenerator) -> ArrayMesh:
	var lat := 5
	var lon := 7
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	var p3 := rng.randf() * TAU
	var grid: Array = []
	var clipped: Array = []
	for i in lat + 1:
		var th := PI * i / lat
		var row: Array = []
		var crow: Array = []
		for j in lon:
			var ph := TAU * j / lon
			var d := 1.0 + 0.13 * sin(3.0 * ph + p1) * sin(2.0 * th + p2) + 0.08 * sin(5.0 * ph + p3 + th * 2.0)
			if i > 0 and i < lat:
				d *= rng.randf_range(0.82, 1.1)   # fractured, uneven corners
			var p := Vector3(sin(th) * cos(ph) * rx * d, cos(th) * ry * d, sin(th) * sin(ph) * rz * d)
			var cl := false
			for c in cuts:
				var n: Vector3 = c[0]
				var off: float = c[1]
				var over := p.dot(n) - off
				if over > 0.0:
					p -= n * over
					cl = true
			row.append(p)
			crow.append(cl)
		grid.append(row)
		clipped.append(crow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in lat:
		for j in lon:
			var j2 := (j + 1) % lon
			var ia := [[i, j], [i, j2], [i + 1, j]]
			var ib := [[i, j2], [i + 1, j2], [i + 1, j]]
			for t in [ia, ib]:
				var v: Array = []
				var all_cut := true
				for k in t:
					v.append(grid[k[0]][k[1]])
					if not clipped[k[0]][k[1]]:
						all_cut = false
				var nrm: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
				if nrm.length_squared() < 1e-10:
					continue
				var cen: Vector3 = (v[0] + v[1] + v[2]) / 3.0
				if nrm.dot(cen) > 0.0:
					v = [v[0], v[2], v[1]]
				st.set_smooth_group(-1)   # every facet flat: broken, angular
				st.set_color(Color(1, 0, 0) if all_cut else Color(0, 0, 0))
				for q in v:
					st.add_vertex(q)
	st.generate_normals()
	return st.commit()


## One mass placed in the cluster: a stone mesh, tilted and sunk into the floor.
func _stone_mass(pos: Vector3, rad: float, hgt: float, tilt: Vector3, cut_top: bool, rng: RandomNumberGenerator) -> void:
	var cuts: Array = []
	if cut_top:
		var n := Vector3(rng.randf_range(-0.45, 0.45), 1.0, rng.randf_range(-0.45, 0.45)).normalized()
		cuts.append([n, hgt * rng.randf_range(0.7, 0.9)])
	for k in 2:
		if k == 0 or rng.randf() < 0.6:
			var a := rng.randf() * TAU
			cuts.append([Vector3(cos(a), rng.randf_range(-0.3, 0.3), sin(a)).normalized(), rad * rng.randf_range(0.75, 0.95)])
	var mi := MeshInstance3D.new()
	mi.mesh = _stone_mesh(rad, hgt, rad * rng.randf_range(0.8, 1.15), cuts, rng)
	mi.material_override = _stone_material()
	mi.position = pos + Vector3(0, hgt * 0.78, 0)
	mi.rotation = tilt + Vector3(0, rng.randf() * TAU, 0)
	g.add_child(mi)


func _stone_material() -> ShaderMaterial:
	if _stone_mat == null:
		var sh := Shader.new()
		sh.code = _STONE_SHADER
		_stone_mat = ShaderMaterial.new()
		_stone_mat.shader = sh
	return _stone_mat


## The black stone: smooth, heavy, near-black masses and slabs breaking out of the floor, cut flat in
## places where the quarrymen's tools struck it, with faint green veins and a few chips on the floor.
## Emits no light.
func shards(pos: Vector3, scale_: float, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	# the main standing mass covers the collision cylinder (radius 0.5 s, height 2.5 s)
	_stone_mass(pos, scale_ * 0.78, scale_ * 1.6, Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06)), true, rng)
	# lower masses and leaning slabs round it
	for i in 4:
		var ang := rng.randf() * TAU
		var dist := scale_ * rng.randf_range(0.6, 0.95)
		var at := pos + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
		if i < 2:
			_stone_mass(at, scale_ * rng.randf_range(0.32, 0.45), scale_ * rng.randf_range(0.35, 0.7), Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)), true, rng)
		else:
			# a slab: wide, thin, tipped against the main mass
			var cuts: Array = [[Vector3(0, 1, 0), scale_ * 0.1], [Vector3(0, -1, 0), scale_ * 0.1]]
			var mi := MeshInstance3D.new()
			mi.mesh = _stone_mesh(scale_ * rng.randf_range(0.4, 0.55), scale_ * 0.3, scale_ * rng.randf_range(0.28, 0.4), cuts, rng)
			mi.material_override = _stone_material()
			mi.position = at + Vector3(0, scale_ * 0.3, 0)
			mi.rotation = Vector3(sin(ang) * 0.5, -ang, -cos(ang) * 0.5)
			g.add_child(mi)
	# chips and flakes of it on the floor
	for i in 6:
		var a := rng.randf() * TAU
		var cp := pos + Vector3(cos(a), 0.0, sin(a)) * scale_ * rng.randf_range(0.9, 1.7)
		var cr := scale_ * rng.randf_range(0.05, 0.12)
		var cuts: Array = [[Vector3(0, 1, 0), cr * 0.35]]
		var mi := MeshInstance3D.new()
		mi.mesh = _stone_mesh(cr, cr * 0.6, cr * rng.randf_range(0.7, 1.2), cuts, rng)
		mi.material_override = _stone_material()
		mi.position = cp + Vector3(0, cr * 0.25, 0)
		mi.rotation = Vector3(0, rng.randf() * TAU, 0)
		g.add_child(mi)
	for i in 3:
		var a := rng.randf() * TAU
		g._rock_chunk(pos + Vector3(cos(a), 0.1, sin(a)) * scale_ * rng.randf_range(1.0, 1.7), scale_ * rng.randf_range(0.2, 0.35))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = scale_ * 0.5
	sh.height = scale_ * 2.5
	cs.shape = sh
	body.add_child(cs)
	body.position = pos + Vector3(0, scale_ * 1.25, 0)
	g.add_child(body)
