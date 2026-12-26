shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, cull_back, shadows_disabled, depth_draw_never;
// A torch on the skyline castle's outer wall, seen from far off: a small living flame, and the uneven warm light it
// throws on the stone around it. Kept dim enough not to bloom, so it reads as fire and never as a lamp.

#include "castle_skyline_depth.gdshaderinc"

uniform float energy = 1.0;
uniform vec3 fire = vec3(1.0, 0.50, 0.17);

varying float seed;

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

void vertex() {
	seed = float(INSTANCE_ID) * 7.31;
	POSITION = skyline_clip(PROJECTION_MATRIX, VIEW_MATRIX, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	// Metres from the torch head: x across, y up.
	vec2 p = (UV - vec2(0.5, 0.62)) * vec2(10.0, -13.0);
	float gust = 0.72 + 0.28 * soft(vec2(TIME * 3.1, seed)) + 0.10 * (soft(vec2(TIME * 9.0, seed + 3.0)) - 0.5);
	// The light on the wall: tallest above the flame, kept on the tower, broken up by the stone, gone before the card's edge.
	vec2 q = p + (vec2(soft(p * 0.7 + seed), soft(p * 0.7 + seed + 20.0)) - 0.5) * 0.9;
	float d = length((q - vec2(0.0, 0.9)) * vec2(1.35, 0.85)) / 4.4;
	float pool = pow(clamp(1.0 - d, 0.0, 1.0), 2.0) * mix(0.72, 1.0, soft(p * 1.6 + seed));
	// The flame: narrow, leaning with the wind, its height never still.
	float tall = 1.35 * mix(0.75, 1.1, soft(vec2(TIME * 4.3, seed + 9.0)));
	float k = clamp(p.y / tall, 0.0, 1.0);
	float lean = (soft(vec2(TIME * 1.7 + p.y * 0.6, seed)) - 0.5) * 0.9 * k;
	float wide = 0.34 * (1.0 - 0.8 * k);
	float flame = smoothstep(wide, wide * 0.35, abs(p.x - lean)) * smoothstep(-0.35, 0.05, p.y) * (1.0 - smoothstep(0.75, 1.0, k));
	ALBEDO = (fire * pool * 0.075 + mix(fire, vec3(1.0, 0.66, 0.30), 0.4) * flame * 0.55) * gust * energy;
}
