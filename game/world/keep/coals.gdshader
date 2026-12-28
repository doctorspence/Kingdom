shader_type spatial;
// Coals and burning logs of the castle's fires: black crust and grey ash with the heat showing in the cracks, breathing slowly. Laid by world position.

uniform float heat = 1.0;       // how much of it glows
uniform float under = 0.0;      // 1: a log, its glow mostly on the underside
uniform float size = 0.055;     // metres from crack to crack

varying vec3 wp;
varying vec3 wn;

vec3 r3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

float soft(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 o = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 w = mix(1.0 - f, f, o);
		a += r3(i + o).x * w.x * w.y * w.z;
	}
	return a;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = wp / size;
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	vec3 near = vec3(0.0);
	float own = 0.0;
	for (int k = 0; k < 27; k++) {
		vec3 o = vec3(float(k % 3), float((k / 3) % 3), float(k / 9)) - 1.0;
		vec3 r = r3(i + o);
		vec3 v = o + r - f;
		float d = dot(v, v);
		if (d < d1) {
			d2 = d1;
			d1 = d;
			near = v;
			own = r.x;
		} else if (d < d2) {
			d2 = d;
		}
	}
	float crack = sqrt(d2) - sqrt(d1);
	float breath = 0.62 + 0.38 * sin(TIME * (0.7 + own) + own * 40.0) * sin(TIME * 0.43 + own * 9.0);
	float hot = smoothstep(0.24, 0.62, soft(wp * 5.0 + vec3(0.0, TIME * 0.08, 0.0)) + 0.25 * (heat - 1.0));
	hot *= mix(1.0, smoothstep(0.35, -0.7, wn.y), under);
	float g = (smoothstep(0.20, 0.0, crack) * 0.45 + 0.8 * smoothstep(0.45, 1.0, own)) * hot * breath * heat;
	float ash = smoothstep(0.25, 0.9, wn.y) * smoothstep(0.35, 0.7, soft(wp * 21.0)) * (1.0 - hot * 0.8);
	ALBEDO = mix(vec3(0.007, 0.006, 0.006), vec3(0.085, 0.078, 0.072), ash);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	EMISSION = mix(vec3(0.75, 0.05, 0.004), vec3(1.0, 0.36, 0.06), smoothstep(0.1, 0.9, g)) * g * 3.2;
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(near, 0.0)).xyz * 0.55 * smoothstep(0.0, 0.5, sqrt(d1)));
}
