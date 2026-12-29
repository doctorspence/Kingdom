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
		put(CARVED.shape(DIR + n), Transform3D.IDENTITY, _mat("", 0.8), 0.0, false)
		_bump_into(DIR + n + "_col.obj", Transform3D.IDENTITY)
	put(load(DIR + "shelf.obj"), Transform3D.IDENTITY, _mat("namaqualand_cliff_02", 0.74))
	put(load(DIR + "crag.obj"), Transform3D.IDENTITY, _mat("namaqualand_cliff_02", 0.55), 0.0, false)   # (behind the shelf: its shade falls on nothing you see)
	put(load(DIR + "crag_far.obj"), Transform3D.IDENTITY, _mat("mountainside", 1.2), 0.0, false)
	_bump_into(DIR + "rock_col.obj", Transform3D.IDENTITY)
	_blocks()
	if not "rawcol" in OS.get_cmdline_user_args():
		return   # (walls.gd lays one closed skin over both: quarry_col.obj)
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(_faces)
	_shape(sh, Transform3D.IDENTITY)


## `scan`: a Poly Haven name, wearing its own maps; "" for the backing, which wears rock_face_03 by world position.
func _mat(scan: String, shade := 1.0) -> ShaderMaterial:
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
	m.set_shader_parameter(&"tint", Color(0.97, 0.985, 1.0))   # greyer under the warm sun
	m.set_shader_parameter(&"scan", scan != "")
	if scan != "":
		m.set_shader_parameter(&"scan_c", load(PH + "%s/%s_diff.jpg" % [scan, scan]))
		m.set_shader_parameter(&"scan_n", load(PH + "%s/%s_nor.jpg" % [scan, scan]))
		m.set_shader_parameter(&"scan_r", load(PH + "%s/%s_arm.jpg" % [scan, scan]))
	return m


func _bump_into(path: String, xf: Transform3D) -> void:
	var f := (load(path) as Mesh).get_faces()
	var flip := xf.basis.determinant() < 0.0
	for i in range(0, f.size(), 3):
		var a := xf * f[i]
		var b := xf * f[i + 1]
		var c := xf * f[i + 2]
		_faces.append_array([a, c, b] if flip else [a, b, c])


static func _at(x: float, y: float, z: float, s: Vector3, yaw: float, tip := 0.0, roll := 0.0) -> Transform3D:
	var b := Basis.from_euler(Vector3(deg_to_rad(tip), deg_to_rad(yaw), deg_to_rad(roll)))
	return Transform3D(b * Basis.from_scale(s), Vector3(x, y, z))


## Fallen and jutting blocks, all of them resting on the ground or bedded in the face:
## scan -> [x, y, z, size (x, y, z), yaw, tip, roll]. y under 3 is height over the ground at the foot.
const BLOCKS := {
	"namaqualand_boulder_03": [
		[-9.6, -0.3, 3.6, Vector3(1.3, 1.3, 1.1), 30, 0, 0], [10.4, -0.3, 3.4, Vector3(1.1, 1.1, 1.0), 250, 0, 0],
	],
	"namaqualand_boulder_02": [
		[11.8, -0.2, 4.1, Vector3(1.2, 1.2, 1.2), 15, 0, 0], [-11.6, -0.2, 4.2, Vector3(1.2, 1.3, 1.2), 100, 0, 8],
		[6.5, 9.4, 0.75, Vector3(1.55, 1.1, 1.0), 185, 6, 0],     # the brow over the boarded opening
	],
	"namaqualand_boulder_05": [
		[-3.7, -0.1, 1.9, Vector3(0.8, 0.8, 0.8), 80, 0, 0], [4.7, -0.12, 2.5, Vector3(0.9, 0.9, 0.9), 10, 0, 0],
		[-8.3, -0.12, 4.3, Vector3(0.7, 0.7, 0.7), 160, 0, 0], [11.0, -0.12, 5.4, Vector3(1.0, 1.0, 1.0), 300, 0, 0],
	],
	"boulder_01": [
		[7.0, -0.2, 2.7, Vector3(0.8, 0.8, 0.8), 45, 0, 0], [-10.6, -0.25, 4.8, Vector3(0.9, 0.9, 0.9), 100, 0, 10],
		[-13.0, -0.25, 3.2, Vector3(1.6, 1.7, 1.3), 290, 0, 0],
		[4.45, 6.3, 0.55, Vector3(0.8, 2.8, 0.7), 160, 0, 3],     # the recess's sides, standing on the shelf's top
		[8.6, 6.3, 0.55, Vector3(0.85, 2.9, 0.7), 20, 0, -4],
	],
}


func _blocks() -> void:
	for n: String in BLOCKS:
		var xfs: Array = []
		for b: Array in BLOCKS[n]:
			var y: float = b[1] if b[1] >= 3.0 else minf(ground(b[0], b[2]), 0.3) + float(b[1])
			var xf := _at(b[0], y, b[2], b[3], b[4], b[5], b[6])
			xfs.append(xf)
			_bump_into(PH + "%s/%s_col.obj" % [n, n], xf)
		many(load(PH + "%s/%s.obj" % [n, n]), xfs, _mat(n, 0.74), 0.0, true)
