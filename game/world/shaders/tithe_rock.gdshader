shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The Tithelands' boulders (tithe_rocks.gd): painted stone, moss on whatever faces the sky, earth splashed up round the foot.

uniform sampler2D stone_c : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D moss_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 stone_tint : source_color = vec3(0.86, 0.86, 0.84);
uniform float moss = 0.75;
global uniform float wetness;  // 0 dry .. 1 soaked (DayNight)

varying vec3 wpos;
varying float foot;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	foot = VERTEX.y * length(MODEL_MATRIX[1].xyz);  // metres over the stone's own base
}

void fragment() {
	vec3 nm = texture(stone_n, UV).xyz;
	NORMAL_MAP = nm;
	vec2 t = nm.xy * 2.0 - 1.0;
	float up = (INV_VIEW_MATRIX * vec4(normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL), 0.0)).y;
	float n1 = texture(noise_tex, wpos.xz * 0.35 + wpos.y * 0.21).r;
	float n2 = texture(noise_tex, wpos.xz * 0.06 + 0.4).r;
	vec3 c = texture(stone_c, UV).rgb * stone_tint * (0.85 + 0.3 * n2);
	// Earth round the foot, so the stone sits in the ground and not on it.
	c = mix(c, c * vec3(0.62, 0.5, 0.38), 1.0 - smoothstep(0.05, 0.6, foot + (n1 - 0.5) * 0.5));
	vec3 green = texture(moss_c, wpos.xz * 0.6).rgb * vec3(0.17, 0.18, 0.15);
	float m = smoothstep(0.55, 0.85, up + (n1 - 0.5) * 1.1) * moss;
	c = mix(c, green, m);
	ALBEDO = c * (1.0 - 0.35 * wetness);
	ROUGHNESS = mix(0.93, 0.42, wetness * (1.0 - 0.6 * m));
	SPECULAR = 0.25;
	NORMAL_MAP_DEPTH = 1.0 - 0.5 * m;
}
