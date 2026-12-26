shader_type spatial;
render_mode unshaded, fog_disabled, blend_mul, cull_disabled, shadows_disabled, depth_draw_never;
// A pale break in the cloud behind the keep, so the castle's shape reads. It brightens the sky that is already
// there (a factor above 1), so it is faint grey by day, dim and cold at night, and never a light of its own.
// Drawn at the very back: only sky is behind it.

uniform float gain = 0.9;
uniform vec3 tint = vec3(1.0, 1.02, 1.03);

void vertex() {
	vec4 p = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	p.z = p.w * 0.00000001;
	POSITION = p;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.62)) * vec2(2.0, 2.5);
	float drift = TIME * 0.004;
	float cloud = soft(UV * vec2(9.0, 17.0) + vec2(drift, 0.0)) * 0.6 + soft(UV * vec2(23.0, 41.0) - vec2(drift * 1.7, 0.0)) * 0.4;
	float g = pow(clamp(1.0 - length(p), 0.0, 1.0), 1.5) * mix(0.62, 1.0, cloud);
	ALBEDO = vec3(1.0) + tint * gain * g;
}
