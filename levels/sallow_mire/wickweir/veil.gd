extends Node3D
## Jointed version of the Wickweir concept sculpt. Geometry is baked just once
## per costume, then shared across the coven. The face points along local +Z.
enum Part { ROBE, HEAD, PALM, STAFF }
const PIVOTS = [
	Vector3.ZERO, Vector3(0, 1.25, 0.05), Vector3(-.184, 1.145, 0), Vector3(.184, 1.145, 0)
]
static var _costumes := {}
var _joints: Array[Node3D] = []
var _surfaces := []
var _time := 0.0
var _step := 0.0
var _lift := 0.0
var _flare := StandardMaterial3D.new()
var _part := Part.ROBE

var rng = RandomNumberGenerator.new()
var st: SurfaceTool
var glow: SurfaceTool
var coal = Color("19131e")
var wood = Color("503126")
var gilt = Color("dfa347")
var moss = Color("859339")
var bone = Color("dbc696")
var skin = Color("847048")
var boss_mode = false
var silk: Color
var trim: Color


func tri(a, b, c, col, g = false):
	var s = glow if g else st
	_surfaces[_part][int(g) + 2] = true
	s.set_color(col)
	for v in [a, b, c]:
		s.add_vertex(v - PIVOTS[_part])


func link(l, r, col, g = false):
	for i in l.size():
		var shade = col * rng.randf_range(.91, 1.07)
		tri(l[i - 1], r[i - 1], l[i], shade, g)
		tri(l[i], r[i - 1], r[i], shade, g)


func stem(path, rs, col, n = 7, g = false):
	var last = []
	var axis = Vector3.RIGHT
	for j in path.size():
		var t = (path[mini(path.size() - 1, j + 1)] - path[maxi(j - 1, 0)]).normalized()
		if abs(t.dot(axis)) > .95:
			axis = Vector3.UP if abs(t.y) < .9 else Vector3.FORWARD
		axis = t.cross(axis).cross(t).normalized()
		var ring = []
		for i in n:
			ring.append(path[j] + axis.rotated(t, TAU * i / n) * rs[j])
		if j:
			link(last, ring, col, g)
		last = ring
		for i in n:
			if j == 0 or j == path.size() - 1:
				tri(path[j], ring[i], ring[i - 1], col, g)


func bead(p, r, col, g = false):
	var last = []
	for j in 7:
		var a = PI * j / 6
		var ring = []
		for i in 10:
			var t = TAU * i / 10
			ring.append(p + r * Vector3(sin(a) * sin(t), -cos(a), sin(a) * cos(t)))
		if j:
			link(last, ring, col, g)
		last = ring


func cloth(rows, col, fold = 0., tear = 0., hat = false, edge = null):
	var last = []
	var n = 64
	var cuts = []
	for i in n:
		cuts.append(rng.randf_range(.15, 1.) if i % 3 == 0 else rng.randf_range(0, .25))
	for j in rows.size():
		var row = rows[j]
		var ring = []
		var k = float(j) / (rows.size() - 1)
		for i in n:
			var a = TAU * i / n
			var f = (
				1 + fold * (sin(a * 13 + k * 2) + .6 * cos(a * 19 - k * 3) + .7 * sin(a * 6 + k))
			)
			var y = row[0] - tear * cuts[i] * pow(k, 6)
			if hat:
				y += (
					row[1]
					* (.11 * sin(3 * a + .8) + .14 * sin(a) - .045 * cos(a))
					* minf(1, row[1] * 2)
				)
			ring.append(Vector3(row[3] + sin(a) * row[1] * f, y, row[4] + cos(a) * row[2] * f))
		if j:
			link(last, ring, col * (.65 + .35 * (1 - k) if !hat else .76 + .24 * k))
		last = ring
	if edge != null:
		for i in n:
			stem([last[i - 1], last[i]], [.005, .005], edge, 5)


func twig(p, d, depth, r):
	var q = p + d * .52 + Vector3(rng.randf_range(-.04, .04), 0, .023)
	var e = p + d
	stem([p, q, e], [r, r * .69, r * .23], wood.lightened(.09), 6)
	if depth:
		twig(q, Vector3(-d.x * .75, .085, rng.randf_range(-.05, .05)), depth - 1, r * .53)
		twig(e, Vector3(d.x * .66, .083, -.03), depth - 1, r * .5)
	elif rng.randf() > .45:
		bead(e, Vector3.ONE * .009, gilt)


func herb(p):
	for i in 11:
		var d = Vector3(
			rng.randf_range(-.06, .06), -rng.randf_range(.07, .19), rng.randf_range(-.04, .04)
		)
		stem([p, p + d * .7, p + d], [.002, .013, .0001], moss * rng.randf_range(.4, 1.15), 4)
	for j in 3:
		bead(p + Vector3(.014 * (j - 1), -.055, .034), Vector3.ONE * .012, Color("b44421"))


func setup(boss: bool):
	boss_mode = boss
	rng.seed = 835 if boss else 762
	if boss:
		scale *= 1.31
	silk = Color("862439") if boss else Color("355536")
	trim = Color("bc543b") if boss else Color("77843c")
	if not _costumes.has(boss):
		_costumes[boss] = _bake()
	_flare.emission_enabled = true
	_flare.emission = Color("ffbb0c")
	_flare.emission_energy_multiplier = 4.
	_flare.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in PIVOTS.size():
		var joint := Node3D.new()
		add_child(joint)
		joint.position = PIVOTS[i]
		_joints.append(joint)
		for layer in 2:
			var mesh: ArrayMesh = _costumes[boss][i][layer]
			if mesh:
				var piece := MeshInstance3D.new()
				piece.mesh = mesh
				if layer == 1:
					piece.material_override = _flare
				joint.add_child(piece)
	_time = randf() * TAU


func animate(stride: float, windup: float, strike: float, delta: float, phase_two: bool):
	_time += delta * 2.4
	_step += delta * stride * 9.5
	_lift = move_toward(_lift, windup, delta * 5.5)
	var sway := sin(_step) * stride
	var breath := sin(_time)
	position.y = .024 + .014 * breath + .047 * absf(sway) + .06 * _lift
	rotation.x = .09 * stride - .09 * _lift + .12 * strike
	rotation.z = .039 * sway
	_joints[Part.ROBE].rotation.y = .13 * sway
	_joints[Part.HEAD].rotation = Vector3(
		.036 * breath - .17 * _lift + .24 * strike, .064 * sin(_time * .52), -.04 * sway
	)
	_joints[Part.PALM].rotation = Vector3(
		-.07 * breath - .19 * sway - .81 * _lift + .28 * strike, .28 * strike, -.23 * _lift
	)
	_joints[Part.STAFF].rotation = Vector3(
		.12 * sway - .49 * _lift + .12 * strike, 0, .44 * _lift - .13 * strike
	)
	_flare.emission = Color("ff5144") if phase_two else Color("ffbb0c")
	_flare.emission_energy_multiplier = 4. + _lift * 12. + strike * 18.


func _select(part: Part):
	_part = part
	st = _surfaces[part][0]
	glow = _surfaces[part][1]


func _bake() -> Array:
	for i in PIVOTS.size():
		var layers = [SurfaceTool.new(), SurfaceTool.new(), false, false]
		for layer in 2:
			layers[layer].begin(Mesh.PRIMITIVE_TRIANGLES)
			layers[layer].set_smooth_group(-1)
		_surfaces.append(layers)
	_select(Part.ROBE)
	var boss = boss_mode
	var w = 1.26 if boss else 1.
	cloth(
		[
			[1.21, .15, .13, 0, 0],
			[.86, .18, .15, 0, 0],
			[.27, .26, .187, 0, -.036],
			[.025, .315, .238, 0, -.047]
		],
		coal.lightened(.045),
		.052,
		.032
	)
	cloth(
		[
			[1.29, .09, .08, 0, 0],
			[1.12, .247, .18, 0, 0],
			[.89, .165, .14, 0, 0],
			[.68, .254, .18, 0, -.02],
			[.32, .374 * w, .29, 0, -.04],
			[.13, .409 * w, .32, 0, -.06]
		],
		silk,
		.065,
		.18,
		false,
		trim.darkened(.32)
	)
	cloth(
		[[.92, .178, .16, 0, 0], [.69, .28, .214, 0, -.01], [.49, .34, .26, 0, -.028]],
		silk.lightened(.06),
		.055,
		.23,
		false,
		trim
	)
	cloth([[1, .19, .157, 0, 0], [.885, .205, .177, 0, 0]], wood, .018, 0, false, gilt)
	for i in 3:
		var pts = []
		for a in 23:
			var t = (a - 11) * .105
			pts.append(Vector3(.222 * sin(t), .96 - .043 * i + .054 * sin(t + i), .197 * cos(t)))
		stem(pts, _filled(23, .008), gilt if i == 0 else bone.darkened(.35))
	herb(Vector3(.133, .884, .174))
	bead(Vector3(-.124, .808, .18), Vector3(.058, .073, .059), wood)
	stem([Vector3(-.124, .869, .18), Vector3(-.124, .891, .18)], [.033, .04], gilt)
	# Hood and face
	_select(Part.HEAD)
	bead(Vector3(0, 1.355, .092), Vector3(.177, .198, .158), coal)
	bead(Vector3(0, 1.343, .177), Vector3(.116, .134, .103), Color("44362b"))
	stem(
		[Vector3(0, 1.376, .264), Vector3(0, 1.314, .33), Vector3(0, 1.287, .323)],
		[.016, .022, .004],
		skin
	)
	stem(
		[
			Vector3(-.039, 1.279, .258),
			Vector3(-.009, 1.273, .265),
			Vector3(.013, 1.276, .265),
			Vector3(.038, 1.269, .257)
		],
		[.002, .004, .005, .001],
		coal
	)
	for side in [-1, 1]:
		_select(Part.HEAD)
		var x = side * .048
		bead(Vector3(x, 1.368, .27), Vector3(.048, .036, .018), coal)
		stem(
			[Vector3(x * .46, 1.363, .288), Vector3(x, 1.37, .292), Vector3(x * 1.61, 1.383, .287)],
			[.002, .013, .001],
			Color("ffcf17"),
			7,
			true
		)
		for i in 9:
			var a = .72 + i * .2
			var p = Vector3(side * .155 * sin(a), 1.47, .11 + .178 * cos(a))
			var d = Vector3(.046 * side, -.16, .038)
			stem(
				[
					p,
					p + d * .7,
					p + d + Vector3(.02 * side, -.052, .022),
					p + d * 1.64 + Vector3(0, -rng.randf_range(.03, .15), .018)
				],
				[.024, .025, .017, .001],
				Color("918366") * rng.randf_range(.38, .9)
			)
		_select(Part.STAFF if side == 1 else Part.PALM)
		var p = Vector3(.184 * side, 1.145, 0)
		var e = Vector3(.324 * side, .937, .058)
		var h = Vector3(.526, 1.13, .266) if side == 1 else Vector3(-.453, 1.034, .363)
		stem([p, e, h], [.108, .109, .061], silk, 12)
		cloth(
			[
				[e.y + .112, .06, .057, e.x, e.z],
				[e.y, .136, .132, e.x, e.z],
				[.63, .122, .11, e.x * 1.14, e.z]
			],
			silk,
			.064,
			.182,
			false,
			trim
		)
		bead(h, Vector3(.056, .058, .051), skin)
		for i in 4:
			var f = h + Vector3(.026 * side, .037 - i * .025, .023)
			var d = (
				Vector3(side * .039, .013, .021)
				if side == 1
				else Vector3(-.06 + i * .031, .04 + .019 * sin(i), .087)
			)
			stem([f, f + d, f + d + Vector3(-.016 * side, -.026, .003)], [.013, .011, .003], skin)
	_select(Part.ROBE)
	cloth(
		[[1.34, .157, .154, 0, .042], [1.23, .292, .198, 0, 0], [1.137, .365, .233, 0, 0]],
		silk.lightened(.07),
		.046,
		.142,
		false,
		trim
	)
	for j in 3:
		var pts = []
		for i in 17:
			var a = (i - 8) * .13
			var p = Vector3(.301 * sin(a), 1.211 - .037 * j - .115 * cos(a * 1.5), .246 * cos(a))
			pts.append(p)
			if i % 2 == 0:
				bead(p, Vector3.ONE * .012, gilt if j != 1 else bone)
		stem(pts, _filled(17, .005), gilt)
	stem(
		[Vector3(0, 1.084, .26), Vector3(0, 1.031, .269), Vector3(0, .95, .264)],
		[.004, .039, .002],
		gilt,
		5
	)
	hat_and_staff()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var result := []
	for layers in _surfaces:
		var pair := [null, null]
		for layer in 2:
			if layers[layer + 2]:
				var surface: SurfaceTool = layers[layer]
				surface.generate_normals()
				surface.set_material(mat)
				pair[layer] = surface.commit()
		result.append(pair)
	_surfaces.clear()
	st = null
	glow = null
	return result


func _filled(count, val):
	var arr = []
	arr.resize(count)
	arr.fill(val)
	return arr


func hat_and_staff():
	_select(Part.HEAD)
	var b = boss_mode
	var radius = .494 if b else .438
	cloth(
		[
			[1.49, .01, .01, 0, .08],
			[1.51, .226, .219, 0, .08],
			[1.483, radius, .375, 0, .08],
			[1.509, radius, .373, 0, .08]
		],
		coal.lightened(.07),
		.016,
		0,
		true,
		trim
	)
	cloth(
		[
			[1.503, radius, .375, 0, .08],
			[1.559, .239, .21, 0, .08],
			[1.69, .166, .158, -.023, .064],
			[1.74, .157, .137, -.02, .057],
			[1.857, .113, .09, .019 if b else -.105, .048],
			[1.964, .065, .06, -.01 if b else -.181, .025],
			[2.09 if b else 1.979, .029, .024, .073 if b else -.29, .023],
			[2.15 if b else 1.933, .001, .001, .166 if b else -.361, .058]
		],
		silk.darkened(.37),
		.043,
		0,
		true
	)
	cloth([[1.662, .192, .174, -.017, .069], [1.58, .24, .212, 0, .08]], wood, .024, 0, true, gilt)
	for i in 12:
		var a = (i - 6) * .38
		var p = Vector3(.232 * sin(a), 1.593, .08 + .207 * cos(a))
		if b:
			twig(p, Vector3(.132 * sin(a), .175 + .126 * abs(sin(a)), .066 * cos(a)), 2, .019)
		bead(p, Vector3.ONE * .015, gilt)
	if !b:
		herb(Vector3(-.234, 1.588, .209))
	_select(Part.STAFF)
	var base = Vector3(.53, 1.1, .266)
	var path = [
		Vector3(.61, .006, .211),
		Vector3(.584, .34, .232),
		Vector3(.551, .49, .227),
		Vector3(.569, .731, .259),
		base,
		Vector3(.51, 1.356, .251),
		Vector3(.597, 1.54, .265),
		Vector3(.634, 1.695, .251),
		Vector3(.74, 1.797, .256),
		Vector3(.827, 1.776, .26),
		Vector3(.858, 1.701, .25)
	]
	stem(path, [.017, .026, .032, .022, .022, .031, .042, .039, .029, .017, .001], wood, 9)
	for i in 3:
		var pts = []
		for j in 48:
			var t = j / 5.
			pts.append(
				(
					path[int(t)].lerp(path[int(t) + 1], fmod(t, 1.))
					+ Vector3(sin(j * .69 + i * 2), 0, cos(j * .69 + i * 2)) * .026
				)
			)
		stem(pts, _filled(48, .007), wood.lightened(.14 * i))
	twig(path[6], Vector3(-.085, .198, -.047), 2, .026)
	twig(path[7], Vector3(.044, .183, -.024), 2, .019)
	herb(path[5])
	var orb = Vector3(.763, 1.562, .26)
	stem([path[8], orb], [.004, .005], gilt)
	bead(orb, Vector3(.047, .075, .047), Color("ffa620"), true)
	for i in 6:
		var d = Vector3(sin(i * PI / 3), 0, cos(i * PI / 3))
		stem(
			[
				orb + Vector3.UP * .1,
				orb + d * .059 + Vector3.UP * .024,
				orb + d * .055 - Vector3.UP * .039,
				orb - Vector3.UP * .113
			],
			[.009, .005, .006, .008],
			gilt
		)
	if b:
		_select(Part.PALM)
		for j in 16:
			var a = j * TAU / 16
			var p = Vector3(-.46 + .15 * cos(a), 1.303 + .15 * sin(a), .435)
			var d = Vector3(cos(a), sin(a), 0)
			var u = Vector3(-sin(a), cos(a), 0)
			stem(
				[p, p + d * .033, p + d * .022 + u * .012, p + d * .012],
				[.002, .002, .002, .002],
				gilt,
				4,
				true
			)
			stem([p - d * .015, p - d * .015 + u * .058 - d * .012], [.0016, .0016], gilt, 4, true)
		bead(Vector3(-.46, 1.303, .435), Vector3(.024, .046, .024), gilt, true)
