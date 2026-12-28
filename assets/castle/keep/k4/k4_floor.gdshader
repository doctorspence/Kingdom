shader_type spatial;
// The Throne Hall's inlaid floor (game/world/keep/k4_floor.gd). COLOR.a: 0 polished slab in the colour COLOR.rgb (UV2.x: which marble),
// 0.33 a mosaic band from the strip picture, 0.66 the dark field, 1.0 the pale field. UV fits each. Laid by master hands, walked on for generations:
// dull and cracked where people come and go, like glass where nobody dares to step.

uniform sampler2D strips : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // alpha: roughness
uniform sampler2D strips_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dark_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pale : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pale_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marble : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // R veined, G speckled, B slate, A cracks
uniform sampler2D macro : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float hour = 1.5;     // the windows' strength, as the stained glass gets it from keep_daylight.gd
uniform float mirror = 1.0;   // how much of the windows and the crown the floor shows by itself (0 when a reflection probe does it)
uniform float base_y = 57.0;

varying vec3 wp;
varying flat float kind;
varying flat float sort_;

void vertex() {
	wp = VERTEX;
	kind = COLOR.a;
	sort_ = UV2.x;
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 e = b - a;
	return length(p - a - e * clamp(dot(p - a, e) / dot(e, e), 0.0, 1.0));
}

void fragment() {
	vec4 t;
	vec2 nm = vec2(0.0);
	vec4 mb = texture(marble, wp.xz / 1.9);
	if (kind < 0.2) {
		vec4 own = texture(marble, UV / 1.3);
		float s = sort_ < 0.5 ? own.r : (sort_ < 1.5 ? own.g : own.b);
		t = vec4(pow(COLOR.rgb, vec3(2.2)) * mix(0.45, 1.5, s), 0.16);
		mb.a = own.a;
	} else if (kind < 0.5) {
		t = texture(strips, UV);
		nm = texture(strips_n, UV).xy * 2.0 - 1.0;
	} else if (kind < 0.8) {
		t = texture(dark, UV);
		nm = texture(dark_n, UV).xy * 2.0 - 1.0;
	} else {
		t = texture(pale, UV);
		nm = texture(pale_n, UV).xy * 2.0 - 1.0;
	}
	vec3 big = texture(macro, wp.xz / 7.3).rgb;
	vec3 mid = texture(macro, wp.xz / 1.9 + 0.4).rgb;
	vec2 q = wp.xz;
	float way = min(seg(q, vec2(-6.4, -92.6), vec2(-1.5, -86.0)), min(seg(q, vec2(0.0, -86.0), vec2(0.0, -93.0)), min(seg(q, vec2(0.0, -86.0), vec2(0.0, -75.0)), seg(q, vec2(-8.4, -76.8), vec2(-1.5, -86.0)))));
	float worn = smoothstep(2.4, 0.3, way + (mid.r - 0.5) * 2.2);
	vec3 col = t.rgb * mix(0.72, 1.22, smoothstep(0.25, 0.75, big.r)) * mix(0.86, 1.1, mid.r);
	float g = dot(col, vec3(0.33));
	col = mix(col, vec3(g) * vec3(1.05, 1.0, 0.9) + 0.012, worn * 0.38);
	col *= 1.0 - 0.55 * mb.a;
	float dirt = smoothstep(0.50, 0.78, mid.g * 0.6 + big.g * 0.4);
	col *= 1.0 - 0.38 * dirt;
	float rough = clamp(t.a + 0.26 * worn * (0.6 + mid.b) + 0.22 * dirt + 0.3 * mb.a, 0.06, 0.95);
	nm *= 0.55;
	vec3 n = normalize(vec3(nm.x + (mid.g - 0.5) * 0.012, 1.0, -nm.y + (mid.b - 0.5) * 0.012));
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// What it mirrors: the tall windows and the burning crown.
	vec3 glow = vec3(0.0);
	if (mirror > 0.0) {
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 r = reflect(-v, n);
		float fres = 0.05 + 0.95 * pow(1.0 - max(dot(v, n), 0.0), 5.0);
		float shiny = pow(1.0 - clamp(rough, 0.0, 1.0), 2.5);
		if (r.y > 0.02) {
			float side = sign(r.x);
			float l = (side * 11.1 - wp.x) / (abs(r.x) < 1e-4 ? 1e-4 : r.x);
			vec3 h = wp + r * l;
			float soft = 0.05 + rough * rough * l * 0.55;
			float up = smoothstep(62.9 - soft * 2.5, 63.6 + soft * 1.5, h.y) * (1.0 - smoothstep(69.9 - soft, 70.6 + soft * 2.5, h.y));
			float z = mod(h.z + 84.5, 4.0) - 2.0;
			float across = (1.0 - smoothstep(0.85 - soft * 0.7, 0.92 + soft, abs(z))) * step(abs(h.z + 84.5), 8.0);
			float bars = 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.12 + soft, abs(fract(h.y / 0.93) - 0.5) * 0.93));
			vec3 tint = mix(vec3(0.42, 0.60, 1.0), vec3(1.0, 0.62, 0.42), smoothstep(0.35, 0.65, texture(macro, vec2(h.y * 0.21, floor((h.z + 84.5) / 4.0) * 0.37)).r) * 0.6);
			glow += tint * up * across * bars * hour * 1.1;
			float c = (68.6 - wp.y) / r.y;
			vec2 p = (wp + r * c).xz - vec2(0.0, -84.5);
			float w = 0.10 + rough * rough * c * 0.45;
			float d = (length(p) - 3.5) / w;
			float beads = mix(1.0, 0.5 + 0.9 * pow(abs(cos(atan(p.y, p.x) * 36.0)), 4.0), clamp(1.0 - w * 3.0, 0.0, 1.0));
			glow += vec3(1.0, 0.58, 0.24) * exp(-d * d) * beads * 0.22 / w * step(c, 60.0);
		}
		glow *= fres * shiny * mirror;
	}
	EMISSION = glow;
}
