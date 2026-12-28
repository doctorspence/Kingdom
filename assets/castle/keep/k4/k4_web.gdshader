shader_type spatial;
// The painted cells of the Throne Hall's vault. UV in metres on the web; UV2.x = metres to the nearest rib, UV2.y = metres along it;
// COLOR.r = 1: night blue with gilt stars (the great star), 0: ivory, with the masonry drawn on it in red. The rest is what 80 years of candles do.

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 blue : source_color = vec3(0.20, 0.32, 0.56);
uniform vec3 ivory : source_color = vec3(0.84, 0.79, 0.67);
uniform vec3 red : source_color = vec3(0.56, 0.17, 0.15);
uniform vec3 gold : source_color = vec3(0.93, 0.72, 0.38);
uniform float shine = 0.5;

uniform vec3 home = vec3(0.0);   // where the castle stands in the world (keep_floors.gd)
varying vec3 wp;
varying flat vec2 seed;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - home;
	seed = floor(MODEL_MATRIX[0].xz * 7.0 + 0.5);
}

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float edge(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

void fragment() {
	vec2 p = UV;
	float aa = max(max(fwidth(p.x), fwidth(p.y)), 1e-4) * 0.8;
	vec3 big = texture(macro, wp.xz / 9.0 + wp.y * 0.05).rgb;
	vec3 mid = texture(macro, wp.xz / 2.1 + wp.y * 0.11).rgb;
	vec3 fine = texture(stone, p / 1.7).rgb;
	float grain = dot(fine, vec3(0.6));
	vec3 col;
	float gilt = 0.0;
	if (COLOR.r > 0.5) {
		col = blue * mix(0.55, 1.35, smoothstep(0.2, 0.8, big.b * 0.6 + mid.r * 0.4));
		float cell = 0.66;
		vec2 g = p / cell;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 id = floor(g);
		vec2 j = vec2(h1(id + seed), h1(id + seed + 17.0)) - 0.5;
		vec2 q = (fract(g) - 0.5 - j * 0.32) * cell;
		float size = mix(0.075, 0.185, pow(h1(id + 5.0 + seed), 1.6));
		float a = atan(q.y, q.x) + j.x * 3.0;
		float ray = mix(0.30, 1.0, pow(abs(cos(a * 4.0)), 2.5));
		ray = max(ray, 0.62 * pow(abs(sin(a * 4.0)), 3.0));
		float star = edge(length(q) - size * ray, aa) * clamp(0.05 / aa, 0.0, 1.0);
		star *= smoothstep(-0.08, 0.05, 0.80 - mid.b - 0.25 * h1(id + 31.0));   // some have fallen
		gilt = star;
		col = mix(col, gold, star);
	} else {
		vec2 s = vec2(0.86, 0.42);
		float row = floor(p.y / s.y);
		vec2 q = vec2(p.x / s.x + 0.5 * mod(row, 2.0), p.y / s.y);
		vec2 f = fract(q);
		vec2 e = min(f, 1.0 - f) * s;
		float l = max(edge(abs(e.x - 0.022) - 0.011, aa), edge(abs(e.y - 0.022) - 0.011, aa)) * clamp(0.024 / aa, 0.0, 1.0);
		col = ivory * mix(0.74, 1.12, smoothstep(0.2, 0.8, mid.r * 0.5 + big.r * 0.5));
		vec2 c = (f - 0.5) * s;   // a small flower in every block
		float a = atan(c.y, c.x);
		float fl = edge(length(c) - 0.075 * (0.62 + 0.38 * cos(a * 5.0)), aa) * (1.0 - edge(length(c) - 0.018, aa)) * clamp(0.05 / aa, 0.0, 1.0);
		col = mix(col, red, max(l * 0.72, fl * 0.8));
	}
	// The painted border that follows every rib: gold line, red band with ivory pearls, ivory line.
	float d = UV2.x - 0.12;   // the rib covers the first of it
	float b1 = edge(abs(d - 0.05) - 0.05, aa);
	float b2 = edge(abs(d - 0.21) - 0.11, aa);
	float b3 = edge(abs(d - 0.345) - 0.022, aa);
	vec2 pq = vec2(fract(UV2.y / 0.17) - 0.5, (d - 0.21) / 0.17) * 0.17;
	float pearl = edge(length(pq) - 0.042, aa) * clamp(0.05 / aa, 0.0, 1.0);
	col = mix(col, red * mix(0.7, 1.1, mid.g), b2);
	col = mix(col, ivory, max(pearl * b2, b3));
	col = mix(col, gold, b1);
	gilt = mix(gilt * (1.0 - max(b2, b3)), 1.0, b1);
	// Wear: the colour is off in patches down to the plaster, cracks along the courses, soot above the crown and in the corners.
	float bare = smoothstep(0.60, 0.72, mid.g * 0.62 + big.g * 0.38 + 0.10 * grain);
	vec3 under = COLOR.r > 0.5 ? vec3(0.17, 0.175, 0.18) : vec3(0.40, 0.35, 0.28);
	col = mix(col, under * mix(0.7, 1.2, grain), bare * 0.8);
	gilt *= 1.0 - bare;
	col *= mix(0.72, 1.18, clamp(grain, 0.0, 1.0));
	vec2 c0 = wp.xz - vec2(0.0, -84.5);
	float smoke = 0.42 * exp(-dot(c0, c0) / 30.0) * (0.5 + big.r) + 0.55 * smoothstep(0.75, 0.0, UV2.x) * 0.5;
	col *= 1.0 - clamp(smoke, 0.0, 0.7);
	ALBEDO = col;
	METALLIC = gilt * 0.5;
	ROUGHNESS = mix(0.92, 0.42, gilt);
	SPECULAR = 0.25;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, normalize(NORMAL)), 0.0)).xyz;
	EMISSION = col * vec3(1.0, 0.8, 0.55) * gilt * shine * (0.35 + 0.65 * smoothstep(-0.9, 0.2, r.y));
}
