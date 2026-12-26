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


const COLUMN_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D puff : filter_linear_mipmap;
uniform float lift = 0.075;
void vertex() {
	// Face the camera, keep the particle's own size.
	mat4 face = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	face = face * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}
void fragment() {
	ALBEDO = vec3(1.0) + vec3(1.0, 1.0, 1.02) * lift * texture(puff, UV).a * COLOR.a;
}
"""


## A thin, slow, leaning column of pale smoke. `lifetime` x speed is its height (about 40 m).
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
	sc.add_point(Vector2(1.0, 1.7))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 2.5
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	# Round 7: a pale thread that lightens the haze behind it a little (never a colour of its own), so it reads as
	# smoke by day, at night and in rain alike. The dark puffs of rounds 4 and 5 read as smudges on the sky.
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = COLUMN_SHADER
	mat.set_shader_parameter("puff", smoke_texture())
	var quad := QuadMesh.new()
	quad.size = Vector2(5.0, 9.0)
	quad.material = mat
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = quad
	p.amount = 32
	p.lifetime = 20.0
	p.preprocess = 20.0
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(100, 60, 50))
	return p


## Smoke materials (far, chimney, wisp) are unshaded so they stay readable against the dark overcast;
## `tint_smoke` darkens them with the night factor so they do not glow in the dark.
static var _smoke_mats: Array = []  # [StandardMaterial3D, Color day_colour, float alpha]
static var _thin_pm: ParticleProcessMaterial
static var _thin_mesh: QuadMesh
static var _wisp_pm: ParticleProcessMaterial
static var _wisp_mesh: QuadMesh


## Called every frame by the owner: smoke is light grey by day, near black-blue at night.
static func tint_smoke(night: float) -> void:
	var dark := Color(0.06, 0.07, 0.1)
	for e: Array in _smoke_mats:
		var c: Color = (e[1] as Color).lerp(dark, clampf(night, 0.0, 1.0) * 0.88)
		(e[0] as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, float(e[2]))


static func _thin_material(alpha: float, tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = smoke_texture()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
	_smoke_mats.append([mat, tint, alpha])
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	return mat


## Shared process material for a thin, stretched, wind-leaning smoke thread. `rise` m/s upward.
static func _thin_process(rise: float, lean: float, alpha: float, grow: float) -> ParticleProcessMaterial:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.1
	pm.direction = Vector3(0.2, 1.0, 0.06).normalized()
	pm.spread = 6.0
	pm.initial_velocity_min = rise * 0.85
	pm.initial_velocity_max = rise * 1.15
	# Wind pushes the thread over as it climbs (same direction as every other smoke here).
	pm.gravity = Vector3(WIND.x * lean, 0.0, WIND.z * lean)
	pm.scale_min = 0.8
	pm.scale_max = 1.2
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.3))
	sc.add_point(Vector2(1.0, grow))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.18
	pm.turbulence_noise_scale = 2.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, alpha), Color(1, 1, 1, alpha * 0.45), Color(1, 1, 1, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	return pm


static func _thin_emitter(pm: ParticleProcessMaterial, mesh: QuadMesh, amount: int, life: float, aabb: AABB) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = mesh
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = aabb
	return p


## Round 3: chimney smoke for a lived-in cottage. Thin, stretched, fading, leaning with the wind.
## Material and process material are shared by every chimney.
static func chimney_smoke() -> GPUParticles3D:
	if _thin_pm == null:
		_thin_pm = _thin_process(0.95, 0.13, 0.5, 2.6)
		_thin_mesh = QuadMesh.new()
		_thin_mesh.size = Vector2(0.65, 1.7)
		_thin_mesh.material = _thin_material(1.0, Color(0.30, 0.29, 0.28))
	return _thin_emitter(_thin_pm, _thin_mesh, 36, 8.0, AABB(Vector3(-3, -1, -3), Vector3(14, 14, 8)))


## Round 3: the cold camp hearth. One faint, slow thread, "put out hours ago".
static func wisp() -> GPUParticles3D:
	if _wisp_pm == null:
		_wisp_pm = _thin_process(0.55, 0.09, 0.45, 2.2)
		_wisp_mesh = QuadMesh.new()
		_wisp_mesh.size = Vector2(0.45, 1.3)
		_wisp_mesh.material = _thin_material(1.0, Color(0.30, 0.29, 0.28))
	return _thin_emitter(_wisp_pm, _wisp_mesh, 24, 8.0, AABB(Vector3(-3, -1, -3), Vector3(12, 10, 8)))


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
