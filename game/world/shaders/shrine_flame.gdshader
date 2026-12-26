shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// The shrine's fire (shrine.tscn): one card that always faces you (it only turns, never tips), painted as a living
// flame: licking tongues over a pale heart, amber going to a dull red at the edges. UV.y = 0 at the tip.

uniform float strength = 1.9;
uniform vec3 heart : source_color = vec3(1.0, 0.87, 0.56);
uniform vec3 amber : source_color = vec3(1.0, 0.53, 0.15);
uniform vec3 edge : source_color = vec3(0.72, 0.13, 0.03);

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
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(at.x * 0.37 + at.z * 0.71) * 40.0;
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	to_eye.y = 0.0;
	vec3 f = length(to_eye) > 0.01 ? normalize(to_eye) : vec3(0.0, 0.0, 1.0);
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	vec3 w = at + r * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) + f * VERTEX.z;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
	VERTEX = (inverse(MODELVIEW_MATRIX) * (VIEW_MATRIX * vec4(w, 1.0))).xyz;
}

void fragment() {
	float t = TIME * 1.15 + seed;
	float y = 1.0 - UV.y;                 // 0 at the coals, 1 at the tip
	float x = UV.x * 2.0 - 1.0;
	// The whole flame sways, more toward the tip, and small gusts run up it.
	x += (soft(vec2(t * 0.8, y * 1.3)) - 0.5) * 0.75 * y * y;
	x += (soft(vec2(x * 1.5 + 7.0, y * 3.2 - t * 2.6)) - 0.5) * 0.55 * smoothstep(0.05, 0.6, y);
	// Body: full just above the coals, narrowing to a point; its height breathes.
	float tall = 0.80 + 0.17 * soft(vec2(t * 1.7, seed));
	float k = clamp(y / tall, 0.0, 1.0);
	float wide = 0.66 * pow(1.0 - k, 0.72) * mix(0.72, 1.0, smoothstep(0.0, 0.22, k));
	float body = 1.0 - abs(x) / max(wide, 0.001);
	// Rising gaps tear the upper half into tongues.
	float tear = soft(vec2(x * 3.6 + seed, y * 4.4 - t * 3.4)) * 0.65 + soft(vec2(x * 8.0, y * 8.5 - t * 5.2)) * 0.35;
	body -= smoothstep(0.25, 1.0, k) * smoothstep(0.3, 0.75, tear) * 1.1;
	float shape = smoothstep(0.0, 0.16, body);
	float heat = clamp(body * (1.15 - 0.95 * k) - 0.22 * (tear - 0.5), 0.0, 1.0);
	vec3 c = mix(edge, amber, smoothstep(0.04, 0.34, heat));
	c = mix(c, heart, smoothstep(0.5, 0.95, heat));
	ALBEDO = c * strength * mix(0.55, 1.0, smoothstep(0.0, 0.4, heat));
	ALPHA = shape * mix(0.55, 0.96, smoothstep(0.0, 0.3, heat)) * smoothstep(0.0, 0.06, y);
}
