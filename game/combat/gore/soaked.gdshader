shader_type spatial;
// Blood soaked into the skin, cloth and steel next to a cut, laid over the mesh's own material.
// CUSTOM0.x = 1 at the cut, 0 where it ends.
render_mode depth_draw_never, specular_schlick_ggx, shadows_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying float v_soak;

void vertex() {
	v_soak = CUSTOM0.x;
}

void fragment() {
	float n = texture(noise_tex, UV * 5.0).g * 0.6 + texture(noise_tex, UV * 17.0).r * 0.4;
	float a = smoothstep(0.42, 0.60, v_soak * 0.95 + (n - 0.5) * 0.75) * step(0.004, v_soak);
	if (a < 0.01) {
		discard;
	}
	ALBEDO = mix(vec3(0.075, 0.004, 0.004), vec3(0.026, 0.001, 0.001), v_soak);
	ROUGHNESS = 0.45;
	SPECULAR = 0.3;
	ALPHA = a * 0.86;
}
