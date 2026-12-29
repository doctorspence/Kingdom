extends "res://game/world/mouth/mouth_part.gd"
## The crag round the mouth, out of scanned rock (Poly Haven, CC0, assets/CREDITS.md) graded to one stone: the fractured shelf the
## door is cut through, tall dark masses behind and above it, fallen blocks at the foot, and two carved pieces behind that close the
## opening's sides and fill the gap in the old quarry face (tools/gullet_mouth/rock.py, rock_scans.py).

const SHADER := preload("res://game/world/mouth/rock.gdshader")
const DIR := "res://assets/quarry_mouth/rock/"
const PH := "res://assets/quarry_mouth/polyhaven/"

var _faces := PackedVector3Array()


func build() -> void:
	for n: String in ["core_door", "core_gap"]:
		put(CARVED.shape(DIR + n), Transform3D.IDENTITY, _mat(""))
		_bump_into(DIR + n + "_col.obj", Transform3D.IDENTITY, false)
	put(load(DIR + "shelf_scan.obj"), Transform3D.IDENTITY, _mat("namaqualand_cliff_02", true))
	_bump_into(DIR + "shelf_scan_col.obj", Transform3D.IDENTITY, false)
	_masses()
	_blocks()
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(_faces)
	_shape(sh, Transform3D.IDENTITY)


## `scan`: a Poly Haven name, wearing its own maps; "" for the backing, which wears rock_face_03 by world position.
func _mat(scan: String, holes := false, shade := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.resource_name = "rock_" + scan
	m.set_shader_parameter(&"rock", load(PH + "rock_face_03/rock_face_03_diff.jpg"))
	m.set_shader_parameter(&"rock_n", load(PH + "rock_face_03/rock_face_03_nor.jpg"))
	m.set_shader_parameter(&"rock_r", load(PH + "rock_face_03/rock_face_03_arm.jpg"))
	m.set_shader_parameter(&"pale", load(PH + "rock_08/rock_08_diff.jpg"))
	m.set_shader_parameter(&"pale_n", load(PH + "rock_08/rock_08_nor.jpg"))
	m.set_shader_parameter(&"stains", load(DIR + "stains.png"))
	m.set_shader_parameter(&"carved", false)
	m.set_shader_parameter(&"shade", shade)
	m.set_shader_parameter(&"scan", scan != "")
	if scan != "":
		m.set_shader_parameter(&"scan_c", load(PH + "%s/%s_diff.jpg" % [scan, scan]))
		m.set_shader_parameter(&"scan_n", load(PH + "%s/%s_nor.jpg" % [scan, scan]))
		m.set_shader_parameter(&"scan_r", load(PH + "%s/%s_arm.jpg" % [scan, scan]))
	if holes:
		m.set_shader_parameter(&"holes", true)
		m.set_shader_parameter(&"to_mouth", global_transform.affine_inverse())
	return m


func _bump_into(path: String, xf: Transform3D, holes: bool) -> void:
	var f := (load(path) as Mesh).get_faces()
	var flip := xf.basis.determinant() < 0.0
	for i in range(0, f.size(), 3):
		var a := xf * f[i]
		var b := xf * f[i + 1]
		var c := xf * f[i + 2]
		var mid := (a + b + c) / 3.0
		if holes and absf(mid.x) < 2.0 and mid.y < 3.9:
			continue
		_faces.append_array([a, c, b] if flip else [a, b, c])


static func _at(x: float, y: float, z: float, s: Vector3, yaw: float, tip := 0.0, roll := 0.0) -> Transform3D:
	var b := Basis.from_euler(Vector3(deg_to_rad(tip), deg_to_rad(yaw), deg_to_rad(roll)))
	return Transform3D(b * Basis.from_scale(s), Vector3(x, y, z))


## The tall crag behind the shelf: panels of the mountainside scan (10 x 10.5 m), overlapping into one dark mass from x -14 to +16,
## turned, mirrored and tipped so that no two look alike and no edge runs straight: [x, base y, z of its face, scale, yaw, roll, light copy]
const MASSES := [
	[-10.4, 6.0, 0.15, Vector3(1.0, 1.2, 1.2), 7, -36, false],
	[-3.0, 7.4, 0.15, Vector3(-1.0, 1.15, 1.1), -3, 30, false],
	[5.2, 7.6, 0.8, Vector3(0.95, 1.15, 1.0), 2, -42, false],
	[12.4, 5.6, 0.2, Vector3(-1.0, 1.15, 1.2), -7, 40, false],
	[-7.2, 13.0, 0.3, Vector3(-1.05, 0.85, 1.1), 5, 24, true],
	[1.4, 13.6, 0.3, Vector3(1.05, 0.8, 1.2), -2, -30, true],
	[9.6, 12.6, 0.35, Vector3(-0.95, 0.85, 1.0), -5, 35, true],
	[-13.6, 10.0, 0.1, Vector3(0.75, 0.85, 1.0), 16, -20, true],
	[15.0, 9.6, 0.1, Vector3(0.75, 0.9, 1.0), -18, 22, true],
]


## [x, height of its middle, z of its face, scale, yaw, roll, light copy]
func _masses() -> void:
	var mat := _mat("mountainside", true, 1.35)
	for d: Array in MASSES:
		var mesh: Mesh = load(DIR + ("crag_panel_lo.obj" if d[6] else "crag_panel.obj"))
		var xf := _at(d[0], d[1], d[2], d[3], d[4], 0.0, d[5])
		xf.origin -= xf.basis * Vector3(0.0, 5.26, 0.0)
		put(mesh, xf, mat)
		_bump_into(DIR + "crag_panel_lo.obj", xf, true)


## Fallen and jutting blocks, all of them resting on the ground or bedded in the face:
## scan -> [x, y, z, size (x, y, z), yaw, tip, roll]. y under 3 is height over the ground at the foot.
const BLOCKS := {
	"namaqualand_boulder_03": [
		[-9.6, -0.3, 3.3, Vector3(1.3, 1.3, 1.1), 30, 0, 0], [10.4, -0.3, 3.2, Vector3(1.1, 1.1, 1.0), 250, 0, 0],
		[6.5, 5.9, 1.5, Vector3(1.5, 0.8, 0.8), 8, 0, 0],       # the ledge under the boarded opening
	],
	"namaqualand_boulder_02": [
		[11.8, -0.2, 3.9, Vector3(1.2, 1.2, 1.2), 15, 0, 0], [-11.6, -0.2, 3.9, Vector3(1.2, 1.3, 1.2), 100, 0, 8],
		[6.5, 9.45, 1.0, Vector3(1.5, 1.2, 1.3), 185, 8, 0],     # the brow over the boarded opening
	],
	"namaqualand_boulder_05": [
		[-3.7, -0.1, 1.6, Vector3(0.8, 0.8, 0.8), 80, 0, 0], [4.7, -0.12, 2.3, Vector3(0.9, 0.9, 0.9), 10, 0, 0],
		[-8.3, -0.12, 4.0, Vector3(0.7, 0.7, 0.7), 160, 0, 0], [11.0, -0.12, 5.4, Vector3(1.0, 1.0, 1.0), 300, 0, 0],
	],
	"boulder_01": [
		[7.0, -0.2, 2.5, Vector3(0.8, 0.8, 0.8), 45, 0, 0], [-10.6, -0.25, 4.4, Vector3(0.9, 0.9, 0.9), 100, 0, 10],
		[-13.0, -0.25, 3.0, Vector3(1.6, 1.7, 1.3), 290, 0, 0],
		[4.3, 6.4, 0.7, Vector3(0.85, 2.7, 0.8), 160, 0, 4],     # the recess's sides
		[8.8, 6.2, 0.7, Vector3(0.9, 2.9, 0.8), 20, 0, -5],
	],
}


func _blocks() -> void:
	for n: String in BLOCKS:
		var xfs: Array = []
		for b: Array in BLOCKS[n]:
			var y: float = b[1] if b[1] >= 3.0 else minf(ground(b[0], b[2]), 0.3) + float(b[1])
			var xf := _at(b[0], y, b[2], b[3], b[4], b[5], b[6])
			xfs.append(xf)
			_bump_into(PH + "%s/%s_col.obj" % [n, n], xf, false)
		many(load(PH + "%s/%s.obj" % [n, n]), xfs, _mat(n), 0.0, true)
