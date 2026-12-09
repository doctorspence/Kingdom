extends RefCounted
## Tithelands round 3, T2: rain pools in the terrain hollows of relief.gd (visual only, no collision).
## One MultiMesh (one draw call). The water surface rises with the global `wetness` (0 dry .. 1 soaked): dry, nothing
## shows; as it rains the hollows fill from the bottom, the shoreline following the real ground.

const Relief := preload("res://levels/tithelands/overhaul/r3_ground/relief.gd")

const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
global uniform float wetness;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 wpos;
varying float fill;

void vertex() {
	// INSTANCE_CUSTOM.x = hollow depth (m). The surface rises 70 % of the depth as it soaks.
	float f = smoothstep(0.08, 1.0, wetness);
	fill = f;
	VERTEX.y += INSTANCE_CUSTOM.x * 0.7 * f + 0.004;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	v.xyz /= v.w;
	float under = clamp((-v.z - (-VERTEX.z)) / 0.1, 0.0, 1.0);   // 0 where the ground meets the water: soft shore
	vec2 t = TIME * vec2(0.012, 0.009);
	float r1 = texture(noise_tex, wpos.xz * 0.8 + t).r;
	float r2 = texture(noise_tex, wpos.xz * 0.8 + vec2(0.37, 0.11) - t).r;
	NORMAL_MAP = vec3(0.5 + (r1 - 0.5) * 0.6, 0.5 + (r2 - 0.5) * 0.6, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = vec3(0.035, 0.03, 0.025);
	ROUGHNESS = 0.14;
	SPECULAR = 0.3;
	float rn = texture(noise_tex, wpos.xz * 0.3 + 0.5).r;
	float rim = 1.0 - smoothstep(0.55, 0.95, length(UV * 2.0 - 1.0) * (0.72 + 0.6 * rn));   // ragged, never a hard disc edge
	ALPHA = (0.15 + 0.6 * smoothstep(0.1, 0.6, under)) * smoothstep(0.02, 0.18, fill) * rim;
}
"""


## Builds the pools under `parent`. Returns the number of puddles.
static func build(terrain: ZoneTerrain, parent: Node3D) -> int:
	var noise := FastNoiseLite.new()
	noise.seed = 8812
	noise.frequency = 0.02
	noise.fractal_octaves = 3
	var img := noise.get_seamless_image(256, 256, false)
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("noise_tex", tex)
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = Relief.HOLLOWS.size()
	var i := 0
	for hp: Array in Relief.HOLLOWS:
		var x: float = hp[0]
		var z: float = hp[1]
		var r: float = hp[3]
		# the bottom of the hollow: the lowest ground within its radius
		var y0 := INF
		for k in 9:
			var a := TAU * k / 8.0
			var rr := 0.0 if k == 8 else r * 0.5
			y0 = minf(y0, terrain.height_at(x + cos(a) * rr, z + sin(a) * rr))
		var basis := Basis(Vector3.UP, float(i) * 1.7).scaled(Vector3(r * 1.25, 1.0, r * 1.05))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(x, y0, z)))
		mm.set_instance_custom_data(i, Color(hp[2], 0.0, 0.0, 0.0))
		i += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "RainPools"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 110.0
	mmi.visibility_range_end_margin = 15.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)
	return i
