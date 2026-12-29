class_name TitheRocks
extends RefCounted
## The Tithelands' loose rocks: five angular boulders (Poly Haven scans slimmed and repainted by tools/tithe_ground/build.py),
## about 1 m across, standing on their base. Every loose rock in the zone uses them: the scattered ones (PlantScatter
## "rock:<number>"), the solid ones and small stones (Boulder.scanned) and the outcrops by Knight's Gap (outpost.gd).

const DIR := "res://assets/nature/tithe_boulders/"
const COUNT := 5

static var _meshes := {}
static var _points := {}
static var _noise: Texture2D


static func mesh(variant: int) -> ArrayMesh:
	var v := posmod(variant, COUNT)
	if _meshes.is_empty():
		var root := (load(DIR + "tithe_boulders.glb") as PackedScene).instantiate()
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var i := String(mi.name).trim_prefix("boulder_").to_int()
			var m := mi.mesh.duplicate() as ArrayMesh
			m.surface_set_material(0, _material(i))
			_meshes[i] = m
		root.free()
	return _meshes[v]


## The corners of a boulder, for its collision.
static func points(variant: int) -> PackedVector3Array:
	var v := posmod(variant, COUNT)
	if not _points.has(v):
		_points[v] = (mesh(v).create_convex_shape(true, true) as ConvexPolygonShape3D).points
	return _points[v]


static func _material(i: int) -> ShaderMaterial:
	if _noise == null:
		_noise = (load("res://levels/common/materials/terrain_pbr.tres") as ShaderMaterial).get_shader_parameter(&"noise_tex")
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/world/shaders/tithe_rock.gdshader")
	m.set_shader_parameter(&"stone_c", load(DIR + "boulder_%d_color.png" % i))
	m.set_shader_parameter(&"stone_n", load(DIR + "boulder_%d_normal.png" % i))
	m.set_shader_parameter(&"moss_c", load("res://assets/textures_painted/moss/color.png"))
	m.set_shader_parameter(&"noise_tex", _noise)
	return m
