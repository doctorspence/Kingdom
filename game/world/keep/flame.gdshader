shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// Fire for the castle: one sheet a flame, turned to the eye (castle_dressing.gd, _k_flame). UV: the sheet's corner (0..1 across, 0 foot .. 1 top),
// UV2: the flame's height and width in metres. Small ones (candles) stand still as a drop with a blue foot; big ones climb and tear.

uniform float power = 1.0;

varying vec2 q;            // half-widths across, heights up
varying flat vec3 kind;    // its own number 0..1, how big (0 candle .. 1 log fire), how fast it climbs

float rnd(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float h = UV2.x;
	float w = UV2.y;
	vec3 foot = (MODEL_MATRIX * vec4(VERTEX - vec3((UV.x - 0.5) * w, UV.y * h, 0.0), 1.0)).xyz;
	vec3 eye = CAMERA_POSITION_WORLD - foot;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), normalize(eye)) + INV_VIEW_MATRIX[0].xyz * 0.05);
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.3));
	kind = vec3(fract(dot(foot, vec3(1.731, 3.117, 2.373))), smoothstep(0.24, 0.62, h), 0.0);
	kind.z = mix(1.0, 1.55 / sqrt(max(h, 0.3)), kind.y);
	float small = 1.0 - smoothstep(0.24, 0.30, h);
	q = mix(vec2((UV.x - 0.5) * 5.0, UV.y * 1.6 - 0.15), vec2((UV.x - 0.5) * 14.0, UV.y * 3.4 - 1.2), small);
	float grow = 1.0 + small * clamp((length(eye) - 4.0) * 0.06, 0.0, 1.0);   // a candle far off still shows as a point of fire
	h *= grow;
	w *= grow;
	vec3 p = foot + right * q.x * w * 0.5 + up * q.y * h + normalize(eye) * w * 0.15;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	float big = kind.y;
	float s = kind.x * 57.0;
	float t = TIME * (0.9 + 0.2 * kind.x) + s;
	float y = q.y;
	float up = max(y, 0.0);
	float climb = t * kind.z;
	// It leans and swings from its foot; bigger ones roll as they climb.
	float x = q.x - (noise(vec2(t * 1.3, s)) - 0.5) * up * up * mix(0.7, 1.3, big);
	x -= (noise(vec2(up * 2.6 - climb * 2.2, s + 3.0)) - 0.5) * smoothstep(0.0, 0.8, up) * mix(0.16, 1.5, big);
	float n = noise(vec2(x * 1.5 + s, up * 3.0 - climb * 3.0)) * 0.62 + noise(vec2(x * 3.6 - s, up * 6.5 - climb * 4.6)) * 0.38;
	float reach = mix(0.95 + 0.1 * noise(vec2(t * 3.0, s + 9.0)), 0.62 + 0.62 * noise(vec2(x * 1.25 + s, climb * 1.1)), big);
	float yy = up / reach;
	float drop = sqrt(clamp(yy * 1.15, 0.0, 1.0)) * pow(clamp(1.0 - yy, 0.0, 1.0), 0.85) * 1.75;
	float fire = (0.55 + 0.45 * smoothstep(0.0, 0.22, yy)) * pow(clamp(1.06 - yy, 0.0, 1.1), 0.75) * 1.12;
	float body = mix(drop, fire, big) - abs(x);
	body += (n - 0.5) * 1.7 * smoothstep(0.02, 0.7, up) * big;
	body -= smoothstep(0.42, 0.75, noise(vec2(x * 2.1 - s, up * 4.2 - climb * 3.4))) * smoothstep(0.3, 1.0, yy) * 0.9 * big;   // torn off tongues
	float foot = smoothstep(-0.13, 0.03, y);
	float edge = smoothstep(0.0, mix(0.22, 0.20, big), body) * foot * mix(1.0, smoothstep(2.45, 1.9, abs(q.x)) * smoothstep(1.44, 1.25, y), big);
	float heat = smoothstep(0.02, mix(0.62, 0.85, big), body) * mix(1.0, mix(0.9, 0.5, big), smoothstep(0.35, 1.1, yy));
	heat *= mix(1.0, 0.45 + 1.0 * n, big);
	vec3 col = mix(vec3(0.85, 0.085, 0.006) * 0.9, vec3(1.0, 0.27, 0.03) * 1.7, smoothstep(0.02, 0.40, heat));
	col = mix(col, vec3(1.0, 0.50, 0.13) * 2.0, smoothstep(0.36, 0.98, heat));
	// The foot: blue and thin, the dark wick showing through a candle's.
	float low = (1.0 - smoothstep(0.02, mix(0.30, 0.16, big), up)) * mix(1.0, 0.7, big);
	col = mix(col, vec3(0.035, 0.11, 0.55) * 0.9, low * mix(0.92, 0.65, big));
	col *= mix(vec3(1.0), vec3(0.78, 0.62, 0.45), big);   // a big fire is orange, not white
	float thick = mix(0.25, 0.92, heat) * (1.0 - 0.6 * low);
	float ring = dot(vec2(q.x * 0.143, (y - 0.5) * 0.588), vec2(q.x * 0.143, (y - 0.5) * 0.588));
	vec3 aura = vec3(1.0, 0.36, 0.08) * 0.16 * pow(max(1.0 - ring, 0.0), 5.0) * (1.0 - smoothstep(0.0, 0.1, big));   // a candle's own small glow
	ALBEDO = (col * edge + aura) * power;
	ALPHA = clamp(edge * thick, 0.0, 1.0);
}
