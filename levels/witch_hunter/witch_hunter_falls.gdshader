shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled, diffuse_lambert_wrap;
// Witch-hunter zone copy of game/world/shaders/cave_waterfall.gdshader: the streaks fade
// to a cold grey-blue "foam" colour instead of pure white, so the falls stop glowing like
// white cards across the dark valley.
// A waterfall sheet: falls and fans out from the lip, streaky white water with thin
// transparent gaps, fading at the edges. UV.y runs 0 at the lip to 1 at the base.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float speed = 1.5;
uniform vec3 tint : source_color = vec3(0.72, 0.88, 0.96);
uniform float phase = 0.0;        // shifts the streak pattern so a second layer does not copy the first
uniform float alpha_scale = 1.0;
uniform vec3 foam : source_color = vec3(1.0);

void vertex() {
	float t = UV.y;
	VERTEX.z -= t * t * 0.55 + 0.05 * sin(TIME * 3.0 + t * 18.0 + VERTEX.x * 4.0) * t;
}

void fragment() {
	float a = texture(noise_tex, vec2(UV.x * 1.6 + phase, UV.y * 0.45 - TIME * speed * 0.3)).r;
	float b = texture(noise_tex, vec2(UV.x * 3.3 + 0.31 + phase * 1.7, UV.y * 0.9 - TIME * speed * 0.62)).r;
	float c = texture(noise_tex, vec2(UV.x * 6.1 + 0.77 + phase * 2.3, UV.y * 1.7 - TIME * speed)).r;
	float streak = smoothstep(0.32, 0.82, a * 0.45 + b * 0.35 + c * 0.3);
	float edge = smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x);
	float lip = smoothstep(0.0, 0.03, UV.y);
	float spray = smoothstep(0.82, 1.0, UV.y);
	ALBEDO = mix(tint * 0.55, foam, clamp(streak + spray * 0.4, 0.0, 1.0));
	ROUGHNESS = 0.35;
	NORMAL = VIEW;
	ALPHA = clamp((0.22 + 0.7 * streak + spray * 0.25) * edge * lip * alpha_scale, 0.0, 0.92);
}
