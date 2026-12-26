extends Node3D
## Highcrown as you see it from far off (docs/tithelands_overhaul/ROUND7_PLAN.md, section 1): the backdrop castle
## (highcrown_art.gd) melted into a few meshes and drawn as a dark shape standing in the
## mist, so it shows the way north from the first step. It ignores the fog that hides the real walls.
##
## - Far away it is drawn larger than life (FAR_SCALE) and shrinks to its true size as you walk up to it; it never
##   gets smaller in the picture on the way.
## - It stays up after realm.gd has swapped the backdrop for the real castle (which is still lost in the fog then)
##   and fades out as the real walls come out of the mist, around Knight's Gap.
## - It sits under a plain Node, so hiding the backdrop doesn't hide it, and it places itself.
##
## The only light on it is torches on the outer walls (highcrown_art.gd, wall_torches), burning from dusk to dawn.
##
## Looks only: five draws, no collision, no shadows.

const STONE := preload("res://game/world/shaders/castle_skyline.gdshader")
const DEPTH := preload("res://game/world/shaders/castle_skyline_depth.gdshader")
const TORCH := preload("res://game/world/shaders/castle_skyline_torch.gdshader")
const GLOW := preload("res://game/world/shaders/castle_skyline_glow.gdshader")

## Drawn this much larger than life from FAR_AT metres (to the south front) and beyond, true size from TRUE_AT.
const FAR_SCALE := 1.6
const FAR_AT := 440.0
const TRUE_AT := 280.0   # before SHOW_AT, or its lights stand beside the real ones
## Full strength from this far, gone at this distance (metres to the south front).
const SHOW_AT := 260.0
const GONE_AT := 120.0
## The walls come out of the mist between these heights (metres above the castle's foot, true size).
const FOOT := 4.0
const HEAD := 52.0
## How much of the haze is left on the walls: by day, at night, and what rain changes.
const DARK_DAY := 0.42
const DARK_NIGHT := 0.3
const RAIN_LIFT := -0.04
## The slightly paler cloud behind the keep, just enough that its outline reads (never a glow: owner, 2026-12-26).
const GLOW_DAY := 0.3
const GLOW_NIGHT := 0.35
const GLOW_RAIN := 0.95
const GLOW_SIZE := Vector2(1500.0, 620.0)
## One torch and the light it throws on the wall around it (metres, the backdrop's own size).
const TORCH_SIZE := Vector2(10.0, 13.0)

## Metres further off that it bows out. The opening cinematic thins the fog, so the real walls show from further
## away there, and the two castles would stand in the picture together (intro_look.gd sets it, 0 in the game).
static var stand_back := 0.0

var strength := 0.0     # how much of it shows right now (tests read this)
var size_now := 1.0

var _base: Transform3D  # the backdrop's own place and size
var _backdrop: Node3D   # the backdrop's own meshes: drawn only when this isn't covering for them
var _stone := ShaderMaterial.new()
var _depth := ShaderMaterial.new()
var _torch := ShaderMaterial.new()
var _torches: MultiMeshInstance3D
var _glow := ShaderMaterial.new()
var _glow_quad: MeshInstance3D
var _clock: DayNight


## Make it from the backdrop's finished meshes. `lit` are the materials that are lights, not stone; `torches` stand
## on the south faces.
func build(backdrop: Node3D, base: Transform3D, lit: Array[Material], torches: Array[Vector3]) -> void:
	_backdrop = backdrop
	_base = base
	# Drawn before every other see-through thing (flames, rain, mist, clouds, stars), so it never darkens those.
	_depth.shader = DEPTH
	_depth.render_priority = -7
	_stone.shader = STONE
	_stone.render_priority = -6
	_depth.next_pass = _stone
	_glow.shader = GLOW
	_glow.render_priority = -8
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for c in backdrop.get_children():
		var g := c as GeometryInstance3D
		if g is MultiMeshInstance3D:   # the battlements: the same batch again
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = (g as MultiMeshInstance3D).multimesh
			mmi.transform = g.transform
			_add(mmi, _depth)
		elif g is MeshInstance3D and not lit.has(g.material_override):
			var src := (g as MeshInstance3D).mesh.surface_get_arrays(0)
			var first := verts.size()
			verts.append_array(g.transform * (src[Mesh.ARRAY_VERTEX] as PackedVector3Array))
			norms.append_array(Transform3D(g.transform.basis.inverse().transposed(), Vector3.ZERO) * (src[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			for i in (src[Mesh.ARRAY_INDEX] as PackedInt32Array):
				idx.append(first + i)
	for i in norms.size():
		norms[i] = norms[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var walls := ArrayMesh.new()
	walls.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Walls"
	mi.mesh = walls
	_add(mi, _depth)
	_torch.shader = TORCH
	_torch.render_priority = -5
	var card := QuadMesh.new()
	card.size = TORCH_SIZE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = card
	mm.instance_count = torches.size()
	for i in torches.size():
		mm.set_instance_transform(i, Transform3D(Basis(), torches[i]))
	_torches = MultiMeshInstance3D.new()
	_torches.name = "Torches"
	_torches.multimesh = mm
	_add(_torches, _torch)
	_glow_quad = MeshInstance3D.new()
	_glow_quad.name = "Glow"
	var quad := QuadMesh.new()
	quad.size = GLOW_SIZE
	_glow_quad.mesh = quad
	_glow_quad.top_level = true
	_add(_glow_quad, _glow)
	_glow_quad.global_position = _base * Vector3(4.0, 70.0, -64.0) + Vector3(0.0, 0.0, -300.0)
	visible = false


func _add(g: GeometryInstance3D, mat: Material) -> void:
	g.material_override = mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	g.extra_cull_margin = 1500.0   # parts of it stand past the camera's draw distance
	add_child(g)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _backdrop == null:
		return
	var from := cam.global_position
	# Metres to the south front (its middle; beyond the wall counts as there).
	var d := Vector2(from.x - _base.origin.x, maxf(from.z - _base.origin.z, 0.0)).length()
	strength = smoothstep(GONE_AT + stand_back, SHOW_AT + stand_back, d) * (1.0 - clampf(DayNight.cave * 2.0, 0.0, 1.0))
	visible = strength > 0.004
	# The backdrop's own fogged walls are only worth drawing while this one is fading.
	_backdrop.visible = strength < 0.996
	if not visible:
		return
	size_now = lerpf(1.0, FAR_SCALE, clampf((d - TRUE_AT) / (FAR_AT - TRUE_AT), 0.0, 1.0))
	global_transform = _base.scaled_local(Vector3.ONE * size_now)
	var y := _base.origin.y
	_stone.set_shader_parameter(&"foot", y + FOOT * size_now)
	_stone.set_shader_parameter(&"head", y + HEAD * size_now)
	_stone.set_shader_parameter(&"strength", strength)
	# Depth is squeezed behind this distance: a little in front of the nearest wall.
	var ahead := -(cam.global_transform.affine_inverse() * (global_transform * Vector3(0.0, 9.0, 12.0))).z
	var edge := maxf(minf(ahead, d) - 10.0, 60.0)
	for m: ShaderMaterial in [_depth, _stone, _torch]:
		m.set_shader_parameter(&"near_edge", edge)
	if _clock == null or not is_instance_valid(_clock):
		_clock = get_tree().get_first_node_in_group(&"day_night") as DayNight
	var night := DayNight.night
	var wet := _clock.rain_amount if _clock else 0.0
	_stone.set_shader_parameter(&"dark", lerpf(DARK_DAY, DARK_NIGHT, night) + RAIN_LIFT * wet * (1.0 - night))
	_torches.visible = night > 0.01
	_torch.set_shader_parameter(&"energy", night * strength)
	_glow.set_shader_parameter(&"gain", lerpf(GLOW_DAY, GLOW_NIGHT, night) * lerpf(1.0, GLOW_RAIN, wet) * strength)
