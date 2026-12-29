shader_type spatial;
// The quarry floor before the Gullet, from four Poly Haven scans (CC0, assets/CREDITS.md) blended by their height maps:
// stony earth, fine gravel, the rocky trail (track and gravel fans) and dark mud, all graded to one brown-grey.
// COLOR: R track, G mud, B dark litter, A how much of the sheet is there. UV: x gravel fan, y fine gravel.
// UV2: x stone dust, y wheel rut.
// ground.gd makes the fading copy of this shader by taking the EDGE marks out.
//EDGE render_mode depth_draw_opaque;

uniform sampler2D earth_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_h : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D grit_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_h : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_h : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_h : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float wetness;

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// pull the orange out of a scan and set its weight
vec3 grade(vec3 c, float k) {
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	return mix(vec3(l), c, 0.38) * k;
}

// the slope a normal map adds, as x and z of the ground (OpenGL maps, v running down +z)
vec2 slope(vec3 s) {
	vec2 t = s.xy * 2.0 - 1.0;
	return vec2(t.x, -t.y);
}

void fragment() {
	vec2 p = op.xz;
	float big = vnoise(p * 0.55) * 0.65 + vnoise(p * 1.7 + 9.0) * 0.35;
	float mid = vnoise(p * 3.1 + 4.0);
	// the main layer twice, the second turned and larger, swapped in patches: no repeating picture
	vec2 ue = p / 2.0;
	vec2 ue2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 2.9 + 0.37;
	float swap = smoothstep(0.42, 0.58, vnoise(p * 0.75 + 17.0) * 0.8 + mid * 0.2);
	vec3 ec = mix(texture(earth_c, ue).rgb, texture(earth_c, ue2).rgb, swap);
	float eh = mix(texture(earth_h, ue).r, texture(earth_h, ue2).r, swap);
	vec2 s2 = slope(texture(earth_n, ue2).rgb);
	s2 = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * s2;
	vec2 es = mix(slope(texture(earth_n, ue).rgb), s2, swap);
	float ao = mix(texture(earth_a, ue).r, texture(earth_a, ue2).r, swap);
	vec2 ug = p / 2.4 + 0.19;
	vec2 ut = p / 2.1;
	vec2 um = p / 1.3;

	float hw = (eh - 0.38) * 0.9;
	float wg = UV.y * 1.3 + (big - 0.5) * 0.7 - 0.45;
	float wt = max(COLOR.r * 1.25, UV.x) + (big - 0.5) * 0.55 + (mid - 0.5) * 0.3 - 0.5;
	float wm = COLOR.g + (big - 0.5) * 0.4 + (mid - 0.5) * 0.25 - 0.5;
	float gh = texture(grit_h, ug).r;
	float th = texture(trail_h, ut).r;
	float mh = texture(mud_h, um).r;
	// each layer stands as high as its weight and its own stones: the highest wins
	float he = 0.12 + hw;
	float hg = wg + (gh - 0.46) * 1.2;
	float hm = wm * 2.2 + (mh - 0.53) * 0.8;
	float top = max(max(he, hg), hm) - 0.16;
	float be = max(he - top, 0.0);
	float bg = max(hg - top, 0.0);
	float bm = max(hm - top, 0.0);
	float sum = be + bg + bm;
	be /= sum;
	bg /= sum;
	bm /= sum;
	// the trodden way fades in over a broad, broken margin, never a line: its own stones show first
	float bt = smoothstep(-0.45, 0.5, wt * 1.1 + (th - 0.62) * 0.9 + (vnoise(p * 1.4 + 51.0) - 0.5) * 0.45);
	be *= 1.0 - bt;
	bg *= 1.0 - bt;
	bm *= 1.0 - bt;

	vec3 col = grade(ec, 0.56) * be + grade(texture(grit_c, ug).rgb, 0.62) * vec3(1.06, 0.98, 0.88) * 0.88 * bg
			+ grade(texture(trail_c, ut).rgb, 0.45) * vec3(1.09, 0.98, 0.85) * bt + grade(texture(mud_c, um).rgb, 0.85) * bm;
	vec2 sl = es * be * 1.6 + slope(texture(grit_n, ug).rgb) * bg * 1.5 + slope(texture(trail_n, ut).rgb) * bt * 1.3 + slope(texture(mud_n, um).rgb) * bm;
	col *= vec3(1.0, 0.97, 0.92);
	// broad stains, damp and pale patches
	col *= mix(0.78, 1.18, vnoise(p * 0.31 + 2.0)) * mix(0.84, 1.16, vnoise(p * 1.13 + 7.0));
	col = mix(col, col * vec3(1.04, 0.99, 0.93), smoothstep(0.55, 0.8, vnoise(p * 0.8 + 31.0)));
	col *= mix(1.0, 0.55, COLOR.b) * mix(1.0, ao, 0.4 * be);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * 1.25, UV2.x * 0.6);
	col *= mix(1.0, 0.5, smoothstep(0.1, 0.8, UV2.y));
	col *= mix(1.0, 0.62, wetness);
	ALBEDO = col;
	float puddle = bm * smoothstep(0.55, 0.3, mh);
	ROUGHNESS = mix(0.94, mix(0.85, 0.5, puddle), bm) - wetness * 0.35;
	SPECULAR = 0.25;
	AO = mix(1.0, ao, be);
	vec3 n = normalize(on + vec3(sl.x, 0.0, sl.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	//EDGE ALPHA = smoothstep(0.02, 0.98, COLOR.a * 1.9 - 0.45 + (big - 0.5) * 0.8 + (mid - 0.5) * 0.4 + (eh - 0.4) * 0.8) * smoothstep(0.0, 0.12, COLOR.a);
}
