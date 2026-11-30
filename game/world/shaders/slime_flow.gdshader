shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
// Thick glowing slime that really runs: slow ropey streaks, brighter gobs riding on them, a wet
// gloss and ragged moving edges. UV.x runs across (0..1), UV.y is the distance along the flow in
// meters (growing downstream). COLOR.a fades the ends. `pool` = a round splash: UV is the disc,
// and it spreads outward from the middle.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.032, 0.075, 0.022);
uniform vec3 body : source_color = vec3(0.14, 0.28, 0.08);
uniform vec3 bright : source_color = vec3(0.34, 0.52, 0.17);
uniform float speed = 0.55;        // meters a second
uniform float glow = 0.4;
uniform float wobble = 0.0;        // how far the surface bulges (falling sheets)
uniform float opacity = 0.95;
uniform bool pool = false;

void vertex() {
	if (wobble > 0.0) {
		float n = textureLod(noise_tex, vec2(UV.x * 0.9, UV.y * 0.55 - TIME * speed * 0.55), 0.0).r;
		VERTEX += NORMAL * (n - 0.5) * wobble * smoothstep(0.0, 0.35, UV.y);
	}
}

void fragment() {
	vec2 uv = vec2(UV.x * 0.8, UV.y * 0.55);
	float across = abs(UV.x * 2.0 - 1.0);
	float run = TIME * speed * 0.55;
	if (pool) {
		vec2 c = UV * 2.0 - 1.0;
		float r = length(c);
		float a = atan(c.y, c.x) / 6.28318;
		uv = vec2(a * 2.0, r * 0.7);
		across = r;
	}
	// The noise drags itself sideways a little, so streaks bend and braid instead of sliding.
	float warp = texture(noise_tex, uv * 0.7 - vec2(0.0, run * 0.35)).r - 0.5;
	float ropes = texture(noise_tex, vec2(uv.x * 2.3 + warp * 0.5, uv.y * 0.65 - run)).r;
	float fine = texture(noise_tex, vec2(uv.x * 4.7 - warp * 0.4, uv.y * 1.5 - run * 1.7) + vec2(0.37, 0.19)).r;
	float gob = texture(noise_tex, vec2(uv.x * 1.7 + 0.61, uv.y * 1.9 - run * 1.25) + vec2(warp * 0.2)).r;
	float thick = clamp(ropes * 0.7 + fine * 0.3, 0.0, 1.0);
	float lit = smoothstep(0.48, 0.72, thick);
	float blob = smoothstep(0.66, 0.80, gob);
	vec3 col = mix(deep, body, smoothstep(0.28, 0.55, thick));
	col = mix(col, bright, max(lit * 0.65, blob));
	// Ragged edges that creep with the flow, rimmed with a darker skin.
	float limit = 0.72 + 0.34 * texture(noise_tex, vec2(UV.x * 0.3, uv.y * 1.3 - run * 1.1) + vec2(0.13, 0.5)).r;
	float shape = 1.0 - smoothstep(limit - 0.14, limit, across);
	col = mix(col, deep, smoothstep(limit - 0.38, limit - 0.1, across) * 0.7);
	ALBEDO = col * 0.7;
	EMISSION = (body * lit * 0.55 + bright * blob * 0.9 + body * 0.12) * glow;
	vec3 n1 = texture(normal_tex, vec2(uv.x * 1.6, uv.y * 0.8 - run)).xyz;
	vec3 n2 = texture(normal_tex, vec2(uv.x * 3.1 + 0.4, uv.y * 1.9 - run * 1.6)).xyz;
	NORMAL_MAP = normalize(vec3(n1.xy + n2.xy - 1.0, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
	ALPHA = clamp(shape * (0.72 + 0.4 * thick) * opacity * COLOR.a, 0.0, 1.0);
}
