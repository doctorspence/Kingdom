extends Node3D
## One part of the Gullet's mouth (art pass 2026-12-29; brief: docs/gullet_mouth/BRIEF.md). quarry_adit.gd adds each part once
## the ground is known and calls build(). Local metres of the mouth: +z points out of the cliff over the quarry floor, +x is to the
## right as you walk up to it, y 0 is the floor at the doorway. World = (-169 + z, 12 + y, -98 - x).

const CARVED := preload("res://game/world/keep/carved.gd")

var terrain: SculptedTerrain
var _body: StaticBody3D


func build() -> void:
	pass


## Height of the ground at a local x, z.
func ground(x: float, z: float) -> float:
	if terrain == null:
		return 0.0
	return terrain.height_at(-169.0 + z, -98.0 - x) - 12.0


## Nothing you can bump into may touch these: the way in, the walk lines and the places where enemies stand.
func free_of_ways(x: float, z: float, r := 0.5) -> bool:
	if absf(x) < 2.6 + r and z > -1.0:   # the way to the door, straight out
		return false
	for c: Vector3 in [Vector3(8, 6, 2.6), Vector3(0, 21, 5.0), Vector3(-12.5, 19, 2.5)]:   # hounds, marauders, the ladder's foot
		if Vector2(x - c.x, z - c.y).length() < c.z + r:
			return false
	return true


## One mesh, one place. `reach`: metres from which it is no longer drawn (0 = DistanceCull decides by size).
func put(m: Mesh, xf: Transform3D, mat: Material = null, reach := 0.0, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = xf
	mi.material_override = mat
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## The same mesh in many places, drawn in one go.
func many(m: Mesh, xfs: Array, mat: Material = null, reach := 60.0, shadow := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xfs.size()
	var rows := PackedFloat32Array()
	for xf: Transform3D in xfs:
		for r in 3:
			rows.append_array([xf.basis.x[r], xf.basis.y[r], xf.basis.z[r], xf.origin[r]])
	mm.buffer = rows
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## A box you bump into, true to the size of what is drawn there.
func solid(xf: Transform3D, size: Vector3) -> void:
	var sh := BoxShape3D.new()
	sh.size = size
	_shape(sh, xf)


## A mesh's own shape as something you bump into (rock). Give a light mesh: a few thousand triangles at most.
func solid_mesh(m: Mesh, xf: Transform3D) -> void:
	_shape(m.create_trimesh_shape(), xf)


func _shape(sh: Shape3D, xf: Transform3D) -> void:
	if _body == null:
		_body = StaticBody3D.new()
		add_child(_body)
	var cs := CollisionShape3D.new()
	cs.shape = sh
	cs.transform = xf
	_body.add_child(cs)
