extends RefCounted
## Round 2 item 4: far-off signs of life. Thin chimney smoke columns (one GPUParticles3D each,
## one shared wind) and distant warm lights (one mesh of camera-facing glow cards, one draw call).
## Everything is built in code; no files. The owner is overhaul_lights.gd.

## One wind for every column: metres per second toward +x (east) and a little +z.
const WIND := Vector3(1.1, 0.0, 0.35)

static var _smoke_tex: ImageTexture
static var _glow_tex: ImageTexture


static func _blob(n: int, seed_: int, noisy: float, power: float) -> ImageTexture:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.06
	for y in n:
		for x in n:
			var u := (float(x) + 0.5) / n * 2.0 - 1.0
			var v := (float(y) + 0.5) / n * 2.0 - 1.0
			var r := sqrt(u * u + v * v) * (1.0 + noisy * noise.get_noise_2d(x, y))
			var f := pow(clampf(1.0 - r, 0.0, 1.0), power)
			img.set_pixel(x, y, Color(1, 1, 1, f))
	return ImageTexture.create_from_image(img)


static func smoke_texture() -> ImageTexture:
	if _smoke_tex == null:
		_smoke_tex = _blob(64, 31, 0.35, 1.2)
	return _smoke_tex


static func glow_texture() -> ImageTexture:
	if _glow_tex == null:
		_glow_tex = _blob(48, 7, 0.0, 2.2)
	return _glow_tex


## A thin, slow, leaning column of grey smoke. `lifetime` x speed is its height (about 40 m).
static func smoke_column() -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3
	pm.direction = Vector3(WIND.x * 0.45, 1.0, WIND.z * 0.45).normalized()
	pm.spread = 4.0
	pm.initial_velocity_min = 1.7
	pm.initial_velocity_max = 2.1
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.8
	pm.scale_max = 1.2
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.35))
	sc.add_point(Vector2(1.0, 1.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 2.5
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = smoke_texture()
	mat.albedo_color = Color(0.42, 0.41, 0.4)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = Vector2(8.0, 8.0)
	quad.material = mat
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = quad
	p.amount = 26
	p.lifetime = 20.0
	p.preprocess = 20.0
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(100, 60, 50))
	return p


const CARD_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
uniform sampler2D glow : source_color, filter_linear;
uniform float night = 0.0;
varying vec4 tint;
void vertex() {
	// VERTEX = card centre, NORMAL.xy = corner (-1..1), COLOR = (r, g, b) colour, a = phase
	float ph = COLOR.a * 40.0;
	float flick = 1.0;
	if (UV2.x > 0.5) {
		flick = 0.78 + 0.22 * sin(TIME * 11.0 + ph) * sin(TIME * 6.3 + ph * 1.7);
	}
	tint = vec4(COLOR.rgb * flick * night, 1.0);
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vp.xy += NORMAL.xy * UV2.y;
	POSITION = PROJECTION_MATRIX * vp;
}
void fragment() {
	float a = texture(glow, UV).a;
	ALBEDO = tint.rgb * a;
	ALPHA = a;
}
"""


## Cards: Array of [Vector3 world_pos, Color colour, float size_m, bool flicker, float phase01].
## The mesh sits at the world origin so positions are world positions.
static func card_mesh(cards: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for c: Array in cards:
		var base := verts.size()
		for k in 4:
			var cn: Vector2 = corners[k]
			verts.append(c[0])
			norms.append(Vector3(cn.x, cn.y, 0.0))
			uvs.append(cn * 0.5 + Vector2(0.5, 0.5))
			uv2s.append(Vector2(1.0 if c[3] else 0.0, float(c[2]) * 0.5))
			var col: Color = c[1]
			cols.append(Color(col.r, col.g, col.b, float(c[4])))
		idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	var sh := Shader.new()
	sh.code = CARD_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("glow", glow_texture())
	m.surface_set_material(0, mat)
	return m
