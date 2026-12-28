extends Node3D
## The four floors of the Great Keep (castle_dressing.gd puts each floor's things under a child of this node): only the floor the camera is on
## is drawn, and the next one where a stair opens to it. From outside, all of them as long as the camera is near.

const FLOORS := [24.0, 35.0, 46.0, 57.0]
const ROOM := Rect2(-11.2, -95.7, 22.4, 22.4)
const WELLS := [Rect2(-10.6, -96.0, 4.0, 20.0), Rect2(6.6, -96.0, 4.0, 20.0), Rect2(-10.6, -96.0, 4.0, 20.0)]   # the stair between floor i and i + 1

var _t := 0.0
var _homed := {}


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.1
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := to_local(cam.global_position)   # in the open world the castle does not stand at the middle
	for i in get_child_count():
		var c := get_child(i) as Node3D
		var show := shown(p, int(c.get_meta(&"floor", i)))
		if show and not _homed.has(c):
			_homed[c] = true
			_home(c)
		if c.visible != show:
			c.visible = show


## The shaders that go by a stone's place in the castle (soot over the torches, damp along the floor, the vault's stars) are told where it stands.
func _home(root: Node) -> void:
	for n: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [n.material_override]
		var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if mesh:
			for s in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(s))
		for m: Material in mats:
			if m is ShaderMaterial and m.shader and m.shader.code.contains("uniform vec3 home"):
				(m as ShaderMaterial).set_shader_parameter(&"home", global_position)


## Is floor n drawn for a camera at p (castle metres)? tests/castle_sight_check.gd asks this too.
static func shown(p: Vector3, n: int) -> bool:
	var flat := Vector2(p.x, p.z)
	if not (ROOM.grow(1.6).has_point(flat) and p.y > 22.0 and p.y < 76.0):
		return flat.distance_to(ROOM.get_center()) < 90.0
	var at := 0
	for i in 4:
		if p.y > float(FLOORS[i]) - 1.0:
			at = i
	return n == at or (absi(n - at) == 1 and (WELLS[mini(n, at)] as Rect2).grow(5.0).has_point(flat))
