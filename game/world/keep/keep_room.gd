extends RefCounted
## What the rooms of the Great Keep share (game/world/keep/k*.gd): each extends this and fills in build().
## Everything made here is put under the floor's own node, so a floor nobody can see costs nothing (keep_floors.gd).
## `d` is the castle's furnisher (castle_dressing.gd): its helpers draw into one mesh per material (d._box, d._k_beam, d._cylinder, d._lathe ...)
## and d._k_lamp / d._k_torch / d._k_brazier make the flickering lights.

const CARVED := preload("res://game/world/keep/carved.gd")
const MASON := preload("res://game/world/stone_craft.gd")
const OAK := preload("res://game/world/oak_craft.gd")

var d: Node3D             # CastleDressing
var root: Node3D          # this floor's node
var inner: Rect2          # the room on the ground (x, z)
var fy: float             # the floor's height
var ceil_y: float
var holes: Array          # [[floor height, Rect2]]: where stairs come up


func build() -> void:
	pass


## True where a thing with this footprint leaves the walk lines free. Ask before anything solid; always true-to-size.
func ok(c: Vector2, half: Vector2) -> bool:
	return d._k_ok(c, half)


## A box you bump into (nothing drawn).
func solid(xf: Transform3D, size: Vector3) -> void:
	d._collision_box(xf, size)


## One mesh, one place. `reach`: metres from which it is no longer drawn (0 = always).
func put(m: Mesh, xf: Transform3D, mat: Material = null, reach := 0.0, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = xf
	mi.material_override = mat
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


## The same mesh in many places, drawn in one go (anything that stands there four times or more).
func many(m: Mesh, xfs: Array, mat: Material = null, reach := 0.0, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xfs.size()
	var rows := PackedFloat32Array()   # set as one buffer: kept even where nothing is drawn (the headless checks read it back)
	for xf: Transform3D in xfs:
		for r in 3:
			rows.append_array([xf.basis.x[r], xf.basis.y[r], xf.basis.z[r], xf.origin[r]])
	mm.buffer = rows
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


## A sculpted piece (tools/keep/sculpt.py), by its name without the ending; `looks`: see carved.gd.
func carved(name: String, xf: Transform3D, looks := {}, reach := 0.0) -> MeshInstance3D:
	return put(CARVED.shape(name), xf, CARVED.look(name, looks), reach)


func carved_many(name: String, xfs: Array, looks := {}, reach := 0.0) -> MultiMeshInstance3D:
	return many(CARVED.shape(name), xfs, CARVED.look(name, looks), reach)


## Upright at `at`, its front (+z) turned toward `n` (x, z).
func facing(at: Vector3, n: Vector2, scale := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(n.x, n.y)).scaled(Vector3.ONE * scale), at)
