// Overcast sky of the witch-hunter zone: low, heavy, grey-green clouds that drift and boil,
// a moon that only shows as a faint smear behind them. `storm` (0..1) darkens it for rain.
shader_type sky;
uniform bool night = false;

uniform vec3 zenith : source_color = vec3(0.045, 0.055, 0.072);
uniform vec3 horizon : source_color = vec3(0.200, 0.225, 0.255);
uniform vec3 cloud_dark : source_color = vec3(0.060, 0.070, 0.088);
uniform vec3 cloud_light : source_color = vec3(0.270, 0.300, 0.340);
uniform vec3 moon_color : source_color = vec3(0.600, 0.680, 0.800);
uniform float speed = 0.012;
uniform float storm : hint_range(0.0, 1.0) = 0.0;

// No sin(): on the GPU it loses precision and leaves square edges in the clouds.
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		total += noise(p) * amp;
		p = p * 2.03 + vec2(7.1, 3.7);
		amp *= 0.5;
	}
	return total;
}

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon, zenith, smoothstep(0.0, 0.8, up));

	vec2 uv = d.xz / (up + 0.22);
	float t = TIME * speed;
	// Two layers sliding at different speeds, the lower one warped so it rolls.
	vec2 warp = vec2(fbm(uv * 0.9 + vec2(t * 2.0, 4.0)), fbm(uv * 0.9 + vec2(9.0, -t * 1.5)));
	float low = fbm(uv * 1.3 + warp * 1.1 + vec2(t * 5.0, 0.0));
	float high = fbm(uv * 2.6 - vec2(t * 3.0, 1.5) + warp * 0.6);
	float density = low * 0.65 + high * 0.35;
	float mass = smoothstep(0.26 + storm * 0.08, 0.62 - storm * 0.1, density);
	float shade = clamp(fbm(uv * 1.7 + warp * 1.4 + vec2(t * 5.0, 2.0)) * 1.4 - 0.1 + (1.0 - low) * 0.3, 0.0, 1.0);
	vec3 body = mix(cloud_dark, cloud_light, shade);
	body = mix(body, cloud_dark, storm * 0.7);
	col = mix(col, body, mass * 0.94 * smoothstep(0.0, 0.1, up));
	// Cloud cover blends into the haze at the horizon.
	col = mix(col, horizon * (1.0 - storm * 0.5), 1.0 - smoothstep(0.0, 0.16, up));

	if (night && up > 0.16) {
		// Stereographic projection keeps the star field continuous overhead.
		vec2 cell = d.xz / (1.0 + up) * 145.0;
		float seed = hash(floor(cell));
		vec2 offset = vec2(hash(floor(cell) + 9.0), hash(floor(cell) - 7.0));
		float radius = length(fract(cell) - mix(vec2(0.22), vec2(0.78), offset));
		float star = (1.0 - smoothstep(0.01, 0.145, radius)) * smoothstep(0.962, 1.0, seed);
		col += moon_color * star * smoothstep(0.16, 0.42, up) * (1.0 - mass) * (1.0 - storm);
	}
	if (LIGHT0_ENABLED) {
		float close = dot(d, LIGHT0_DIRECTION);
		float thin = 1.0 - mass;
		if (night) {
			float halo = pow(max(close, 0.0), 145.0);
			col += vec3(0.42, 0.48, 1.0) * halo * (0.08 + thin * 0.5) * (1.0 - storm);
		}
		col += moon_color * pow(max(close, 0.0), 40.0) * 0.18 * (0.25 + thin) * (1.0 - storm);
	}
	if (d.y < 0.0) {
		col = mix(horizon * 0.45, vec3(0.030, 0.034, 0.040), clamp(-d.y * 8.0, 0.0, 1.0));
	}
	COLOR = col;
}
