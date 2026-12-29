shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// One soft shaft of hanging dust: a box drawn round a line (game/world/mouth/air.gd). For each pixel, how close the line
// of sight passes to the shaft's axis (a soft round falloff, so there is no edge anywhere), cut off by what is in front.

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 from_point;  // in the box's own metres
uniform vec3 to_point;
uniform float radius = 1.4;
uniform float strength = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.65);

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.103, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	mat4 to_box = inverse(MODEL_MATRIX) * INV_VIEW_MATRIX;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float far = length(seen.xyz / max(seen.w, 0.0000001));
	vec3 eye = (to_box * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 dir = normalize((to_box * vec4(normalize(-VIEW), 0.0)).xyz);
	vec3 axis = to_point - from_point;
	float len = length(axis);
	axis /= len;
	vec3 w = eye - from_point;
	float b = dot(dir, axis);
	float across = max(1.0 - b * b, 0.02);
	float t = max((b * dot(w, axis) - dot(w, dir)) / across, 0.0);
	vec3 p = eye + dir * t;
	float s = dot(p - from_point, axis);
	vec3 off = p - from_point - axis * s;
	float u = s / len;
	float wide = radius * (0.7 + 0.6 * clamp(u, 0.0, 1.0));
	float body = exp(-dot(off, off) / (wide * wide) * 2.2) * min(1.0 / sqrt(across), 2.0);
	body *= smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.6, 1.0, u));
	// Streaks along the shaft, drifting slowly.
	vec3 q = off * 2.2 + vec3(0.0, TIME * 0.05, TIME * 0.03) + axis * s * 0.12;
	if (body < 0.02) {
		discard;
	}
	body = (body - 0.02) * (0.45 + 1.1 * noise(q) * (0.6 + 0.8 * noise(q * 2.7)));
	body *= smoothstep(-0.5 * wide, 0.8 * wide, far - t) * smoothstep(0.5, 4.0, t);
	// Broken into drifting patches, so it reads as dust and never as a solid bar.
	float patches = noise(off * 0.8 + axis * s * 0.45 + vec3(TIME * 0.03, -TIME * 0.02, 0.0));
	body *= 0.15 + 1.7 * smoothstep(0.25, 0.8, patches);
	ALBEDO = tint * body * strength;
}
